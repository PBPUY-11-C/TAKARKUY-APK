import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Membuka halaman lewat go_router di aplikasi, atau lewat rute bernama Navigator bila halaman
/// dites sendirian tanpa router; `extra` terbaca di ModalRoute.settings.arguments pada keduanya.
Future<T?> openRoute<T extends Object?>(
  BuildContext context,
  String path, {
  Object? extra,
}) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    return router.push<T>(path, extra: extra);
  }
  return Navigator.pushNamed<T>(context, path, arguments: extra);
}
