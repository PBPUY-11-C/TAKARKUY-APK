import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:takarkuy_apk/core/api/api_config.dart';
import 'package:takarkuy_apk/core/theme/app_colors.dart';

import '../data/recipe_models.dart';

/// Kelompok visual masakan Nusantara untuk menentukan ilustrasi vektor.
enum CulinaryCategory {
  seafood('Hidangan Ikan & Laut'),
  poultry('Hidangan Ayam & Unggas'),
  greensSoup('Sayur & Kuah Segar'),
  tofuTempehEgg('Tahu, Tempe & Telur'),
  riceNoodleWok('Nasi, Mie & Tumisan'),
  general('Masakan Rumahan');

  const CulinaryCategory(this.label);
  final String label;
}

/// Hasil resolusi visual satu resep dengan aturan eksak `1 foto = 1 resep`.
class ResolvedRecipeVisual {
  const ResolvedRecipeVisual({
    required this.category,
    this.imageUrl,
    this.assetPath,
    this.creditLabel,
    this.isIllustrative = false,
  });

  final CulinaryCategory category;
  final String? imageUrl;

  /// Path foto lokal di `assets/images/recipes/` (foto milik tim sendiri).
  final String? assetPath;
  final String? creditLabel;

  /// Selalu `false`: tidak ada lagi foto "pinjaman" dari masakan sejenis.
  final bool isIllustrative;

  bool get hasAssetPhoto => assetPath != null && assetPath!.trim().isNotEmpty;
  bool get hasNetworkPhoto => imageUrl != null && imageUrl!.trim().isNotEmpty;
  bool get hasPhoto => hasAssetPhoto || hasNetworkPhoto;
}

/// Seluruh 297 resep aktif katalog (urut A-Z dari `GET /api/recipes/`).
/// Urutan dipakai untuk nama berkas bernomor `1.jpg` ... `297.jpg`.
const List<String> firstCatalogRecipeCodes = <String>[
  'RCP-MDL-0790', // 1. Asam Padeh Ikan Tongkol
  'RCP-MDL-0208', // 2. Asam Padeh Tahu Patin Buncis
  'RCP-MDL-0427', // 3. Ayam Asam Manis Banjar
  'RCP-MDL-0292', // 4. Ayam Bakar Padang
  'RCP-MDL-1157', // 5. Ayam Bakar Taliwang
  'RCP-MDL-0433', // 6. Ayam Balado
  'RCP-MDL-1278', // 7. Ayam Balado Kentang
  'RCP-MDL-1227', // 8. Ayam Balado Panggang
  'RCP-MDL-1010', // 9. Ayam Betutu Bali
  'RCP-KAGGLE-4472147', // 10. Ayam Bumbu Rempah Pedas
  'RCP-KAGGLE-4473057', // 11. Ayam Cabai Kawin
  'RCP-KAGGLE-4471562', // 12. Ayam Dada Goreng Tepung
  'RCP-MDL-1334', // 13. Ayam Geprek Sambal Matah
  'RCP-MDL-1284', // 14. Ayam Goreng Balado
  'RCP-KAGGLE-4471738', // 15. Ayam Goreng Bumbu Kuning
  'RCP-MDL-0656', // 16. Ayam Goreng Sambal Matah
  'RCP-KAGGLE-4469261', // 17. Ayam Goreng Tanpa Tulang
  'RCP-KAGGLE-3934445', // 18. Ayam Goreng Telur
  'RCP-KAGGLE-4448850', // 19. Ayam Goreng Tepung
  'RCP-KAGGLE-4471956', // 20. Ayam Goreng Tulang Lunak
  'RCP-MDL-1270', // 21. Ayam Kampung Rica-Rica
  'RCP-MDL-0837', // 22. Ayam Katsu
  'RCP-KAGGLE-4470089', // 23. Ayam Kecap Cabai Hijau
  'RCP-KAGGLE-4472309', // 24. Ayam Koloke
  'RCP-MDL-0299', // 25. Ayam Masak Habang (Banjar)
  'RCP-KAGGLE-4471637', // 26. Ayam Panggang Saus Kecap
  'RCP-MDL-0214', // 27. Ayam Rica-Rica
  'RCP-MDL-0676', // 28. Ayam Rica-Rica Kemangi
  'RCP-MDL-0575', // 29. Ayam Sambal Bajak
  'RCP-MDL-1310', // 30. Ayam Sambal Hijau
  'RCP-MDL-0371', // 31. Ayam Sambal Merah
  'RCP-KAGGLE-4472222', // 32. Ayam Suwir
  'RCP-MDL-0626', // 33. Ayam Tahu Rica-Rica
  'RCP-MDL-1354', // 34. Ayam Telur Asam Manis Banjar
  'RCP-KAGGLE-4469586', // 35. Ayam Teriyaki
  'RCP-MDL-0900', // 36. Ayam Tumis Sambal
  'RCP-MDL-0088', // 37. Ayam Woku Kemangi
  'RCP-KAGGLE-4473027', // 38. Ayam Woku Manado
  'RCP-MDL-0203', // 39. Balado Hati Ayam Kentang
  'RCP-MDL-0668', // 40. Balado Hijau Kentang Telur
  'RCP-MDL-1090', // 41. Balado Ikan Kembung dan Telur
  'RCP-MDL-0021', // 42. Balado Ikan Tongkol
  'RCP-MDL-0849', // 43. Balado Ikan Tongkol Petai
  'RCP-MDL-0162', // 44. Balado Tahu Tongkol Suwir
  'RCP-MDL-1118', // 45. Balado Telur Ceplok
  'RCP-MDL-0327', // 46. Balado Telur dan Ikan Teri
  'RCP-MDL-1127', // 47. Balado Telur Terong
  'RCP-MDL-0628', // 48. Balado Terong Teri
  'RCP-MDL-0024', // 49. Balado Udang Kentang Petai
  'RCP-MVP-047', // 50. Bubur Kacang Hijau Gula Merah
  'RCP-MVP-052', // 51. Bubur Kacang Hijau Pisang
  'RCP-MVP-051', // 52. Bubur Nasi Ayam Wortel
  'RCP-MVP-026', // 53. Bubur Nasi Telur
  'RCP-MVP-058', // 54. Bubur Ubi Kacang Hijau
  'RCP-MDL-0862', // 55. Celimpungan (Pempek Kuah Santan)
  'RCP-MDL-0875', // 56. Celimpungan Pempek Dos
  'RCP-MDL-1153', // 57. Celimpungan Tuna
  'RCP-MDL-1215', // 58. Celimpungan Udang
  'RCP-MVP-050', // 59. Dadar Kentang Telur Kubis
  'RCP-MVP-014', // 60. Dadar Telur Pakcoy
  'RCP-MDL-0053', // 61. Daging Sapi Bumbu Jawa
  'RCP-MDL-0394', // 62. Dendeng Balado
  'RCP-MDL-0289', // 63. Empal Balado
  'RCP-MDL-0279', // 64. Garang Asem Ati Ampela
  'RCP-MDL-0000', // 65. Garang Asem Ayam
  'RCP-MDL-0986', // 66. Garang Asem Ayam Tanpa Santan
  'RCP-MDL-0096', // 67. Gulai Ayam
  'RCP-MDL-1042', // 68. Gulai Ayam dan Telur
  'RCP-MDL-0572', // 69. Gulai Ayam Jawa
  'RCP-MDL-1018', // 70. Gulai Ayam Tahu Buncis
  'RCP-MDL-0974', // 71. Gulai Ayam Tahu Jawa
  'RCP-MDL-0633', // 72. Gulai Ayam Tanpa Santan
  'RCP-MDL-0278', // 73. Gulai Ikan Mas
  'RCP-MDL-0255', // 74. Gulai Ikan Padang
  'RCP-MDL-1389', // 75. Gulai Ikan Tongkol
  'RCP-MDL-0896', // 76. Gulai Ikan Tongkol Kemangi
  'RCP-MDL-0309', // 77. Gulai Kacang Panjang Tahu
  'RCP-MDL-0039', // 78. Gulai Kuning Ikan Patin
  'RCP-MDL-0276', // 79. Gulai Tahu Ayam
  'RCP-MDL-0589', // 80. Gulai Telur Tahu
  'RCP-MDL-1324', // 81. Gulai Telur Terong
  'RCP-MDL-0493', // 82. Gulai Tempe Tahu Kacang Panjang
  'RCP-MDL-0097', // 83. Ikan Asin Balado
  'RCP-MDL-0194', // 84. Ikan Asin Masak Asam
  'RCP-MVP-078', // 85. Ikan Kembung dan Tumis Kubis Tomat
  'RCP-MDL-0464', // 86. Ikan Kembung Kukus Sambal Kemangi
  'RCP-MDL-0811', // 87. Ikan Kembung Woku
  'RCP-MDL-0621', // 88. Ikan Pindang Kecap
  'RCP-MDL-0367', // 89. Ikan Pindang Pedas
  'RCP-MDL-0224', // 90. Ikan Pindang Suwir Bumbu Iris
  'RCP-MDL-0146', // 91. Iwak Betuup
  'RCP-MDL-0082', // 92. Jangan Lombok Tahu Tempe (Sayur Cabai Jawa Timur)
  'RCP-MVP-024', // 93. Jeruk dan Melon
  'RCP-MDL-1237', // 94. Kare Ayam Jawa Timur
  'RCP-TMDB-53281', // 95. Kefta Bola Daging ala Aljazair
  'RCP-MVP-085', // 96. Kentang + Tumis Ayam Sawi Putih
  'RCP-MDL-0873', // 97. Kentang Balado
  'RCP-MVP-083', // 98. Kentang Kukus + Tumis Tempe Bayam
  'RCP-MDL-0484', // 99. Kering Kentang Balado
  'RCP-MDL-1120', // 100. Laksan (Pempek Kuah Santan Kental)
  'RCP-MDL-1152', // 101. Lodeh Tempe Telur
  'RCP-MVP-023', // 102. Melon dan Pisang
  'RCP-MDL-1017', // 103. Model Pempek Tahu
  'RCP-MVP-080', // 104. Nasi + Ayam, Ubi Kukus, dan Tumis Bayam
  'RCP-MVP-062', // 105. Nasi + Bandeng dan Tumis Tomat
  'RCP-MVP-073', // 106. Nasi + Bandeng Goreng dan Tumis Buncis Tomat
  'RCP-MVP-007', // 107. Nasi + Bandeng Masak Tomat
  'RCP-MVP-061', // 108. Nasi + Dadar Telur Bayam
  'RCP-MVP-084', // 109. Nasi + Ikan Dori dan Tumis Kubis Wortel
  'RCP-MVP-070', // 110. Nasi + Ikan Dori dan Tumis Tomat
  'RCP-MVP-064', // 111. Nasi + Ikan Kembung dan Tumis Buncis
  'RCP-MVP-039', // 112. Nasi + Ikan Kembung dan Tumis Kangkung
  'RCP-MVP-045', // 113. Nasi + Ikan Kembung dan Tumis Kubis
  'RCP-MVP-006', // 114. Nasi + Ikan Kembung Masak Cabai
  'RCP-MVP-044', // 115. Nasi + Orak-Arik Telur Bayam Tomat
  'RCP-MVP-081', // 116. Nasi + Orak-Arik Telur Pakcoy
  'RCP-MVP-001', // 117. Nasi + Orak-Arik Telur Tomat
  'RCP-MVP-038', // 118. Nasi + Semur Daging Sapi Kentang
  'RCP-MVP-067', // 119. Nasi + Sup Ayam Kentang Bayam
  'RCP-MVP-030', // 120. Nasi + Tempe Tumis dan Telur
  'RCP-MVP-002', // 121. Nasi + Tumis Ayam Bawang
  'RCP-MVP-034', // 122. Nasi + Tumis Ayam Jagung
  'RCP-MVP-040', // 123. Nasi + Tumis Ayam Kubis Wortel
  'RCP-MVP-042', // 124. Nasi + Tumis Ayam Pakcoy
  'RCP-MVP-071', // 125. Nasi + Tumis Ayam Pakcoy Wortel
  'RCP-MVP-059', // 126. Nasi + Tumis Ayam Tomat Buncis
  'RCP-MVP-008', // 127. Nasi + Tumis Daging Sapi Cabai
  'RCP-MVP-063', // 128. Nasi + Tumis Daging Sapi Kubis
  'RCP-MVP-077', // 129. Nasi + Tumis Daging Sapi Tomat Buncis
  'RCP-MVP-072', // 130. Nasi + Tumis Kentang Kubis Telur
  'RCP-MVP-036', // 131. Nasi + Tumis Kubis Wortel Telur
  'RCP-MVP-033', // 132. Nasi + Tumis Pakcoy Telur
  'RCP-MVP-004', // 133. Nasi + Tumis Tahu Buncis
  'RCP-MVP-037', // 134. Nasi + Tumis Tahu Kangkung
  'RCP-MVP-046', // 135. Nasi + Tumis Tahu Tempe Kentang
  'RCP-MVP-066', // 136. Nasi + Tumis Tahu Tomat Kubis
  'RCP-MVP-043', // 137. Nasi + Tumis Tempe Bayam
  'RCP-MVP-035', // 138. Nasi + Tumis Tempe Buncis
  'RCP-MVP-003', // 139. Nasi + Tumis Tempe Cabai
  'RCP-MVP-086', // 140. Nasi + Tumis Tempe Jagung Tomat
  'RCP-MVP-068', // 141. Nasi + Tumis Tempe Kangkung dan Telur Ceplok
  'RCP-MVP-065', // 142. Nasi + Tumis Tempe Wortel Pakcoy
  'RCP-MVP-069', // 143. Nasi + Tumis Udang Jagung Bayam
  'RCP-MVP-060', // 144. Nasi + Tumis Udang Kubis Wortel
  'RCP-MVP-005', // 145. Nasi + Tumis Udang Tomat
  'RCP-MVP-082', // 146. Nasi + Tumis Udang Tomat Kangkung
  'RCP-MDL-0899', // 147. Nasi Bakar Tongkol
  'RCP-MVP-027', // 148. Nasi Goreng Sayur Telur
  'RCP-MVP-054', // 149. Nasi Goreng Telur Pakcoy
  'RCP-MVP-075', // 150. Nasi Goreng Tempe Kubis
  'RCP-MDL-0023', // 151. Nasi Gurih Santan
  'RCP-MVP-049', // 152. Nasi Jagung + Tumis Bayam dan Telur Ceplok
  'RCP-MDL-0451', // 153. Nasi Kuning
  'RCP-MDL-0649', // 154. Nasi Kuning Labu
  'RCP-MDL-1116', // 155. Nasi Liwet
  'RCP-MDL-0355', // 156. Nasi Liwet Sunda
  'RCP-MDL-0457', // 157. Nasi Uduk
  'RCP-KAGGLE-4472482', // 158. Nugget Ayam
  'RCP-KAGGLE-4472084', // 159. Nugget Ayam Wortel
  'RCP-MDL-0738', // 160. Opor Ayam
  'RCP-MDL-0994', // 161. Opor Ayam Kuning
  'RCP-MDL-0610', // 162. Opor Ayam Putih
  'RCP-MDL-0568', // 163. Opor Ayam Suwir
  'RCP-MDL-1053', // 164. Opor Ayam Telur
  'RCP-MDL-1082', // 165. Opor Ayam Tempe Telur
  'RCP-MDL-0938', // 166. Opor Kering Ayam Tahu Goreng
  'RCP-MVP-013', // 167. Orak-Arik Telur Buncis
  'RCP-MVP-029', // 168. Orak-Arik Telur Jagung
  'RCP-MDL-1266', // 169. Oseng Ayam Sambal Matah
  'RCP-MDL-0680', // 170. Oseng Ikan Pindang
  'RCP-MDL-0639', // 171. Otak-Otak Ikan Tongkol
  'RCP-MVP-048', // 172. Pancake Pisang Telur
  'RCP-MDL-1372', // 173. Pempek Dos
  'RCP-MDL-1158', // 174. Pempek Ikan Tenggiri
  'RCP-MDL-1160', // 175. Pempek Mini Kapal Selam
  'RCP-MDL-1358', // 176. Pempek Sutera
  'RCP-MDL-0991', // 177. Pempek Tahu Tenggiri
  'RCP-MDL-0973', // 178. Pempek Tenggiri Lenjer
  'RCP-TMDB-52771', // 179. Penne Saus Tomat Pedas ala Arrabbiata (adaptasi lokal)
  'RCP-MDL-0499', // 180. Pepes Ayam
  'RCP-MDL-0114', // 181. Pepes Ayam Sunda
  'RCP-MDL-1097', // 182. Pepes Ayam Suwir
  'RCP-MDL-1235', // 183. Pepes Ayam Tempe
  'RCP-MDL-0489', // 184. Pepes Bandeng Kemangi
  'RCP-MDL-1199', // 185. Pepes Ikan Kembung
  'RCP-MDL-1368', // 186. Pepes Manis Ikan Patin (Pais Iwak)
  'RCP-MDL-0174', // 187. Pepes Tahu
  'RCP-MDL-0504', // 188. Pepes Tahu Jamur
  'RCP-MDL-1027', // 189. Pepes Tahu Telur
  'RCP-MDL-1216', // 190. Pepes Tahu Udang
  'RCP-MDL-1105', // 191. Pepes Teri
  'RCP-MDL-0638', // 192. Pindang Patin
  'RCP-MDL-0298', // 193. Pindang Patin Kuning
  'RCP-MDL-1139', // 194. Pindang Sayap Ayam
  'RCP-MDL-0368', // 195. Pindang Tongkol Asam Padeh
  'RCP-MDL-0384', // 196. Pindang Tongkol Kuah Tomat
  'RCP-MDL-0365', // 197. Pindang Tongkol Santan
  'RCP-MVP-022', // 198. Pisang dan Jeruk
  'RCP-MVP-056', // 199. Pisang Panggang dan Telur
  'RCP-MVP-021', // 200. Pisang Segar
  'RCP-MDL-0181', // 201. Plecing Kangkung
  'RCP-MDL-0550', // 202. Rendang Daging Sapi
  'RCP-TMDB-53076', // 203. Roti Telur Dadar
  'RCP-MVP-025', // 204. Salad Buah Pisang, Jeruk, dan Melon
  'RCP-TMDB-53288', // 205. Salad Paprika ala Aljazair
  'RCP-MDL-0145', // 206. Sambal Goreng Kentang
  'RCP-MDL-0106', // 207. Sambal Goreng Kentang Daging
  'RCP-MDL-0184', // 208. Sambal Goreng Kentang Wortel
  'RCP-MDL-0567', // 209. Sambal Goreng Udang Tahu
  'RCP-MDL-1004', // 210. Sambal Jengkol Kacang
  'RCP-MDL-0535', // 211. Sambal Kencur Daging Sapi
  'RCP-MDL-1006', // 212. Sambal Tanak Telur
  'RCP-MDL-0234', // 213. Sambal Telur
  'RCP-MDL-1263', // 214. Sambal Tempe Kukus
  'RCP-MDL-0761', // 215. Sambal Teri Kacang
  'RCP-MDL-0700', // 216. Sambal Teri Medan
  'RCP-MDL-0779', // 217. Sambal Teri Tempe Medan
  'RCP-MDL-0169', // 218. Sambal Tongkol Petai
  'RCP-MDL-0651', // 219. Sapi Rica-Rica
  'RCP-MDL-0624', // 220. Sate Ayam Bumbu Bali
  'RCP-MDL-0323', // 221. Sate Ayam Madura
  'RCP-MDL-0320', // 222. Sate Ayam Maranggi
  'RCP-MDL-1333', // 223. Sate Lilit Ayam
  'RCP-MDL-0967', // 224. Sate Taichan
  'RCP-MDL-0272', // 225. Sayur Asem Kepala Patin
  'RCP-MDL-0746', // 226. Sayur Lodeh
  'RCP-MDL-0165', // 227. Sayur Lodeh Kacang Panjang Tempe
  'RCP-MDL-0470', // 228. Semur Ati Ampela
  'RCP-MDL-1033', // 229. Semur Ayam
  'RCP-KAGGLE-4471433', // 230. Semur Ayam Kampung
  'RCP-MDL-0479', // 231. Semur Ayam Kecap
  'RCP-MDL-0422', // 232. Semur Ayam Kentang
  'RCP-MDL-0948', // 233. Semur Ayam Tahu Kentang
  'RCP-MDL-1069', // 234. Semur Ayam Telur
  'RCP-MDL-0517', // 235. Semur Daging Giling Kentang
  'RCP-MDL-0772', // 236. Semur Jengkol
  'RCP-MDL-0438', // 237. Semur Tahu
  'RCP-MDL-1191', // 238. Semur Tahu Telur Tempe
  'RCP-MDL-1041', // 239. Semur Telur
  'RCP-MDL-0962', // 240. Semur Telur Ceplok
  'RCP-MDL-1043', // 241. Semur Telur Jakarta
  'RCP-MDL-0454', // 242. Semur Telur Tahu Kentang
  'RCP-MDL-0436', // 243. Serundeng Daging
  'RCP-MVP-055', // 244. Singkong Kukus + Orak-Arik Telur Tomat
  'RCP-MVP-032', // 245. Singkong Kukus + Telur dan Bawang Tumis
  'RCP-MVP-015', // 246. Singkong Kukus + Tumis Ayam Cabai
  'RCP-MDL-0404', // 247. Soto Ayam
  'RCP-MDL-0227', // 248. Soto Ayam Kuning
  'RCP-MDL-0056', // 249. Soto Ayam Kuning Soun
  'RCP-MDL-1261', // 250. Soto Ayam Lamongan
  'RCP-MDL-0409', // 251. Soto Ayam Suwir
  'RCP-MDL-0416', // 252. Soto Daging
  'RCP-MDL-0784', // 253. Soto Medan
  'RCP-MDL-0744', // 254. Soto Sulung Daging
  'RCP-TMDB-52770', // 255. Spageti Saus Daging Sapi ala Bologna (adaptasi lokal)
  'RCP-KAGGLE-4466395', // 256. Sup Ayam Garang Asem
  'RCP-MVP-074', // 257. Sup Ayam Kubis Kentang
  'RCP-MVP-011', // 258. Sup Ayam Wortel Kentang
  'RCP-TMDB-52998', // 259. Sup Daging Sapi, Kentang, Wortel, dan Kubis ala Irlandia
  'RCP-MVP-079', // 260. Sup Tahu Buncis Wortel
  'RCP-MVP-041', // 261. Sup Tahu Kentang Wortel
  'RCP-MVP-012', // 262. Sup Udang Jagung
  'RCP-MVP-087', // 263. Sup Udang Kentang Kubis
  'RCP-MDL-0071', // 264. Swike Ayam
  'RCP-MDL-0028', // 265. Tahu Balado
  'RCP-MDL-1054', // 266. Tahu Sambal Kacang
  'RCP-MDL-0890', // 267. Tahu Telur Balado
  'RCP-MDL-0958', // 268. Telur Balado
  'RCP-MDL-1325', // 269. Telur Balado Tomat
  'RCP-MDL-0940', // 270. Telur Pindang Kuah Santan
  'RCP-MDL-0337', // 271. Telur Rebus Sambal Kecap
  'RCP-MDL-0942', // 272. Telur Tempe Balado
  'RCP-MDL-0350', // 273. Telur Woku
  'RCP-MDL-0492', // 274. Teri Balado
  'RCP-MDL-1233', // 275. Terik Ayam Tahu Telur (Semarang)
  'RCP-MDL-1174', // 276. Terik Tempe Telur
  'RCP-MDL-1364', // 277. Terong Bakar Sambal Limau Kuit (Tarung Babanam)
  'RCP-MDL-0078', // 278. Terong Balado
  'RCP-MDL-0693', // 279. Tongseng Sapi
  'RCP-MDL-1107', // 280. Tongseng Tahu Kubis
  'RCP-MVP-019', // 281. Tumis Ayam Kubis Wortel
  'RCP-MVP-010', // 282. Tumis Bayam Tahu
  'RCP-TMDB-53092', // 283. Tumis Buncis Minyak Zaitun ala Suriah
  'RCP-MVP-009', // 284. Tumis Kangkung Tempe
  'RCP-MVP-028', // 285. Tumis Kentang Telur
  'RCP-MVP-017', // 286. Tumis Kentang Tempe
  'RCP-MVP-018', // 287. Tumis Sawi Putih Tahu
  'RCP-MVP-057', // 288. Tumis Tahu Telur Buncis
  'RCP-MVP-020', // 289. Tumis Tahu Tempe Cabai
  'RCP-MDL-0009', // 290. Tumis Terong Tempe Tomat
  'RCP-MVP-076', // 291. Tumis Udang Pakcoy Wortel
  'RCP-MDL-0163', // 292. Tuna Goreng Balado
  'RCP-MDL-0824', // 293. Tuna Woku Belanga
  'RCP-MVP-031', // 294. Ubi Kukus + Tumis Tempe
  'RCP-MVP-016', // 295. Ubi Panggang dan Telur
  'RCP-MDL-0581', // 296. Udang Sambal Goreng Terasi
  'RCP-MDL-0090', // 297. Woku Telur Tahu Tempe
];

/// Nama resep (dinormalisasi, cocok 100% utuh) -> `recipe_code`, agar pemanggil
/// tanpa `recipeCode` (Dashboard & Planner) tetap mendapat foto yang sama persis.
const Map<String, String> exactCodeByCanonicalName = <String, String>{
  'asam padeh ikan tongkol': 'RCP-MDL-0790',
  'asam padeh tahu patin buncis': 'RCP-MDL-0208',
  'ayam asam manis banjar': 'RCP-MDL-0427',
  'ayam bakar padang': 'RCP-MDL-0292',
  'ayam bakar taliwang': 'RCP-MDL-1157',
  'ayam balado': 'RCP-MDL-0433',
  'ayam balado kentang': 'RCP-MDL-1278',
  'ayam balado panggang': 'RCP-MDL-1227',
  'ayam betutu bali': 'RCP-MDL-1010',
  'ayam bumbu rempah pedas': 'RCP-KAGGLE-4472147',
  'ayam cabai kawin': 'RCP-KAGGLE-4473057',
  'ayam dada goreng tepung': 'RCP-KAGGLE-4471562',
  'ayam geprek sambal matah': 'RCP-MDL-1334',
  'ayam goreng balado': 'RCP-MDL-1284',
  'ayam goreng bumbu kuning': 'RCP-KAGGLE-4471738',
  'ayam goreng sambal matah': 'RCP-MDL-0656',
  'ayam goreng tanpa tulang': 'RCP-KAGGLE-4469261',
  'ayam goreng telur': 'RCP-KAGGLE-3934445',
  'ayam goreng tepung': 'RCP-KAGGLE-4448850',
  'ayam goreng tulang lunak': 'RCP-KAGGLE-4471956',
  'ayam kampung rica rica': 'RCP-MDL-1270',
  'ayam katsu': 'RCP-MDL-0837',
  'ayam kecap cabai hijau': 'RCP-KAGGLE-4470089',
  'ayam koloke': 'RCP-KAGGLE-4472309',
  'ayam masak habang banjar': 'RCP-MDL-0299',
  'ayam panggang saus kecap': 'RCP-KAGGLE-4471637',
  'ayam rica rica': 'RCP-MDL-0214',
  'ayam rica rica kemangi': 'RCP-MDL-0676',
  'ayam sambal bajak': 'RCP-MDL-0575',
  'ayam sambal hijau': 'RCP-MDL-1310',
  'ayam sambal merah': 'RCP-MDL-0371',
  'ayam suwir': 'RCP-KAGGLE-4472222',
  'ayam tahu rica rica': 'RCP-MDL-0626',
  'ayam telur asam manis banjar': 'RCP-MDL-1354',
  'ayam teriyaki': 'RCP-KAGGLE-4469586',
  'ayam tumis sambal': 'RCP-MDL-0900',
  'ayam woku kemangi': 'RCP-MDL-0088',
  'ayam woku manado': 'RCP-KAGGLE-4473027',
  'balado hati ayam kentang': 'RCP-MDL-0203',
  'balado hijau kentang telur': 'RCP-MDL-0668',
  'balado ikan kembung dan telur': 'RCP-MDL-1090',
  'balado ikan tongkol': 'RCP-MDL-0021',
  'balado ikan tongkol petai': 'RCP-MDL-0849',
  'balado tahu tongkol suwir': 'RCP-MDL-0162',
  'balado telur ceplok': 'RCP-MDL-1118',
  'balado telur dan ikan teri': 'RCP-MDL-0327',
  'balado telur terong': 'RCP-MDL-1127',
  'balado terong teri': 'RCP-MDL-0628',
  'balado udang kentang petai': 'RCP-MDL-0024',
  'bubur kacang hijau gula merah': 'RCP-MVP-047',
  'bubur kacang hijau pisang': 'RCP-MVP-052',
  'bubur nasi ayam wortel': 'RCP-MVP-051',
  'bubur nasi telur': 'RCP-MVP-026',
  'bubur ubi kacang hijau': 'RCP-MVP-058',
  'celimpungan pempek kuah santan': 'RCP-MDL-0862',
  'celimpungan pempek dos': 'RCP-MDL-0875',
  'celimpungan tuna': 'RCP-MDL-1153',
  'celimpungan udang': 'RCP-MDL-1215',
  'dadar kentang telur kubis': 'RCP-MVP-050',
  'dadar telur pakcoy': 'RCP-MVP-014',
  'daging sapi bumbu jawa': 'RCP-MDL-0053',
  'dendeng balado': 'RCP-MDL-0394',
  'empal balado': 'RCP-MDL-0289',
  'garang asem ati ampela': 'RCP-MDL-0279',
  'garang asem ayam': 'RCP-MDL-0000',
  'garang asem ayam tanpa santan': 'RCP-MDL-0986',
  'gulai ayam': 'RCP-MDL-0096',
  'gulai ayam dan telur': 'RCP-MDL-1042',
  'gulai ayam jawa': 'RCP-MDL-0572',
  'gulai ayam tahu buncis': 'RCP-MDL-1018',
  'gulai ayam tahu jawa': 'RCP-MDL-0974',
  'gulai ayam tanpa santan': 'RCP-MDL-0633',
  'gulai ikan mas': 'RCP-MDL-0278',
  'gulai ikan padang': 'RCP-MDL-0255',
  'gulai ikan tongkol': 'RCP-MDL-1389',
  'gulai ikan tongkol kemangi': 'RCP-MDL-0896',
  'gulai kacang panjang tahu': 'RCP-MDL-0309',
  'gulai kuning ikan patin': 'RCP-MDL-0039',
  'gulai tahu ayam': 'RCP-MDL-0276',
  'gulai telur tahu': 'RCP-MDL-0589',
  'gulai telur terong': 'RCP-MDL-1324',
  'gulai tempe tahu kacang panjang': 'RCP-MDL-0493',
  'ikan asin balado': 'RCP-MDL-0097',
  'ikan asin masak asam': 'RCP-MDL-0194',
  'ikan kembung dan tumis kubis tomat': 'RCP-MVP-078',
  'ikan kembung kukus sambal kemangi': 'RCP-MDL-0464',
  'ikan kembung woku': 'RCP-MDL-0811',
  'ikan pindang kecap': 'RCP-MDL-0621',
  'ikan pindang pedas': 'RCP-MDL-0367',
  'ikan pindang suwir bumbu iris': 'RCP-MDL-0224',
  'iwak betuup': 'RCP-MDL-0146',
  'jangan lombok tahu tempe sayur cabai jawa timur': 'RCP-MDL-0082',
  'jeruk dan melon': 'RCP-MVP-024',
  'kare ayam jawa timur': 'RCP-MDL-1237',
  'kefta bola daging ala aljazair': 'RCP-TMDB-53281',
  'kentang tumis ayam sawi putih': 'RCP-MVP-085',
  'kentang balado': 'RCP-MDL-0873',
  'kentang kukus tumis tempe bayam': 'RCP-MVP-083',
  'kering kentang balado': 'RCP-MDL-0484',
  'laksan pempek kuah santan kental': 'RCP-MDL-1120',
  'lodeh tempe telur': 'RCP-MDL-1152',
  'melon dan pisang': 'RCP-MVP-023',
  'model pempek tahu': 'RCP-MDL-1017',
  'nasi ayam ubi kukus dan tumis bayam': 'RCP-MVP-080',
  'nasi bandeng dan tumis tomat': 'RCP-MVP-062',
  'nasi bandeng goreng dan tumis buncis tomat': 'RCP-MVP-073',
  'nasi bandeng masak tomat': 'RCP-MVP-007',
  'nasi dadar telur bayam': 'RCP-MVP-061',
  'nasi ikan dori dan tumis kubis wortel': 'RCP-MVP-084',
  'nasi ikan dori dan tumis tomat': 'RCP-MVP-070',
  'nasi ikan kembung dan tumis buncis': 'RCP-MVP-064',
  'nasi ikan kembung dan tumis kangkung': 'RCP-MVP-039',
  'nasi ikan kembung dan tumis kubis': 'RCP-MVP-045',
  'nasi ikan kembung masak cabai': 'RCP-MVP-006',
  'nasi orak arik telur bayam tomat': 'RCP-MVP-044',
  'nasi orak arik telur pakcoy': 'RCP-MVP-081',
  'nasi orak arik telur tomat': 'RCP-MVP-001',
  'nasi semur daging sapi kentang': 'RCP-MVP-038',
  'nasi sup ayam kentang bayam': 'RCP-MVP-067',
  'nasi tempe tumis dan telur': 'RCP-MVP-030',
  'nasi tumis ayam bawang': 'RCP-MVP-002',
  'nasi tumis ayam jagung': 'RCP-MVP-034',
  'nasi tumis ayam kubis wortel': 'RCP-MVP-040',
  'nasi tumis ayam pakcoy': 'RCP-MVP-042',
  'nasi tumis ayam pakcoy wortel': 'RCP-MVP-071',
  'nasi tumis ayam tomat buncis': 'RCP-MVP-059',
  'nasi tumis daging sapi cabai': 'RCP-MVP-008',
  'nasi tumis daging sapi kubis': 'RCP-MVP-063',
  'nasi tumis daging sapi tomat buncis': 'RCP-MVP-077',
  'nasi tumis kentang kubis telur': 'RCP-MVP-072',
  'nasi tumis kubis wortel telur': 'RCP-MVP-036',
  'nasi tumis pakcoy telur': 'RCP-MVP-033',
  'nasi tumis tahu buncis': 'RCP-MVP-004',
  'nasi tumis tahu kangkung': 'RCP-MVP-037',
  'nasi tumis tahu tempe kentang': 'RCP-MVP-046',
  'nasi tumis tahu tomat kubis': 'RCP-MVP-066',
  'nasi tumis tempe bayam': 'RCP-MVP-043',
  'nasi tumis tempe buncis': 'RCP-MVP-035',
  'nasi tumis tempe cabai': 'RCP-MVP-003',
  'nasi tumis tempe jagung tomat': 'RCP-MVP-086',
  'nasi tumis tempe kangkung dan telur ceplok': 'RCP-MVP-068',
  'nasi tumis tempe wortel pakcoy': 'RCP-MVP-065',
  'nasi tumis udang jagung bayam': 'RCP-MVP-069',
  'nasi tumis udang kubis wortel': 'RCP-MVP-060',
  'nasi tumis udang tomat': 'RCP-MVP-005',
  'nasi tumis udang tomat kangkung': 'RCP-MVP-082',
  'nasi bakar tongkol': 'RCP-MDL-0899',
  'nasi goreng sayur telur': 'RCP-MVP-027',
  'nasi goreng telur pakcoy': 'RCP-MVP-054',
  'nasi goreng tempe kubis': 'RCP-MVP-075',
  'nasi gurih santan': 'RCP-MDL-0023',
  'nasi jagung tumis bayam dan telur ceplok': 'RCP-MVP-049',
  'nasi kuning': 'RCP-MDL-0451',
  'nasi kuning labu': 'RCP-MDL-0649',
  'nasi liwet': 'RCP-MDL-1116',
  'nasi liwet sunda': 'RCP-MDL-0355',
  'nasi uduk': 'RCP-MDL-0457',
  'nugget ayam': 'RCP-KAGGLE-4472482',
  'nugget ayam wortel': 'RCP-KAGGLE-4472084',
  'opor ayam': 'RCP-MDL-0738',
  'opor ayam kuning': 'RCP-MDL-0994',
  'opor ayam putih': 'RCP-MDL-0610',
  'opor ayam suwir': 'RCP-MDL-0568',
  'opor ayam telur': 'RCP-MDL-1053',
  'opor ayam tempe telur': 'RCP-MDL-1082',
  'opor kering ayam tahu goreng': 'RCP-MDL-0938',
  'orak arik telur buncis': 'RCP-MVP-013',
  'orak arik telur jagung': 'RCP-MVP-029',
  'oseng ayam sambal matah': 'RCP-MDL-1266',
  'oseng ikan pindang': 'RCP-MDL-0680',
  'otak otak ikan tongkol': 'RCP-MDL-0639',
  'pancake pisang telur': 'RCP-MVP-048',
  'pempek dos': 'RCP-MDL-1372',
  'pempek ikan tenggiri': 'RCP-MDL-1158',
  'pempek mini kapal selam': 'RCP-MDL-1160',
  'pempek sutera': 'RCP-MDL-1358',
  'pempek tahu tenggiri': 'RCP-MDL-0991',
  'pempek tenggiri lenjer': 'RCP-MDL-0973',
  'penne saus tomat pedas ala arrabbiata adaptasi lokal': 'RCP-TMDB-52771',
  'pepes ayam': 'RCP-MDL-0499',
  'pepes ayam sunda': 'RCP-MDL-0114',
  'pepes ayam suwir': 'RCP-MDL-1097',
  'pepes ayam tempe': 'RCP-MDL-1235',
  'pepes bandeng kemangi': 'RCP-MDL-0489',
  'pepes ikan kembung': 'RCP-MDL-1199',
  'pepes manis ikan patin pais iwak': 'RCP-MDL-1368',
  'pepes tahu': 'RCP-MDL-0174',
  'pepes tahu jamur': 'RCP-MDL-0504',
  'pepes tahu telur': 'RCP-MDL-1027',
  'pepes tahu udang': 'RCP-MDL-1216',
  'pepes teri': 'RCP-MDL-1105',
  'pindang patin': 'RCP-MDL-0638',
  'pindang patin kuning': 'RCP-MDL-0298',
  'pindang sayap ayam': 'RCP-MDL-1139',
  'pindang tongkol asam padeh': 'RCP-MDL-0368',
  'pindang tongkol kuah tomat': 'RCP-MDL-0384',
  'pindang tongkol santan': 'RCP-MDL-0365',
  'pisang dan jeruk': 'RCP-MVP-022',
  'pisang panggang dan telur': 'RCP-MVP-056',
  'pisang segar': 'RCP-MVP-021',
  'plecing kangkung': 'RCP-MDL-0181',
  'rendang daging sapi': 'RCP-MDL-0550',
  'roti telur dadar': 'RCP-TMDB-53076',
  'salad buah pisang jeruk dan melon': 'RCP-MVP-025',
  'salad paprika ala aljazair': 'RCP-TMDB-53288',
  'sambal goreng kentang': 'RCP-MDL-0145',
  'sambal goreng kentang daging': 'RCP-MDL-0106',
  'sambal goreng kentang wortel': 'RCP-MDL-0184',
  'sambal goreng udang tahu': 'RCP-MDL-0567',
  'sambal jengkol kacang': 'RCP-MDL-1004',
  'sambal kencur daging sapi': 'RCP-MDL-0535',
  'sambal tanak telur': 'RCP-MDL-1006',
  'sambal telur': 'RCP-MDL-0234',
  'sambal tempe kukus': 'RCP-MDL-1263',
  'sambal teri kacang': 'RCP-MDL-0761',
  'sambal teri medan': 'RCP-MDL-0700',
  'sambal teri tempe medan': 'RCP-MDL-0779',
  'sambal tongkol petai': 'RCP-MDL-0169',
  'sapi rica rica': 'RCP-MDL-0651',
  'sate ayam bumbu bali': 'RCP-MDL-0624',
  'sate ayam madura': 'RCP-MDL-0323',
  'sate ayam maranggi': 'RCP-MDL-0320',
  'sate lilit ayam': 'RCP-MDL-1333',
  'sate taichan': 'RCP-MDL-0967',
  'sayur asem kepala patin': 'RCP-MDL-0272',
  'sayur lodeh': 'RCP-MDL-0746',
  'sayur lodeh kacang panjang tempe': 'RCP-MDL-0165',
  'semur ati ampela': 'RCP-MDL-0470',
  'semur ayam': 'RCP-MDL-1033',
  'semur ayam kampung': 'RCP-KAGGLE-4471433',
  'semur ayam kecap': 'RCP-MDL-0479',
  'semur ayam kentang': 'RCP-MDL-0422',
  'semur ayam tahu kentang': 'RCP-MDL-0948',
  'semur ayam telur': 'RCP-MDL-1069',
  'semur daging giling kentang': 'RCP-MDL-0517',
  'semur jengkol': 'RCP-MDL-0772',
  'semur tahu': 'RCP-MDL-0438',
  'semur tahu telur tempe': 'RCP-MDL-1191',
  'semur telur': 'RCP-MDL-1041',
  'semur telur ceplok': 'RCP-MDL-0962',
  'semur telur jakarta': 'RCP-MDL-1043',
  'semur telur tahu kentang': 'RCP-MDL-0454',
  'serundeng daging': 'RCP-MDL-0436',
  'singkong kukus orak arik telur tomat': 'RCP-MVP-055',
  'singkong kukus telur dan bawang tumis': 'RCP-MVP-032',
  'singkong kukus tumis ayam cabai': 'RCP-MVP-015',
  'soto ayam': 'RCP-MDL-0404',
  'soto ayam kuning': 'RCP-MDL-0227',
  'soto ayam kuning soun': 'RCP-MDL-0056',
  'soto ayam lamongan': 'RCP-MDL-1261',
  'soto ayam suwir': 'RCP-MDL-0409',
  'soto daging': 'RCP-MDL-0416',
  'soto medan': 'RCP-MDL-0784',
  'soto sulung daging': 'RCP-MDL-0744',
  'spageti saus daging sapi ala bologna adaptasi lokal': 'RCP-TMDB-52770',
  'sup ayam garang asem': 'RCP-KAGGLE-4466395',
  'sup ayam kubis kentang': 'RCP-MVP-074',
  'sup ayam wortel kentang': 'RCP-MVP-011',
  'sup daging sapi kentang wortel dan kubis ala irlandia': 'RCP-TMDB-52998',
  'sup tahu buncis wortel': 'RCP-MVP-079',
  'sup tahu kentang wortel': 'RCP-MVP-041',
  'sup udang jagung': 'RCP-MVP-012',
  'sup udang kentang kubis': 'RCP-MVP-087',
  'swike ayam': 'RCP-MDL-0071',
  'tahu balado': 'RCP-MDL-0028',
  'tahu sambal kacang': 'RCP-MDL-1054',
  'tahu telur balado': 'RCP-MDL-0890',
  'telur balado': 'RCP-MDL-0958',
  'telur balado tomat': 'RCP-MDL-1325',
  'telur pindang kuah santan': 'RCP-MDL-0940',
  'telur rebus sambal kecap': 'RCP-MDL-0337',
  'telur tempe balado': 'RCP-MDL-0942',
  'telur woku': 'RCP-MDL-0350',
  'teri balado': 'RCP-MDL-0492',
  'terik ayam tahu telur semarang': 'RCP-MDL-1233',
  'terik tempe telur': 'RCP-MDL-1174',
  'terong bakar sambal limau kuit tarung babanam': 'RCP-MDL-1364',
  'terong balado': 'RCP-MDL-0078',
  'tongseng sapi': 'RCP-MDL-0693',
  'tongseng tahu kubis': 'RCP-MDL-1107',
  'tumis ayam kubis wortel': 'RCP-MVP-019',
  'tumis bayam tahu': 'RCP-MVP-010',
  'tumis buncis minyak zaitun ala suriah': 'RCP-TMDB-53092',
  'tumis kangkung tempe': 'RCP-MVP-009',
  'tumis kentang telur': 'RCP-MVP-028',
  'tumis kentang tempe': 'RCP-MVP-017',
  'tumis sawi putih tahu': 'RCP-MVP-018',
  'tumis tahu telur buncis': 'RCP-MVP-057',
  'tumis tahu tempe cabai': 'RCP-MVP-020',
  'tumis terong tempe tomat': 'RCP-MDL-0009',
  'tumis udang pakcoy wortel': 'RCP-MVP-076',
  'tuna goreng balado': 'RCP-MDL-0163',
  'tuna woku belanga': 'RCP-MDL-0824',
  'ubi kukus tumis tempe': 'RCP-MVP-031',
  'ubi panggang dan telur': 'RCP-MVP-016',
  'udang sambal goreng terasi': 'RCP-MDL-0581',
  'woku telur tahu tempe': 'RCP-MDL-0090',
};

/// Foto berlisensi terbuka (non-AI, bukan TheMealDB) yang sudah dicek cocok
/// 1-ke-1 dengan resepnya. Dipakai bila belum ada foto lokal untuk kode tersebut.
const Map<String, RecipePhoto> exactVerifiedPhotosByCode = <String, RecipePhoto>{
  'RCP-MDL-0790': RecipePhoto(
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/5/5d/Asam_padeh_ikan_1.jpg',
    creator: 'Onyaso',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0427': RecipePhoto(
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/c/c1/Ayam_Asam_Manis.jpg',
    creator: 'Tim WikiBatang - WikiBanua',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0656': RecipePhoto(
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/0/0b/Ayam_Goreng_Sambal_Matah.jpg',
    creator: 'Kresnanta',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-KAGGLE-4472309': RecipePhoto(
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/5/56/Koloke_%28Indonesian_Special_Chicken_Filet_with_Sweet_and_Sour_Sauce%29.jpg',
    creator: 'Rahmah Nur Diana',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0367': RecipePhoto(
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/6/6b/Pindang_Patin_Palembang_2.jpg',
    creator: 'Gunawan Kartapranata',
    licenseName: 'CC BY-SA 4.0',
  ),
};

const _recipeAssetDir = 'assets/images/recipes/';
const _assetExtensions = <String>['.jpg', '.jpeg', '.png', '.webp'];

/// Menormalisasi nama resep untuk pencocokan eksak (huruf kecil, tanpa tanda baca).
String canonicalRecipeName(String name) => name
    .toLowerCase()
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim()
    .replaceAll(RegExp(' +'), ' ');

/// Kode resep dari [recipeCode], atau dari nama yang cocok 100% bila kode kosong.
String resolveRecipeCode({String recipeCode = '', required String recipeName}) {
  final code = recipeCode.trim();
  if (code.isNotEmpty) return code;
  return exactCodeByCanonicalName[canonicalRecipeName(recipeName)] ?? '';
}

/// Mengubah path relatif foto server (mis. `/resep/ulasan/foto/12/`) menjadi URL absolut.
String resolveBackendPhotoUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('/') && !trimmed.startsWith('//')) {
    return ApiConfig.url(trimmed);
  }
  return trimmed;
}

/// `true` hanya untuk path foto ulasan internal backend yang telah dimoderasi
/// (`/ulasan/foto/` atau `/reviews/photo/`). Seluruh URL scraper eksternal dari
/// server yang belum diverifikasi manual di `exactVerifiedPhotosByCode` ditolak
/// agar tidak pernah menampilkan foto hidangan yang melenceng dari nama resep.
bool isAcceptableApiPhoto(String rawUrl) {
  final resolved = resolveBackendPhotoUrl(rawUrl);
  if (resolved.isEmpty) return false;
  final lower = resolved.toLowerCase();
  if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
    return false;
  }
  final path = Uri.tryParse(resolved)?.path.toLowerCase() ?? lower;
  if (path.endsWith('.svg') || path.endsWith('.gif')) return false;
  return path.contains('/ulasan/foto/') || path.contains('/reviews/photo/');
}

/// Daftar foto lokal `assets/images/recipes/` yang terdeteksi otomatis dari
/// AssetManifest. Nama berkas: `<recipe_code>.jpg` atau nomor urut `1.jpg`-`297.jpg`.
const List<String> _bundledRecipeAssetPaths = <String>[
  'assets/images/recipes/1.jpeg',
  'assets/images/recipes/10.jpg',
  'assets/images/recipes/100.jpg',
  'assets/images/recipes/102.jpg',
  'assets/images/recipes/11.jpg',
  'assets/images/recipes/117.jpg',
  'assets/images/recipes/12.jpg',
  'assets/images/recipes/120.jpg',
  'assets/images/recipes/13.jpg',
  'assets/images/recipes/132.jpg',
  'assets/images/recipes/14.jpg',
  'assets/images/recipes/148.jpg',
  'assets/images/recipes/149.jpg',
  'assets/images/recipes/15.jpg',
  'assets/images/recipes/150.jpg',
  'assets/images/recipes/151.jpg',
  'assets/images/recipes/152.jpg',
  'assets/images/recipes/153.jpg',
  'assets/images/recipes/154.jpg',
  'assets/images/recipes/155.jpg',
  'assets/images/recipes/156.jpg',
  'assets/images/recipes/157.jpg',
  'assets/images/recipes/16.jpg',
  'assets/images/recipes/160.jpg',
  'assets/images/recipes/17.jpg',
  'assets/images/recipes/174.jpg',
  'assets/images/recipes/175.jpg',
  'assets/images/recipes/18.jpg',
  'assets/images/recipes/180.jpg',
  'assets/images/recipes/19.jpg',
  'assets/images/recipes/2.jpg',
  'assets/images/recipes/20.jpg',
  'assets/images/recipes/202.jpg',
  'assets/images/recipes/21.jpg',
  'assets/images/recipes/22.jpg',
  'assets/images/recipes/221.jpg',
  'assets/images/recipes/223.jpg',
  'assets/images/recipes/226.jpg',
  'assets/images/recipes/229.jpg',
  'assets/images/recipes/23.jpg',
  'assets/images/recipes/24.jpg',
  'assets/images/recipes/247.jpg',
  'assets/images/recipes/25.jpg',
  'assets/images/recipes/250.jpg',
  'assets/images/recipes/26.jpg',
  'assets/images/recipes/268.jpg',
  'assets/images/recipes/27.jpg',
  'assets/images/recipes/279.jpg',
  'assets/images/recipes/28.jpg',
  'assets/images/recipes/284.jpg',
  'assets/images/recipes/29.jpg',
  'assets/images/recipes/3.jpg',
  'assets/images/recipes/30.jpg',
  'assets/images/recipes/31.jpg',
  'assets/images/recipes/32.jpg',
  'assets/images/recipes/33.jpg',
  'assets/images/recipes/34.jpg',
  'assets/images/recipes/35.jpg',
  'assets/images/recipes/36.jpg',
  'assets/images/recipes/37.jpg',
  'assets/images/recipes/38.jpg',
  'assets/images/recipes/39.jpg',
  'assets/images/recipes/4.jpg',
  'assets/images/recipes/40.jpg',
  'assets/images/recipes/41.jpg',
  'assets/images/recipes/42.jpg',
  'assets/images/recipes/43.jpg',
  'assets/images/recipes/44.jpg',
  'assets/images/recipes/45.jpg',
  'assets/images/recipes/46.jpg',
  'assets/images/recipes/47.jpg',
  'assets/images/recipes/48.jpg',
  'assets/images/recipes/49.jpg',
  'assets/images/recipes/5.jpg',
  'assets/images/recipes/50.jpg',
  'assets/images/recipes/51.jpg',
  'assets/images/recipes/52.jpg',
  'assets/images/recipes/53.jpg',
  'assets/images/recipes/54.jpg',
  'assets/images/recipes/55.jpg',
  'assets/images/recipes/56.jpg',
  'assets/images/recipes/57.jpg',
  'assets/images/recipes/58.jpg',
  'assets/images/recipes/59.jpg',
  'assets/images/recipes/6.jpg',
  'assets/images/recipes/60.jpg',
  'assets/images/recipes/61.jpg',
  'assets/images/recipes/62.jpg',
  'assets/images/recipes/63.jpg',
  'assets/images/recipes/64.jpg',
  'assets/images/recipes/65.jpg',
  'assets/images/recipes/66.jpg',
  'assets/images/recipes/67.jpg',
  'assets/images/recipes/68.jpg',
  'assets/images/recipes/69.jpg',
  'assets/images/recipes/7.jpg',
  'assets/images/recipes/70.jpg',
  'assets/images/recipes/71.jpg',
  'assets/images/recipes/72.jpg',
  'assets/images/recipes/73.jpg',
  'assets/images/recipes/74.jpg',
  'assets/images/recipes/75.jpg',
  'assets/images/recipes/76.jpg',
  'assets/images/recipes/77.jpg',
  'assets/images/recipes/78.jpg',
  'assets/images/recipes/79.jpg',
  'assets/images/recipes/8.jpg',
  'assets/images/recipes/80.jpg',
  'assets/images/recipes/81.jpg',
  'assets/images/recipes/82.jpg',
  'assets/images/recipes/83.jpg',
  'assets/images/recipes/84.jpg',
  'assets/images/recipes/85.jpg',
  'assets/images/recipes/86.jpg',
  'assets/images/recipes/87.jpg',
  'assets/images/recipes/88.jpg',
  'assets/images/recipes/9.jpg',
  'assets/images/recipes/93.jpg',
];

class RecipeAssetPhotos {
  RecipeAssetPhotos._();

  static final RecipeAssetPhotos instance = RecipeAssetPhotos._();

  static final Map<String, String> _initialPhotos = Map<String, String>.unmodifiable(
    mapAssetFilesToCodes(_bundledRecipeAssetPaths),
  );

  final ValueNotifier<Map<String, String>> photosByCode =
      ValueNotifier<Map<String, String>>(_initialPhotos);
  Future<void>? _loading;

  String? assetFor(String recipeCode) => photosByCode.value[recipeCode];

  /// Memuat daftar aset sekali saja; aman dipanggil berulang.
  Future<void> ensureLoaded([AssetBundle? bundle]) {
    return _loading ??= _load(bundle ?? rootBundle);
  }

  Future<void> _load(AssetBundle bundle) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      final detected = mapAssetFilesToCodes(manifest.listAssets());
      if (detected.isNotEmpty) {
        photosByCode.value = Map<String, String>.unmodifiable({
          ..._initialPhotos,
          ...detected,
        });
      }
    } catch (_) {
      // Manifest tidak tersedia (mis. sebagian lingkungan tes): tetap gunakan foto bundel awal.
    }
  }

  @visibleForTesting
  void debugSetPhotos(Map<String, String> photos) {
    _loading = Future<void>.value();
    photosByCode.value = Map<String, String>.unmodifiable(photos);
  }

  @visibleForTesting
  void debugReset() {
    _loading = null;
    photosByCode.value = _initialPhotos;
  }
}

/// Memetakan daftar path aset ke `recipe_code` (nama kode atau nomor urut 1-297).
Map<String, String> mapAssetFilesToCodes(Iterable<String> assetPaths) {
  final result = <String, String>{};
  for (final path in assetPaths) {
    if (!path.startsWith(_recipeAssetDir)) continue;
    final fileName = path.substring(_recipeAssetDir.length);
    if (fileName.contains('/')) continue;
    final lower = fileName.toLowerCase();
    final ext = _assetExtensions.where(lower.endsWith).firstOrNull;
    if (ext == null) continue;
    final stem = fileName.substring(0, fileName.length - ext.length).trim();
    final number = int.tryParse(stem);
    String? code;
    if (number != null) {
      if (number >= 1 && number <= firstCatalogRecipeCodes.length) {
        code = firstCatalogRecipeCodes[number - 1];
      }
    } else {
      final upper = stem.toUpperCase();
      code = upper.startsWith('RCP-') ? upper : null;
    }
    if (code != null) result.putIfAbsent(code, () => path);
  }
  return result;
}

/// Registri anti-duplikat: satu URL foto hanya boleh dipakai oleh satu resep.
class RecipeVisualRegistry {
  RecipeVisualRegistry._();

  static final RecipeVisualRegistry instance = RecipeVisualRegistry._();

  final Map<String, String> _ownerByUrl = <String, String>{};

  /// Mengklaim [url] untuk resep [ownerKey]; `false` bila sudah dipakai resep lain.
  bool claim(String url, String ownerKey) {
    final key = url.trim().toLowerCase();
    if (key.isEmpty || ownerKey.isEmpty) return true;
    final owner = _ownerByUrl.putIfAbsent(key, () => ownerKey);
    return owner == ownerKey;
  }

  /// Mengklaim foto katalog secara berurutan (kode A-Z) agar hasilnya konsisten.
  void syncCatalog(Iterable<RecipeSummary> recipes) {
    final sorted = recipes.toList()
      ..sort((a, b) => a.recipeCode.compareTo(b.recipeCode));
    for (final recipe in sorted) {
      resolveRecipeVisual(
        recipeName: recipe.name,
        mealType: recipe.mealType,
        apiPhoto: recipe.photo,
        recipeCode: recipe.recipeCode,
      );
    }
  }

  @visibleForTesting
  void clear() => _ownerByUrl.clear();
}

String? _formatPhotoCredit(RecipePhoto photo) {
  final creator = photo.creator?.trim() ?? '';
  final license = photo.licenseName?.trim() ?? '';
  if (creator.isEmpty && license.isEmpty) return null;
  return 'Foto: ${creator.isNotEmpty ? creator : 'Kontributor'}'
      '${license.isNotEmpty ? ' ($license)' : ''}';
}

/// Mengenali kategori kuliner berdasarkan nama resep dan waktu makan.
CulinaryCategory detectCulinaryCategory(String recipeName, [String mealType = '']) {
  final lower = recipeName.toLowerCase();
  if (_containsAny(lower, const [
    'ikan',
    'tongkol',
    'patin',
    'lele',
    'udang',
    'cumi',
    'tuna',
    'bandeng',
    'teri',
    'gurame',
    'cakalang',
    'mujair',
  ])) {
    return CulinaryCategory.seafood;
  }
  if (_containsAny(lower, const ['ayam', 'bebek', 'ati ampela'])) {
    return CulinaryCategory.poultry;
  }
  if (_containsAny(lower, const [
    'tahu',
    'tempe',
    'telur',
    'omelet',
    'dadar',
  ])) {
    return CulinaryCategory.tofuTempehEgg;
  }
  if (_containsAny(lower, const [
    'sayur',
    'bening',
    'sop',
    'sup',
    'soto',
    'bayam',
    'kangkung',
    'capcay',
    'lodeh',
    'asem',
  ])) {
    return CulinaryCategory.greensSoup;
  }
  if (_containsAny(lower, const [
    'nasi',
    'mie',
    'mi ',
    'bihun',
    'kwetiau',
    'tumis',
    'oseng',
    'cah ',
    'bubur',
  ])) {
    return CulinaryCategory.riceNoodleWok;
  }
  if (mealType == 'sarapan') return CulinaryCategory.tofuTempehEgg;
  return CulinaryCategory.general;
}

/// Mencocokkan kata/frasa utuh agar `bayam` tidak terbaca sebagai `ayam`,
/// atau `tahun` sebagai `tahu`.
bool _containsAny(String haystack, List<String> needles) {
  for (final needle in needles) {
    final phrase = RegExp.escape(needle.trim());
    if (phrase.isEmpty) continue;
    if (RegExp('(^|[^a-z])$phrase(\$|[^a-z])').hasMatch(haystack)) {
      return true;
    }
  }
  return false;
}

/// Menentukan foto resep dengan urutan prioritas eksak (tanpa pencocokan kata kunci):
/// 1. foto lokal `assets/images/recipes/`, 2. foto terverifikasi per kode,
/// 3. foto server yang lolos audit. Satu URL hanya untuk satu resep.
ResolvedRecipeVisual resolveRecipeVisual({
  required String recipeName,
  String mealType = '',
  RecipePhoto? apiPhoto,
  String recipeCode = '',
}) {
  final category = detectCulinaryCategory(recipeName, mealType);
  final code = resolveRecipeCode(recipeCode: recipeCode, recipeName: recipeName);

  if (code.isNotEmpty) {
    final asset = RecipeAssetPhotos.instance.assetFor(code);
    if (asset != null) {
      return ResolvedRecipeVisual(category: category, assetPath: asset);
    }
  }

  final ownerKey = canonicalRecipeName(recipeName).isNotEmpty
      ? canonicalRecipeName(recipeName)
      : code;
  final candidates = <RecipePhoto>[
    if (code.isNotEmpty && exactVerifiedPhotosByCode[code] != null)
      exactVerifiedPhotosByCode[code]!,
    if (apiPhoto != null && isAcceptableApiPhoto(apiPhoto.imageUrl)) apiPhoto,
  ];
  for (final photo in candidates) {
    final url = resolveBackendPhotoUrl(photo.imageUrl);
    if (RecipeVisualRegistry.instance.claim(url, ownerKey)) {
      return ResolvedRecipeVisual(
        category: category,
        imageUrl: url,
        creditLabel: _formatPhotoCredit(photo),
      );
    }
  }

  return ResolvedRecipeVisual(category: category);
}

/// Widget visual resep serbaguna (thumbnail kartu maupun banner Detail Resep):
/// foto lokal/berlisensi bila ada, atau ilustrasi vektor `CustomPaint` bila
/// offline, gagal muat, atau belum ada foto yang cocok 1-ke-1.
class RecipeVisual extends StatelessWidget {
  const RecipeVisual({
    super.key,
    required this.recipeName,
    this.mealType = '',
    this.apiPhoto,
    this.recipeCode = '',
    this.compact = false,
  });

  final String recipeName;
  final String mealType;
  final RecipePhoto? apiPhoto;
  final String recipeCode;

  /// `true` untuk thumbnail kartu daftar resep; `false` untuk banner lebar di Detail Resep.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final assets = RecipeAssetPhotos.instance;
    assets.ensureLoaded();
    return ValueListenableBuilder<Map<String, String>>(
      valueListenable: assets.photosByCode,
      builder: (context, _, _) => _buildVisual(),
    );
  }

  Widget _buildVisual() {
    final resolved = resolveRecipeVisual(
      recipeName: recipeName,
      mealType: mealType,
      apiPhoto: apiPhoto,
      recipeCode: recipeCode,
    );

    final artwork = RecipeArtworkCanvas(
      category: resolved.category,
      compact: compact,
    );

    if (!resolved.hasPhoto) return artwork;

    final cacheWidth = compact ? 480 : 1200;
    return Stack(
      fit: StackFit.expand,
      children: [
        artwork,
        if (resolved.hasAssetPhoto)
          Image.asset(
            resolved.assetPath!,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => artwork,
          )
        else
          Image.network(
            resolved.imageUrl!,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => artwork,
          ),
      ],
    );
  }
}

/// Kanvas ilustrasi kuliner kustom berbasis `CustomPaint` dengan palet resmi `AppColors`.
class RecipeArtworkCanvas extends StatelessWidget {
  const RecipeArtworkCanvas({
    super.key,
    required this.category,
    this.compact = false,
  });

  final CulinaryCategory category;
  final bool compact;

  IconData get _categoryIcon => switch (category) {
    CulinaryCategory.seafood => Icons.set_meal_rounded,
    CulinaryCategory.poultry => Icons.dinner_dining_rounded,
    CulinaryCategory.greensSoup => Icons.soup_kitchen_rounded,
    CulinaryCategory.tofuTempehEgg => Icons.egg_alt_rounded,
    CulinaryCategory.riceNoodleWok => Icons.ramen_dining_rounded,
    CulinaryCategory.general => Icons.restaurant_menu_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CulinaryBackdropPainter(category: category),
      child: Center(
        child: compact
            ? Icon(_categoryIcon, color: AppColors.green, size: 26)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Icon(
                      _categoryIcon,
                      color: AppColors.green,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      category.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CulinaryBackdropPainter extends CustomPainter {
  const _CulinaryBackdropPainter({required this.category});

  final CulinaryCategory category;

  @override
  void paint(Canvas canvas, Size size) {
    final bgColor = switch (category) {
      CulinaryCategory.tofuTempehEgg => AppColors.warnSoft,
      CulinaryCategory.seafood || CulinaryCategory.greensSoup => AppColors.soft,
      _ => AppColors.canvas,
    };
    final accentColor = switch (category) {
      CulinaryCategory.tofuTempehEgg => AppColors.warn.withValues(alpha: 0.14),
      CulinaryCategory.poultry => AppColors.greenMid.withValues(alpha: 0.16),
      _ => AppColors.lime.withValues(alpha: 0.55),
    };

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = bgColor,
    );

    // Lingkaran aksen dekoratif ala identitas visual header TAKARKUY.
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.2),
      size.shortestSide * 0.42,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      Offset(size.width * 0.14, size.height * 0.85),
      size.shortestSide * 0.34,
      Paint()..color = AppColors.line.withValues(alpha: 0.45),
    );

    // Garis lengkung mangkuk/piring minimalis di latar.
    final strokePaint = Paint()
      ..color = AppColors.green.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final arcRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.62),
      width: size.shortestSide * 0.72,
      height: size.shortestSide * 0.42,
    );
    canvas.drawArc(arcRect, 0, math.pi, false, strokePaint);
  }

  @override
  bool shouldRepaint(_CulinaryBackdropPainter oldDelegate) =>
      oldDelegate.category != category;
}
