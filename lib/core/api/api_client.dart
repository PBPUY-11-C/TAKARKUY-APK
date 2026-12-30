import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'api_config.dart';

class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.code,
    this.fields,
    this.statusCode,
    this.retryAfter,
    this.rawData,
  });

  final String message;
  final String? code;
  final Map<String, dynamic>? fields;
  final int? statusCode;

  /// Detik tunggu dari `retry_after` atau header `Retry-After` saat server membatasi (429).
  final int? retryAfter;

  /// Body error utuh, untuk modul yang butuh data tambahan (mis. `result` budget kurang).
  final Map<String, dynamic>? rawData;

  @override
  String toString() => message;
}

/// Klien JSON bersama. Token aktif otomatis dikirim sebagai `Authorization: Token ...`.
class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _baseUrl = (baseUrl ?? ApiConfig.baseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;
  String? token;

  /// Dipanggil saat token ditolak server, agar aplikasi bisa membersihkan sesi.
  VoidCallback? onUnauthenticated;

  // Login/logout memang bisa ditolak tanpa berarti sesi aktif kedaluwarsa.
  static const _authPaths = {'/api/auth/login/', '/api/auth/logout/'};

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    Duration? requestTimeout,
  }) => _send('POST', path, body: body, requestTimeout: requestTimeout);

  /// Mengganti seluruh resource (mis. isi resep pribadi).
  Future<dynamic> put(String path, [Map<String, dynamic>? body]) =>
      _send('PUT', path, body: body);

  /// Mengubah sebagian field resource (mis. stok Pantry, profil, preferensi).
  Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _send('PATCH', path, body: body);

  /// Menghapus resource; body opsional untuk `version`/`operation_key`.
  Future<dynamic> delete(String path, [Map<String, dynamic>? body]) =>
      _send('DELETE', path, body: body);

  /// Unggah satu berkas `multipart/form-data`, mis. foto struk untuk OCR Pantry.
  Future<dynamic> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    String? contentType,
    Map<String, String> fields = const {},
    Duration? requestTimeout,
  }) {
    MediaType? mediaType;
    final trimmedType = contentType?.trim();
    if (trimmedType != null && trimmedType.isNotEmpty) {
      try {
        mediaType = MediaType.parse(trimmedType);
      } on FormatException {
        mediaType = null;
      }
    }
    final request = http.MultipartRequest('POST', Uri.parse('$_baseUrl$path'))
      ..headers.addAll(_headers())
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          fieldName,
          bytes,
          filename: filename,
          contentType: mediaType,
        ),
      );
    // Upload multipart (seperti OCR struk via AI) butuh batas waktu lebih longgar.
    return _execute(
      path,
      request,
      requestTimeout: requestTimeout ?? const Duration(seconds: 60),
    );
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Duration? requestTimeout,
  }) {
    final request = http.Request(method, Uri.parse('$_baseUrl$path'))
      ..headers.addAll(_headers());
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _execute(path, request, requestTimeout: requestTimeout);
  }

  Map<String, String> _headers() {
    final activeToken = token;
    return {
      'Accept': 'application/json',
      if (activeToken != null && activeToken.isNotEmpty)
        'Authorization': 'Token $activeToken',
    };
  }

  Future<dynamic> _execute(
    String path,
    http.BaseRequest request, {
    Duration? requestTimeout,
  }) async {
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(requestTimeout ?? timeout);
    } on TimeoutException {
      throw const ApiException(
        'Koneksimu lagi lambat. Cek internetmu, lalu coba lagi.',
        code: 'network',
      );
    } on Exception {
      // Bukan hanya ClientException: gagal TLS (jam HP salah, wifi berportal) lolos dari package:http.
      throw const ApiException(
        'Gagal terhubung. Cek koneksi internetmu, ya.',
        code: 'network',
      );
    }

    dynamic data;
    if (response.body.trim().isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw ApiException(
            'Ada kendala di sistem kami. Coba lagi nanti, ya.',
            code: 'bad_response',
            statusCode: response.statusCode,
          );
        }
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data ?? <String, dynamic>{};
    }

    final map = data is Map
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{};
    final code = _text(map['code']) ?? 'http_${response.statusCode}';
    final fields = map['fields'];
    final exception = ApiException(
      _text(map['error']) ??
          _text(map['message']) ??
          'Ada yang nggak beres (kode ${response.statusCode}). Coba lagi, ya.',
      code: code,
      fields: fields is Map ? Map<String, dynamic>.from(fields) : null,
      statusCode: response.statusCode,
      retryAfter:
          _seconds(map['retry_after']) ??
          _seconds(response.headers['retry-after']),
      rawData: data is Map ? map : null,
    );
    // Balasan untuk token lama (baru ganti sandi/akun) tidak boleh mengeluarkan sesi yang baru.
    final usedToken = request.headers['Authorization'];
    if ((code == 'not_authenticated' || response.statusCode == 401) &&
        !_authPaths.contains(path) &&
        usedToken == _headers()['Authorization']) {
      onUnauthenticated?.call();
    }
    throw exception;
  }

  static String? _text(dynamic value) =>
      value is String && value.isNotEmpty ? value : null;

  static int? _seconds(dynamic value) => switch (value) {
    int() => value,
    num() => value.ceil(),
    String() => int.tryParse(value.trim()),
    _ => null,
  };

  void close() => _client.close();
}
