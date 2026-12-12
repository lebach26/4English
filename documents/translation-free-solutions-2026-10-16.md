# Giải quyết bốn hạn chế của tra từ và dịch câu, không tốn phí · Gaplai Bản 0

| | |
|---|---|
| Ngày | 16/10/2026 |
| Tiếp nối | [translation-research-2026-10-16.md](translation-research-2026-10-16.md) |
| Ràng buộc | Không dùng mô hình AI, API dịch, hay dịch vụ từ điển trả phí |
| Môi trường | Windows, Flutter 3.27.4; **không có thiết bị Android/iOS, không có SDK native** |

## 1. Dịch câu: ML Kit trên máy (đã tích hợp)

### 1.1 Kiểm chứng

| Câu hỏi | Kết quả | Nguồn |
|---|---|---|
| Có hỗ trợ Anh → Việt? | Có (`TranslateLanguage.vietnamese`, mã `vi`) | Mã nguồn plugin, enum `TranslateLanguage` |
| Plugin Flutter còn bảo trì? | Có. `google_mlkit_translation` (flutter-ml.dev): bản 0.15.1 phát hành 08/2026 | pub.dev API |
| Bản nào khớp dự án? | **0.11.1**: AGP 7.4.2, compileSdk 34, minSdk 21, iOS 12. Dự án: AGP 7.4.2, compileSdk 34, minSdk 26, iOS 13 | `build.gradle` và `.podspec` của từng bản |
| Vì sao không dùng bản mới hơn? | 0.12.0 đòi iOS 15.5. 0.13.0 đòi compileSdk 35 và AGP 8.7. 0.13.1 trở lên đòi Flutter ≥ 3.32 | Như trên |
| SDK native | Android `com.google.mlkit:translate:17.0.3` (cùng bản với 0.13/0.14). iOS `GoogleMLKit/Translate ~> 6.0.0` | Như trên |
| Mô hình | Tải theo yêu cầu, khoảng 30 MB mỗi ngôn ngữ theo tài liệu ML Kit. App tải cả `en` và `vi`. ML Kit **không báo tiến độ tải** | Tài liệu ML Kit; `ModelManager` của plugin |
| Ngoại tuyến | Theo thiết kế của ML Kit: dịch chạy trên máy sau khi đã tải mô hình. **Chưa kiểm trên thiết bị** | — |
| Giấy phép | Plugin: MIT. ML Kit: miễn phí, chịu điều khoản API của Google ML Kit. App ghi nguồn "Dịch trên máy bằng ML Kit" (YC-3.7) | `LICENSE` của plugin |
| Chất lượng | Mô hình dịch máy nhỏ chạy trên máy, chỉ thấy một câu: được với câu đơn giản; yếu với thành ngữ, cụm động từ, đại từ cần ngữ cảnh, câu rất dài. **Không phải bản dịch chuyên nghiệp** | Đặc tính dịch máy trên máy; cần đo bằng bộ câu ở mục 4 |

**Phát hiện khi đọc mã native của plugin:** `translateText` tự gọi `downloadModelIfNeeded()` mà không kèm điều kiện Wi-Fi. Nếu gọi dịch khi chưa có mô hình, plugin sẽ lặng lẽ tải khoảng 30 MB bằng dữ liệu di động, trái YC-3.3. Vì vậy app **không bao giờ gọi dịch khi mô hình chưa sẵn sàng**.

Các phương án thay thế (Bergamot, Argos Translate) không cần đến, vì ML Kit dùng được với toolchain hiện tại. Cả hai cũng cần thêm cầu nối native và gói mô hình riêng, nên không đáng chọn ở thời điểm này.

### 1.2 Đã làm

- **`MlKitTranslationService`** (data):
  - Trạng thái mô hình: chưa kiểm, chưa tải, đang tải, sẵn sàng, lỗi.
  - Tải `en` và `vi`; nhiều lời gọi cùng lúc dùng chung một lần tải.
  - Một bộ dịch dùng lại cho mọi câu; `release()` khi rời màn đọc (YC-3.8).
  - Chưa có mô hình thì trả `modelMissing` khi còn mạng, `offlineNoModel` khi mất mạng.
- **Bảng tra**:
  - Wi-Fi: tự tải, hiện "Đang tải bộ dịch câu…", tải xong thì dịch luôn.
  - Dữ liệu di động: hỏi bằng LK-03; "Để sau" thì không tải và không báo lỗi.
  - Tải lỗi: báo lỗi kèm Thử lại.
- **Màn đọc**: tự tải nền khi có Wi-Fi. **Cài đặt**: hiện trạng thái thật của bộ dịch.
- **Tầng có sẵn** `TranslationRepositoryImpl` (cache, khử trùng, hết giờ, chia câu dài) bọc quanh động cơ ML Kit.

## 2. Đo hiệu năng

### 2.1 Bộ đo trên thiết bị (đã viết, **chưa chạy**: không có thiết bị)

`app/integration_test/lookup_translation_benchmark_test.dart`:

```bash
cd app
flutter devices
flutter test integration_test/lookup_translation_benchmark_test.dart -d <id> --flavor develop
# Lần đầu, cho phép tải mô hình (đo riêng thời gian tải):
flutter test integration_test/lookup_translation_benchmark_test.dart -d <id> --flavor develop \
  --dart-define=BENCH_DOWNLOAD=true
# Kiểm tra ngoại tuyến: bật chế độ máy bay SAU khi đã tải mô hình, rồi:
flutter test integration_test/lookup_translation_benchmark_test.dart -d <id> --flavor develop \
  --dart-define=BENCH_EXPECT_OFFLINE=true
```

| Nhóm | Số đo (dòng `BENCH {…}`) |
|---|---|
| SQLCipher | `db_open` (chép asset + mở, đo riêng); `query_plan` (phải là SEARCH … USING INDEX); `sqlcipher_query_first_round` và `sqlcipher_query_repeat_rounds` (truy vấn thô, 27 từ × 5 vòng) |
| Đường tra của app | `senses_file_load`; `lookup_cache_miss` (dạng gốc + nghĩa có cấu trúc); `lookup_cache_hit`; `sense_ranking` |
| ML Kit | `model_check`; `translate_without_model` (phải là `modelMissing` hoặc `offlineNoModel`, không tự tải); `model_download` (đo riêng); `translate_first_after_init`; `translate_warm_short`, `translate_warm_long`; `translate_repeat_cached` |

Mỗi số đo có trung vị, nhỏ nhất, lớn nhất, p95 (khi có ≥ 20 mẫu), số lỗi, hệ điều hành và phiên bản, số nhân CPU. Thời gian đo bằng `Stopwatch` (đồng hồ đơn điệu). Các dòng `TRANSLATION {…}` in bản dịch của 24 câu để chấm chất lượng.

### 2.2 Đã đo được (máy bàn, Dart JIT, **không phải thiết bị**)

| Phép đo | Kết quả | Ghi chú |
|---|---|---|
| Giải mã một ngăn nghĩa lần đầu (1.024 ngăn, ~4 KB/ngăn) | trung vị ~8,9 ms | Lý do đổi sang 4.096 ngăn |
| Như trên, 4.096 ngăn (~1 KB/ngăn) | trung vị ~3,3 ms, lớn nhất ~4,3 ms | Tệp 5,2 MB |
| Tra lại nghĩa đã giải mã | ~34 µs | |
| Tra từ khi đã có trong cache | ~0,09 ms | Từ đợt trước |

Đây chỉ là số đo để so sánh tương đối. Máy thật (AOT) có thể khác nhiều theo cả hai chiều. **SQLCipher và ML Kit chưa có số đo nào.**

### 2.3 Tối ưu đã làm, dựa trên số đo

- **Tệp nghĩa**: 1.024 ngăn → 4.096 ngăn, giải mã lần đầu nhanh khoảng 2,7 lần, tệp lớn hơn 0,9 MB.
- **Đã có từ đợt trước**:
  - mở DB một lần;
  - một truy vấn `word IN (…)` cho mọi dạng gốc;
  - cache LRU;
  - tra sẵn khi ngón tay chạm xuống.

Mã hóa (SQLCipher, AES-GCM cho tệp nghĩa) giữ nguyên.

## 3. Chọn nghĩa theo câu

### 3.1 Kiểm tra dữ liệu hiện có

- **Gói SQLCipher hiện tại**: 84.348 mục.
  - Dựng bởi `tools/vocab_pipeline/build_vocab.py` từ FVDP, Oxford 3000/5000 và Open English WordNet 2024.
  - **Mỗi từ một dòng, một từ loại, tối đa 3 nghĩa gộp bằng `;`**.
  - Ví dụ: `bank` chỉ còn "(Econ) Ngân hàng", `light` bị trộn "ánh sáng; đền // nhẹ…".
  - Không có ví dụ theo từng nghĩa.
- **Nguồn FVDP** (`anhviet109K.txt`, GPL; app đã ghi nguồn ở màn Giới thiệu): có đủ **từ loại → nghĩa → ví dụ Anh–Việt**, có nhãn lĩnh vực và mức dùng, có mục cụm động từ.

### 3.2 Chọn nguồn

| Nguồn | Nghĩa tiếng Việt theo từ loại | Ví dụ | Giấy phép | Kết luận |
|---|---|---|---|---|
| **FVDP** (đang dùng) | Có | Có, Anh–Việt | GPL: phải ghi nguồn và giữ quyền tự do của dữ liệu. **Cần luật sư xác nhận khi phát hành (P0-3, đã có từ trước)** | **Chọn.** Không thêm nguồn mới, không thêm nghĩa vụ mới |
| Open English WordNet (OEWN) | Không (định nghĩa tiếng Anh) | Có, tiếng Anh | CC BY 4.0 | Không thay được nghĩa tiếng Việt |
| Wiktionary (qua kaikki.org) | Có một phần (bảng dịch theo từng nghĩa) | Có | CC BY-SA 4.0 (chia sẻ tương tự) | Ứng viên nếu luật sư không chấp nhận GPL; cần một pipeline riêng |

### 3.3 Đã làm

- **`data/tool/build_senses.dart`**: Dart, chạy được không cần Python. Đọc FVDP và chỉ giữ từ có trong gói. Kết quả: **84.347 từ, 163.523 nghĩa**, tệp `assets/data/vocab_senses.bin` 5,2 MB.
- **`SenseCodec`**:
  - Chia 4.096 ngăn theo băm FNV-1a; mỗi ngăn JSON → gzip → AES-256-GCM, ngang mức SQLCipher.
  - Mỗi lần tra chỉ giải mã một ngăn; cache 64 ngăn; không quét cả từ điển.
- **`SenseRanker`** (thuần Dart, minh bạch):

  | Tín hiệu | Điểm |
  |---|---|
  | Từ loại đoán từ từ trước, từ sau và hậu tố | + trọng số đoán (0–3) |
  | Nghĩa phổ thông của gói hiện có | +1,5 |
  | Mỗi từ của câu có trong ví dụ của nghĩa (tối đa 2) | +1 |
  | Nhãn hiếm hoặc chuyên ngành | −1 |

  "Tự tin" chỉ khi có bằng chứng từ chính câu và nghĩa đầu cách biệt rõ.
- **Bảng tra**:
  - Nghĩa xếp theo câu; nghĩa đầu chọn sẵn khi Lưu.
  - Nghĩa khác từ loại ghi kèm từ loại.
  - 6 nghĩa đầu, kèm "Thêm N nghĩa khác".
  - Dòng gợi ý chỉ hiện khi tự tin, và luôn nói rõ người dùng có thể chạm nghĩa khác.
- **Ví dụ đã kiểm bằng test**:
  - "to **light** a fire" → *đốt, thắp*;
  - "the traffic **light**" → *đèn*;
  - "very **light**" → tính từ;
  - "can **book** a table" → *giữ chỗ trước*;
  - "The **bank** held rates" → *nhà ngân hàng*.
- **Giới hạn đã biết**: "The river **bank** collapsed" vẫn xếp *ngân hàng* lên đầu, vì không có cách hiểu "river" khi không có mô hình ngữ nghĩa. Trường hợp này app **không** hiện dòng gợi ý (không tự tin), và nghĩa *bờ sông* vẫn hiện để người dùng chọn.

## 4. Câu báo lỗi tra từ

Tra từ không dùng mạng, nên không có lỗi mạng.

| Trường hợp | Câu | Nút |
|---|---|---|
| Không có trong từ điển | "Chưa có trong từ điển." (đã có) | Dịch câu |
| Gói từ điển không mở được, lần đầu | "Không mở được từ điển trên máy. Bấm Thử lại." | Thử lại (mở lại DB) |
| Vẫn lỗi sau khi Thử lại | "Vẫn chưa mở được từ điển. Hãy đóng hẳn ứng dụng rồi mở lại." | Thử lại |
| Lỗi bất ngờ khác | "Chưa tra được từ này. Bấm Thử lại." | Thử lại |

Câu cũ ("…nếu vẫn lỗi, mở lại bài") đã bỏ, vì mở lại bài không mở lại từ điển. Ba câu này cùng hai câu xếp nghĩa (`lookupSenseRanked`, `lookupMoreSenses`) đang **chờ Bảng chữ duyệt**.

## 5. Còn lại

1. **Chạy trên thiết bị**:
   - build Android/iOS với plugin mới (chưa build được vì không có SDK);
   - chạy bộ đo ở mục 2.1;
   - kiểm tra dịch ngoại tuyến;
   - chấm chất lượng 24 câu.
2. **Pháp lý**: giấy phép GPL của FVDP (P0-3). Nếu không chấp nhận được, dựng lại tệp nghĩa từ Wiktionary (CC BY-SA).
3. **Cập nhật mô hình ML Kit**: ML Kit tự quản lý bản mô hình; app chưa có nút xóa hay tải lại mô hình trong Cài đặt.
