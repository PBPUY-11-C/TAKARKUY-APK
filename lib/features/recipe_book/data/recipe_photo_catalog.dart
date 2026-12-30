/// Tabel foto resep yang dibundel di aplikasi; aturan pemakaiannya ada di `widgets/recipe_visual.dart`.
library;

import 'recipe_models.dart';

/// Seluruh 297 resep aktif katalog (urut A-Z dari `GET /api/recipes/`).
/// Urutan dipakai untuk nama berkas bernomor `1.jpg` ... `297.jpg`.
const List<String> catalogRecipeCodes = <String>[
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

/// Foto berlisensi terbuka (non-AI, bukan TheMealDB) yang sudah dicek cocok
/// 1-ke-1 dengan resepnya. Dipakai bila belum ada foto lokal untuk kode tersebut.
const Map<String, RecipePhoto> verifiedPhotosByCode = <String, RecipePhoto>{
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
  'RCP-KAGGLE-3934445': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/8ee0d3e054-Ayam_Ungkep_092759.jpg',
    creator: 'Abdul Hanif Arromy',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-KAGGLE-4471433': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/c6cfcb8d60-Ayam_Kecap_3.jpg',
    creator: 'Gunawan Kartapranata',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-KAGGLE-4471562': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/af6b2c7c8d-Fried_Chicken_in_Uncle_K_Nine_Hotel_branch_-_Palembang_SS.jpg',
    creator: 'Firzafp',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-KAGGLE-4471738': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/11a5b67ac5-Ayam_Kremes_Bu_Lanny.jpg',
    creator: 'Ardfeb',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-KAGGLE-4471956': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/502f4671d9-Ayam_Bulungan.jpg',
    creator: 'Yasmina Haryono',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-KAGGLE-4472084': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6f19e0be4c-Liat_Portal_for_Foodie_Disorder_-_Dinosaur_Shaped_Chicken_Nuggets_with_Fresh_Sal.jpg',
    creator: 'HaJunkiyada',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-KAGGLE-4472222': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/23bad1a139-Ayam_Suwir_Rica-Rica_1.jpg',
    creator: 'Sofi Solihah',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-KAGGLE-4472482': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5e53e955db-Chicken_nuggets_and_ketchup_with_a_spoon.jpg',
    creator: 'Philsacor',
    licenseName: 'CC0',
  ),
  'RCP-KAGGLE-4473027': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/2f1cf175cd-Ayam_Woku_Manado-3.jpg',
    creator: 'Oceanmuse',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-KAGGLE-4473057': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/afde05720b-Ayam_Cabe_Garam.jpg',
    creator: 'Aqilla Rahmi',
    licenseName: 'CC0',
  ),
  'RCP-MDL-0009': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/8799298e6e-Zaalouk_Moroccan_cooked_eggplant_and_tomato_salad_garnished_with_herbs.jpg',
    creator: 'الحمازي',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0021': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/7532cf3ad4-Cakalang_Garo_Rica.jpg',
    creator: 'Supardisahabu',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0023': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/46fbb635ed-Nasi_Uduk_with_emping.jpg',
    creator: 'Dina Middin from Jakarta, Indonesia',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MDL-0053': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/8c76e60162-Empal_Gepuk_Daging_and_Cumi_Asin.jpg',
    creator: 'Gunawan Kartapranata',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0082': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e04095968d-Sayur_SoTempeTahu.jpg',
    creator: 'DARMAS SB 9',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0162': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/1d66246caf-Ikan_Pindang_Balado.jpg',
    creator: 'Abdul Hanif Arromy',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-0163': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e3763a32b4-Cakalang_Bakar_Rica.jpg',
    creator: 'Supardisahabu',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0174': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/692ef053ab-Pps_tahu_4.jpg',
    creator: 'Affandy Murad',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0203': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/c7622b6b12-Sambal_Goreng_Ati.jpg',
    creator: 'fitri agung from Pekanbaru, Riau, Indonesia, Indonesia',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MDL-0224': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/d60cd2a03b-Ikan_Cakalang_Bakar_-_1.jpg',
    creator: 'Hasnanf',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-0276': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/b91394f3ff-Gulai_tempe_jo_tahu2.jpg',
    creator: 'Onyaso',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0279': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e7ec1da4c8-Gulai_ati_rempela_usus_ayam.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MDL-0289': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/a45c9498ae-Empal_Gepuk.jpg',
    creator: 'Rainaldy Dwiatmoko',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0292': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6fccf17491-Ayam_panggang_Minang-style_roasted_chicken_at_Pagi_Sore_Babat_Supat.jpg',
    creator: 'Firzafp',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0298': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/050edb115d-Pindang_serani_170526-5307134_krm.jpg',
    creator: 'Wibowo Djatmiko (Wie146)',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0371': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/91bd0c7d19-Ayam_Balado_101722.jpg',
    creator: 'Abdul Hanif Arromy',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-0454': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6ec897a88d-Telur_Ayam_Bali.jpg',
    creator: 'Indonesiagood',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-0457': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/ef242972b9-Nasi_uduk.jpg',
    creator: 'Sakurai Midori',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MDL-0479': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5cef79585e-Ayam_Kecap_2.jpg',
    creator: 'Gunawan Kartapranata',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0504': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/1c7bc92e09-Pps_tahu_3.jpg',
    creator: 'Affandy Murad',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0589': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/d963aea81d-Gulai_Telur_101515.jpg',
    creator: 'Abdul Hanif Arromy',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-0610': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/466b4ad182-Opor_ayam_4.jpg',
    creator: 'Affandy Murad',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0837': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e320f3a6bb-Chicken_Cutlet_001.jpg',
    creator: 'Ocdp',
    licenseName: 'CC0',
  ),
  'RCP-MDL-0873': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5cb8e72b5b-Sambal_goreng_kentang.jpg',
    creator: 'Midori',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MDL-0896': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/846ff40ae1-Gulai_Ikan_101659.jpg',
    creator: 'Abdul Hanif Arromy',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-0900': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/7f8eec02a6-Ayam_penyet_Ria.jpg',
    creator: 'D.W. Fisher-Freberg',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-0974': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/32f21e8a8d-Gulai_ayam.jpg',
    creator: 'Midori',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MDL-1010': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/4c65d16913-Ayam_betutu_khas_Gilimanuk.jpg',
    creator: 'Ezagren',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-1027': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/a887a96f67-Pps_Tahu.jpg',
    creator: 'Pitchrigi',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-1033': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/7eb7e26a81-Ayam_Kecap_Sriwijaya.jpg',
    creator: 'Fernandotri',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-1041': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/169c6877b7-Telur_nasi_campur_Rantepao.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MDL-1043': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6f42d9816a-Telur_bumbu_Bali.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MDL-1090': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/0d6aae5e15-Bandeng_Balado_101312.jpg',
    creator: 'Abdul Hanif Arromy',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MDL-1120': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/57ca764bb2-Laksan_1.jpg',
    creator: 'Gunawan Kartapranata',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MDL-1157': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/775e93150c-Ayam_bakar_khas_Taliwang_2.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MDL-1334': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/9630d33e8e-Crushed_Fried_Chicken_with_Chilli_Sambal_in_Indonesian_Train_Restaurant.jpg',
    creator: 'Bajinra',
    licenseName: 'CC0',
  ),
  'RCP-MVP-001': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/435ffbe77e-Hangzhou_by_TheTokl_-_35.jpg',
    creator: 'TheTokl',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-004': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/9d05f55e3c-Sayur_green_beans_16667983293.jpg',
    creator: 'sunny mama',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-MVP-006': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/ba9a32f8d1-Fish_with_hot_chilly.jpg',
    creator: 'Sanko',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-007': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/1c1754517e-Ikan_bakar_bumbu_tomat_Makassar.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-008': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/44dc175c0e-Sajian_sapi_lada_hitam.jpg',
    creator: 'Pinerineks',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-009': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/448c4f6163-Cah_kangkung_pedas.jpg',
    creator: 'Cendy00',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MVP-010': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/8b03db54df-Tumis_Bayam_Mempawah.jpg',
    creator: 'Zhilal Darma',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-012': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/c9c3335fbb-Binte_Biluhuta.jpg',
    creator: 'Supardisahabu',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-013': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/624bedc1d5-Scrambled_eggs_with_basil.jpg',
    creator: 'OmegaFallon',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MVP-014': RecipePhoto(
    imageUrl:
        'https://pd.w.org/2026/05/9286a1b9397109394.16076364-768x1024.jpeg',
    creator: 'Yam B Chhetri',
    licenseName: 'CC0',
  ),
  'RCP-MVP-015': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/b03ccf07c3-Makanan_dan_Minuman_Tradisional_oleh_Aziz_Firdausy_Wikimedia_Commons_CC_BY-SA_40.jpg',
    creator: 'Pabuaran',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-016': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/21e71d0ff4-Gungoguma_roasted_sweet_potatoes_2.jpg',
    creator: '국립국어원',
    licenseName: 'CC BY-SA 2.0 KR',
  ),
  'RCP-MVP-018': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/3904deeb5a-Nasi_Capcai_vegetarian_khas_Bangka_2023.jpg',
    creator: 'Cun Cun',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-019': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/ae27354bbf-Cap_Cai.jpg',
    creator: 'Midori',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-020': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/b45b4d43af-Orak-arik_tempe.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-021': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/56c94dd664-Banana_54284068573.jpg',
    creator: 'Choo Yut Shing from Singapore, Singapore',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-022': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5f1ac8fcf5-A_group_of_ripe_bananas_sits_next_to_several_oranges.jpg',
    creator: 'Shixart1985',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-023': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/a9f252c6cb-Slices_of_ripe_peaches_bananas_and_green_melon_are_neatly_arranged_on_a_pink_pla.jpg',
    creator: 'Shixart1985',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-024': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/96431e2ae8-Tropical_Fruit_Platter.jpg',
    creator: 'Phoenixcatering',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-025': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/896c91b072-Starr-170322-7499-Citrus_sinensis-variety_Vanilla_Blood_in_fruit_bowl_with_pepin.jpg',
    creator: 'Forest and Kim Starr',
    licenseName: 'CC BY 3.0 US',
  ),
  'RCP-MVP-027': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/26b9ca0667-Indonesian_fried_rice_with_sliced_cucumbers_tomatoes_and_crackers_July_2012.jpg',
    creator: 'ann_espino',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-029': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5a8a04a2a7-Scrambed_eggs.jpg',
    creator: 'Takeaway',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-030': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/b1cfbe2666-Indonesian_fried_tempeh.jpg',
    creator: 'Sentausa',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-031': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/462d54eb0c-Ubi_Rebus_di_Alun-alun_Jombang.jpg',
    creator: 'Indonesiagood',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MVP-032': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/cd219b26d3-SINGKONG_REBUS.jpg',
    creator: 'Bekti Iswahyuni',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-034': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/50fe9dc1c1-Chicken_and_Vegetable_Stir-Fry_15914100572.jpg',
    creator: 'Yummy O Yummy',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-035': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/15c6d02b4f-Sauted_Tempeh_cropped.jpg',
    creator: 'mattjlc; Sentausa (potongan)',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-036': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/3692df5811-Cap_cai.jpg',
    creator: 'Tks1432',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-037': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/10f0094624-Tumis_kangkung_Makassar.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-038': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/9f8d27aa6f-Nasi_Semur.jpg',
    creator: 'Fido Cahya',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-039': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5e3c5c677e-Ikan_Tude_Bakar.jpg',
    creator: 'Gunawan Kartapranata',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-040': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/54b1e018d9-Capcay_Ayam_Mie_Awek_Prabumulih.jpg',
    creator: 'Clysmic',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MVP-041': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5175b87644-Tom_jued_tahoo.jpg',
    creator: 'Takeaway',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-044': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/8c9a39f1a0-Gymnema_omelette_-_Chiang_Mai_-_2017-07-09_003.jpg',
    creator: 'Iudexvivorum',
    licenseName: 'CC0',
  ),
  'RCP-MVP-046': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6dc6fbcf04-Tempe_tahu.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-047': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/459a20f790-Bubur_kacang_Hijau.jpg',
    creator: 'Irhanz',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-048': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/8e1e7f538f-Banana_egg_pancakes_17024234376.jpg',
    creator: 'sunny mama',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-MVP-050': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/5bb9d60ac4-Nasi_Fuyong_Hai.jpg',
    creator: 'RIchie Adiyat from Djakarta, Endonesa',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-MVP-052': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/3f554338aa-Bubur_kacang_hijau.jpg',
    creator: 'Midori',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-054': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/7a374ddae2-Nasi_Goreng_Ikan_Asin.jpg',
    creator: 'Rizka Budiati from Leicester, United Kingdom',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-055': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e8fae211a0-Uova_strapazzate_e_pomodori_piatto_tradizionale_cinese.jpg',
    creator: 'Mastrocom',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-056': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/f79b6561b0-Banana_Fritters_and_tea_at_Breakfast_plate_at_WikiConference_India_2026.jpg',
    creator: 'Galib Tufan',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-057': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6604048cfe-Sayur_green_beans_16665761274.jpg',
    creator: 'sunny mama',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-MVP-058': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/02f62e9515-Bubur_kacang_hijau_2.jpg',
    creator: 'Adhmi',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-059': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/3ee06a7bad-Healthy_Chicken_and_Vegetables_Stir_Fry_-_49859055253.jpg',
    creator: 'FitTasteTic',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-MVP-060': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/9866031946-Noodle_stir_fry_with_chicken_shrimp_and_broccoli_18471621051.jpg',
    creator: 'jeffreyw',
    licenseName: 'CC BY 2.0',
  ),
  'RCP-MVP-061': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/c44601300e-Telur_Dadar.jpg',
    creator: 'Fido Cahya',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-062': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/38dde6dac3-Ikan_bolu_bakar_sop_saudara.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-063': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/651c0eaacf-Black-Pepper_Beef_Sapi_Lada_Hitam_One_Two_Restaurant_Yogyakarta.jpg',
    creator: 'Crisco 1492',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-064': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/66427e5623-Ikan_panggang_dan_sambal_lampung.jpg',
    creator: 'Taman Renyah',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-065': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/933a8db3d6-Orek_Tempe_Rumahan.jpg',
    creator: 'Aqilla Rahmi',
    licenseName: 'CC BY 4.0',
  ),
  'RCP-MVP-069': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e61fe181d6-HK_Food_Cashew_____Shrimp.jpg',
    creator: 'Swheidycc',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-070': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/844268a423-Ikan_asam_manis_di_Makassar.jpg',
    creator: 'Midori',
    licenseName: 'CC BY 3.0',
  ),
  'RCP-MVP-071': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/a0bc6a69e8-Asian_Chicken_and_Veggie_Stir_Fry_36963101024.jpg',
    creator: 'A Healthier Michigan from Detroit, United States',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-MVP-072': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/bce950ff65-0793Pampango_and_Bulacan_foods_cuisine_18.jpg',
    creator: 'Judgefloro',
    licenseName: 'CC0',
  ),
  'RCP-MVP-074': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/dd449dc5e1-Sopa_de_vegetales.jpg',
    creator: 'Luxbane',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-076': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/46c00558d5-DSCF1008_A_colorful_stir-fry_of_shrimp_broccoli_cauliflower_carrots_and_mushroom.jpg',
    creator: 'PattayaPatrol',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-077': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/517a24a01d-Green_beans_carrots_potatoes_and_beef_-_Arlington_MA.jpg',
    creator: 'Daderot',
    licenseName: 'CC0',
  ),
  'RCP-MVP-078': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/01d947dfbf-Ikan_tude_bakar.jpg',
    creator: 'Midori',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-081': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/f948271d0f-Cha-om_omelette.jpg',
    creator: 'Wagaung at English Wikipedia',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-MVP-082': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/cb04a62e0f-Kangkungblacan.jpg',
    creator: 'Indradi Soemardjan http://www.indrani.net',
    licenseName: 'CC BY 2.5',
  ),
  'RCP-MVP-085': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/83c4f872fb-Kai_phat_khing.jpg',
    creator: 'Takeaway',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-086': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/e943e1f0fb-Kering_tempe.jpg',
    creator: 'Wiwik P',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-MVP-087': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/17f8076674-Vegetable_Hidden_Shrimp_Soup_66138643.jpg',
    creator: 'Adipradanailham',
    licenseName: 'CC BY-SA 3.0',
  ),
  'RCP-TMDB-52771': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6588c6bcee-Penne_Arrabbiata.jpg',
    creator: 'Petar Milošević',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-TMDB-52998': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/6d05990d33-Irish_Beef_Stew_34046928633.jpg',
    creator: 'A Healthier Michigan from Detroit, United States',
    licenseName: 'CC BY-SA 2.0',
  ),
  'RCP-TMDB-53076': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/301fccc10c-Omelette_Sandwich.jpg',
    creator: 'Omya kitchen',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-TMDB-53092': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/2e9cb36d35-Zeytinyal_yeil_fasulye.jpg',
    creator: 'E4024',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-TMDB-53281': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/ba6e9edc24-Qofte_shtpie_me_lng.jpg',
    creator: 'MirelaAndoni',
    licenseName: 'CC BY-SA 4.0',
  ),
  'RCP-TMDB-53288': RecipePhoto(
    imageUrl:
        '/static/catalog/recipe_photos/77141199b1-Moroccan_Grilled_Red_Pepper_Salad.jpg',
    creator: 'Ni4535',
    licenseName: 'CC BY 4.0',
  ),
};

/// Daftar foto lokal `assets/images/recipes/` yang terdeteksi otomatis dari
/// AssetManifest. Nama berkas: `<recipe_code>.jpg` atau nomor urut `1.jpg`-`297.jpg`.
const List<String> bundledRecipePhotoAssets = <String>[
  'assets/images/recipes/1.jpeg',
  'assets/images/recipes/10.jpg',
  'assets/images/recipes/14.jpg',
  'assets/images/recipes/150.jpg',
  'assets/images/recipes/152.jpg',
  'assets/images/recipes/153.jpg',
  'assets/images/recipes/154.jpg',
  'assets/images/recipes/155.jpg',
  'assets/images/recipes/156.jpg',
  'assets/images/recipes/16.jpg',
  'assets/images/recipes/160.jpg',
  'assets/images/recipes/17.jpg',
  'assets/images/recipes/174.jpg',
  'assets/images/recipes/175.jpg',
  'assets/images/recipes/180.jpg',
  'assets/images/recipes/19.jpg',
  'assets/images/recipes/2.jpg',
  'assets/images/recipes/202.jpg',
  'assets/images/recipes/21.jpg',
  'assets/images/recipes/221.jpg',
  'assets/images/recipes/223.jpg',
  'assets/images/recipes/226.jpg',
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
  'assets/images/recipes/29.jpg',
  'assets/images/recipes/3.jpg',
  'assets/images/recipes/30.jpg',
  'assets/images/recipes/33.jpg',
  'assets/images/recipes/34.jpg',
  'assets/images/recipes/35.jpg',
  'assets/images/recipes/37.jpg',
  'assets/images/recipes/40.jpg',
  'assets/images/recipes/43.jpg',
  'assets/images/recipes/45.jpg',
  'assets/images/recipes/46.jpg',
  'assets/images/recipes/47.jpg',
  'assets/images/recipes/48.jpg',
  'assets/images/recipes/49.jpg',
  'assets/images/recipes/52.jpg',
  'assets/images/recipes/53.jpg',
  'assets/images/recipes/55.jpg',
  'assets/images/recipes/56.jpg',
  'assets/images/recipes/57.jpg',
  'assets/images/recipes/58.jpg',
  'assets/images/recipes/6.jpg',
  'assets/images/recipes/62.jpg',
  'assets/images/recipes/65.jpg',
  'assets/images/recipes/66.jpg',
  'assets/images/recipes/67.jpg',
  'assets/images/recipes/68.jpg',
  'assets/images/recipes/69.jpg',
  'assets/images/recipes/7.jpg',
  'assets/images/recipes/70.jpg',
  'assets/images/recipes/72.jpg',
  'assets/images/recipes/73.jpg',
  'assets/images/recipes/74.jpg',
  'assets/images/recipes/75.jpg',
  'assets/images/recipes/77.jpg',
  'assets/images/recipes/78.jpg',
  'assets/images/recipes/8.jpg',
  'assets/images/recipes/81.jpg',
  'assets/images/recipes/82.jpg',
  'assets/images/recipes/83.jpg',
  'assets/images/recipes/84.jpg',
  'assets/images/recipes/86.jpg',
  'assets/images/recipes/87.jpg',
  'assets/images/recipes/88.jpg',
];
