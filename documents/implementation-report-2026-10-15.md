# Báo cáo triển khai theo audit UI/UX — Gaplai Bản 0

| | |
|---|---|
| Ngày | 15/10/2026 |
| Căn cứ | [ui-ux-audit-2026-10-15.md](ui-ux-audit-2026-10-15.md) (giữ nguyên để so trước/sau), `gaplai-thiet-ke/requirements.md` 1.0, Gói bàn giao 1.0 |
| Công cụ kiểm | Flutter 3.27.4 (phiên bản dự án nhắm tới, theo `UPGRADE_PLAN.md`), `dart analyze`, `flutter test`, ảnh chụp màn hình dựng bằng `flutter test` với phông thật |

## A. Tóm tắt

Ứng dụng đã chuyển từ **bản demo hình ảnh dùng dữ liệu mẫu** sang **vòng lặp chạy được trên máy**:

- **Mở bài**: dán link hoặc bài mẫu.
- **Đọc**: tô từ đã lưu theo từ gốc và cụm, mở lại đúng vị trí đọc.
- **Tra từ**: dùng gói từ điển trên máy, có dạng từ, đủ các trạng thái "chưa có", "tên riêng", "cụm".
- **Lưu kèm câu gốc**.
- **Gặp lại** theo thang 1-3-7-14-30 ngày: Chưa nhớ thì thẻ quay lại trong lượt, Hoàn tác dùng được cả sau thẻ cuối, màn kết thúc dùng số liệu thật.
- **Quản lý**: Sổ từ (tìm, sắp xếp, nhóm), Lịch sử (lọc, tìm, xóa có Hoàn tác).
- **Cài đặt**: lưu đồng ý, xuất CSV, xóa toàn bộ dữ liệu.

Ba việc còn chặn để phát hành **không làm được trong phiên này**, vì cần thử nghiệm kỹ thuật, mã native hoặc quyết định sản phẩm (mục E):
- Chế độ đọc (tách nội dung chính) và dịch câu bằng ML Kit.
- Điểm vào Chia sẻ, menu chọn chữ, tiện ích chia sẻ iOS.
- Lớp sự kiện PostHog/Sentry.

## B. Thay đổi đã thực hiện

### B.1 Khôi phục (P0, UX-001, UX-002)
- 49 file mã nguồn bị xoá trắng thành byte NUL được khôi phục từ commit `30338ab` (bạn đồng ý). Bản hỏng được sao lưu ngoài repo.
- 12 file bị mất được thêm lại: phông Be Vietnam Pro, `android/build.gradle`, `android/app/build.gradle`, `assets/data/*`, `README.md`.
- Metadata git được sửa (bạn đồng ý): `HEAD` trỏ `projects/4English`, `config`, `refs/heads/main`, dựng lại index. Cây làm việc không bị đụng.
- **Không đụng**: `.kiro/specs/flutter-upgrade-migration/tasks.md` (có chỉnh sửa thật chưa commit của bạn) và 4 file dữ liệu trong `tools/vocab_pipeline/` (vẫn hỏng; bạn chọn không khôi phục).

### B.2 Domain (`domain/lib/src/gaplai/`)
- `entity/gaplai_entities.dart`: thực thể theo requirements §5.3. Gồm Article, SavedItem, SourceSentence, ReviewSchedule, ReviewLogEntry, ConsentRecord, AppSettings, DictionaryEntry, LookupResult.
- `service/review_scheduler.dart`: thang 1-3-7-14-30, sau 30 ngày nhân đôi (YC-5.7).
- `service/review_session.dart`: lượt Gặp lại. Tối đa 20 thẻ, 10 thẻ khi vắng từ 3 ngày; thẻ quá hạn lâu nhất trước, thẻ nhớ chắc nhất cuối; Chưa nhớ thì thẻ quay lại; có Hoàn tác.
- `service/home_summary.dart`: quy tắc màn Hôm nay và thẻ Đọc tiếp.
- `service/lemmatizer.dart`: chuẩn hóa từ (YC-2.13), tìm từ gốc kèm dạng từ (YC-2.2).
- `service/link_parser.dart`: YC-1.2, 1.3, 1.7, 10.4.
- `service/vocab_csv.dart`: YC-6.10.
- `sample_article.dart`.
- `repository/gaplai_repositories.dart`: interface Dictionary, Learning, Article, Settings, Connectivity, Translation, DataReset.
- `AppRouteInfo` có tham số: id bài, id mục, nơi bắt đầu lượt.

### B.3 Data (`data/lib/src/gaplai/`)
- `gaplai_local_store.dart`: kho JSON trong vùng riêng của app.
  - Ghi nguyên tử (ghi tệp tạm rồi đổi tên).
  - Tiến độ đọc ghi trễ 2 giây (YC-10.9).
  - Giới hạn 50 bài lưu tạm, 500 bài lịch sử.
  - Gặp tệp hỏng thì không sập app.
- `gaplai_repositories_impl.dart`: Lưu/bỏ lưu/chống trùng (YC-4.4–4.6), chấm và hoàn tác kèm lịch sử chấm thẻ, lịch sử tra (YC-2.12), lịch sử đọc với tiến độ xa nhất, Đã đọc xong ở 90%, cài đặt và đồng ý, xóa toàn bộ (giữ đồng ý, mã cài đặt mới).
- `dictionary_repository_impl.dart`: tra trên gói từ điển sẵn có, tra cụm khi từ đầu ở dạng chia. `VocabularyAssetDataSource` được sửa hai lỗi cũ: bản sao từ điển không bao giờ được làm mới, và câu truy vấn không dùng được chỉ mục.
- `device_services_impl.dart`: trạng thái mạng; dịch câu trả lỗi đúng trạng thái YC-3.5 trong lúc chờ ML Kit.

### B.4 App: dịch vụ dùng chung (`app/lib/gaplai/`)
- `app_feedback.dart`: thanh Hoàn tác (5 giây, 8 giây khi bật trình đọc màn hình; vào 180 ms, ra 120 ms; thanh mới xác nhận thao tác cũ) và thông báo nhanh 2,4 giây.
- `article_launcher.dart`: mở bài theo bảng chuyển màn.
- `review_flow.dart`: lượt Gặp lại sống ngoài vòng đời màn, nên Hoàn tác dùng được sau thẻ cuối.
- `listing.dart`, `article_text.dart`, `saved_word_matcher.dart`, `gaplai_format.dart`, `vocab_export.dart`, `original_page.dart` (WebView trang gốc, chọn chữ để tra).
- `PronunciationService`: một nguồn âm thanh mỗi lúc, dừng khi đổi từ, báo khi máy chưa có giọng đọc.

### B.5 App: màn hình
Tất cả 24 màn đã bỏ `PreviewData` (file `ui/preview_data.dart` đã xóa) và các handler rỗng `() {}`. Mọi chữ lấy từ Bảng chữ.

| Màn | Thay đổi chính |
|---|---|
| Gốc ứng dụng | Theme theo hệ thống; locale `vi`; route đầu là OB-01 với người mới, mở thẳng bài nếu quay lại trong 30 phút; ghi lần mở app |
| OB-01, OB-02 | Ghi bản đồng ý (lựa chọn, thời điểm, phiên bản); "Thử với bài mẫu" mở bài mẫu |
| MainPage | Mở bài nhanh theo Cài đặt; nhãn nút nổi theo lần tự mở bài đầu tiên; nút nổi dịch lên khi có thanh Hoàn tác; Back về Hôm nay |
| HM-01 | Trạng thái lấy từ dữ liệu: người mới, quay lại sau vắng, không có việc, ngoại tuyến, ô dán link; menu thẻ Đọc tiếp có Hoàn tác |
| LN-01 | Kiểm tra link, báo lỗi dưới ô (sai, chưa hỗ trợ, mất mạng), Dán, phím Đi, gợi ý link vừa sao chép (Android) |
| EN-01, RD-02 | WebView: khung xương, báo sau 8 giây, lỗi kèm Thử lại; trang gốc có nút "Tra từ" khi chọn chữ, tiến độ ước lượng, mở trình duyệt |
| RD-01 | Bài thật, mở lại đúng vị trí; tô từ đã lưu theo từ gốc và cụm; kéo chọn nhiều từ; tiến độ xa nhất, không dựng lại bài mỗi lần cuộn; gợi ý tại chỗ neo đúng từ, chỉ một lần; bảng tra vuốt để đóng; khối Xong bài đủ biến thể |
| LK-01 | Nghĩa thật, dạng từ, chưa có, tên riêng, cụm, đã lưu trước, câu khác, vừa lưu, dịch (đang dịch, lỗi), phát âm |
| RD-03 | Ghi vào Cài đặt; bài đổi ngay; nền sáng/kem/tối/theo máy |
| RV-01, RV-02 | Chấm Nhớ và Chưa nhớ khác nhau; Hoàn tác thật; lật thẻ hai nửa nối tiếp; thẻ mới trượt vào; dòng nguồn chạm được; số liệu và biến thể kết thúc thật |
| VB-01, VB-02, VB-03 | Tìm, sắp xếp (hai viên lọc như prototype), nhóm thời gian; lịch gặp lại nói bằng lời; xóa có Hoàn tác; sửa câu bằng tay nắm kéo |
| HS-01, HS-02 | Lọc, tìm, trống theo bộ lọc, xóa toàn bộ có Hoàn tác (lịch sử tra chỉ xóa khi hết giờ), đánh dấu xong hoặc đang đọc |
| ST-01, ST-02, ST-03, ST-04, DL-01 | Giá trị thật, xuất CSV, xóa toàn bộ hai bước, phiên bản đọc từ app, phiên bản chính sách tập trung một chỗ |
| LK-02, SX-01 | Bỏ dữ liệu mẫu; LK-02 dùng bảng tra thật (chờ điểm vào native) |

### B.6 Thay đổi ngoài audit nhưng cần thiết
- `app/pubspec.yaml`:
  - Khai báo trực tiếp `intl`, `url_launcher`. Cả hai đã có trong cây phụ thuộc nên không tải gói mới.
  - Chuyển `freezed_annotation` từ `dev_dependencies` sang `dependencies`, vì mã trong `lib/` dùng nó. Việc này xóa khoảng 40 cảnh báo có sẵn.
- Phát hiện `LocaleConstants.vi = 'vn'` (sai mã ISO). App dùng `'vi'` trực tiếp; hằng cũ chưa sửa vì ngoài phạm vi.

## C. Trạng thái từng phát hiện của audit

| Mã | Trạng thái | Ghi chú |
|---|---|---|
| UX-001 | FIXED AND VERIFIED | Build, analyze, test chạy được |
| UX-002 | FIXED AND VERIFIED | Phông khôi phục; ảnh chụp dùng phông thật |
| UX-003 | IMPLEMENTED, VERIFICATION INCOMPLETE | Vòng lặp chạy trên máy với dữ liệu thật; chưa chạy trên thiết bị thật |
| UX-004 | FIXED AND VERIFIED | Widget test OB-01 |
| UX-005 | BLOCKED — cần mã native và thiết bị | Chia sẻ Android, PROCESS_TEXT, Share Extension iOS |
| UX-006 | IMPLEMENTED, VERIFICATION INCOMPLETE | Dữ liệu thật; "nhiều từ gốc" (YC-2.3) chưa có vì gói từ điển hiện tại mỗi từ một dòng (P0-3) |
| UX-007 | FIXED AND VERIFIED | Test và ảnh chụp |
| UX-008 | IMPLEMENTED, VERIFICATION INCOMPLETE | Kéo chọn có trong mã; chưa thử cử chỉ trên máy thật |
| UX-009 | FIXED AND VERIFIED | Widget test RV-01 |
| UX-010 | FIXED AND VERIFIED | Test hẹn giờ 5 và 8 giây, thay thế thanh |
| UX-011 | FIXED AND VERIFIED | Test cỡ chữ đổi ngay; ảnh nền tối |
| UX-012 | IMPLEMENTED, VERIFICATION INCOMPLETE | `ThemeMode.system`; ảnh nền tối đã xem; chưa thử trên máy |
| UX-013 | FIXED AND VERIFIED | Test người mới, quay lại sau vắng |
| UX-014 | FIXED AND VERIFIED | Test ô dán link và cờ mở bài đầu tiên |
| UX-015 | FIXED AND VERIFIED | Widget test VB-01 |
| UX-016 | FIXED AND VERIFIED | Widget test HS-01 |
| UX-017 | BLOCKED — thử nghiệm kỹ thuật D2 | Chế độ đọc cho link mới chưa có; link mới mở ở trang gốc (như prototype). Khối ảnh, mã, bảng chưa có vì chưa có trình tách nội dung |
| UX-018 | FIXED AND VERIFIED | Test gợi ý một lần |
| UX-019 | IMPLEMENTED, VERIFICATION INCOMPLETE | Đồng ý, xuất, xóa chạy; bảng chia sẻ CSV chưa thử trên máy |
| UX-020 | IMPLEMENTED, VERIFICATION INCOMPLETE | EN-01/RD-02 dùng WebView; không chạy được WebView trong test |
| UX-021 | BLOCKED — cần khóa PostHog/Sentry, luật sư | Đồng ý đã được lưu sẵn cho lớp sự kiện |
| UX-022 | FIXED AND VERIFIED | Ảnh chụp mặt sau |
| UX-023 | IMPLEMENTED, VERIFICATION INCOMPLETE | `PopScope` ở MainPage |
| UX-024 | IMPLEMENTED, VERIFICATION INCOMPLETE | Kéo theo ngón, thả quá 30% hoặc vuốt nhanh thì đóng |
| UX-025 | IMPLEMENTED, VERIFICATION INCOMPLETE | Hai nửa nối tiếp; cần nhìn trên máy |
| UX-026 | IMPLEMENTED, VERIFICATION INCOMPLETE | Trượt 16 px trong 200 ms |
| UX-027 | FIXED AND VERIFIED | Biến thể có hoặc không có từ đến lượt |
| UX-028, UX-029 | FIXED AND VERIFIED | Test menu Đọc tiếp; HS-02 mở VB-02 và RD-01 |
| UX-030 | IMPLEMENTED, VERIFICATION INCOMPLETE | `ValueNotifier` cho thanh trên và vạch tiến độ; chưa đo NFR-13 trên máy 3 GB |
| UX-031 | IMPLEMENTED, VERIFICATION INCOMPLETE | Neo bong bóng gợi ý vào đúng từ; test xác nhận hiện và tắt |
| UX-032 | IMPLEMENTED — cần bạn xác nhận (C-3) | Theo hifi: Hủy trái, Xóa phải |
| UX-033 | FIXED AND VERIFIED | Ảnh ST-01; hàng Bộ dịch chỉ để biết |
| UX-034 | IMPLEMENTED, VERIFICATION INCOMPLETE | "Chọn từ khác", nút ✕ cho trình đọc màn hình; chưa thử TalkBack/VoiceOver |
| UX-035 | IMPLEMENTED, VERIFICATION INCOMPLETE | Giọng của máy (flutter_tts); gói âm thanh chờ D4 |
| UX-036 | FIXED AND VERIFIED | Phiên bản từ `package_info_plus` |
| UX-037 | FIXED AND VERIFIED | Đã xóa `debugPrint` |
| UX-038 | DEFERRED | Bảng chữ không có mã gợi ý riêng cho ô tìm Lịch sử |
| UX-039, UX-040 | DEFERRED | Dọn mã template ngoài phạm vi Gaplai |
| UX-041 | FIXED AND VERIFIED | Ngày và thời gian tương đối dùng mẫu `fmt*`, `rel*` |

## D. Kết quả kiểm chứng

| Kiểm | Kết quả |
|---|---|
| `dart analyze` domain, data, app | 0 lỗi. Các warning còn lại đều có từ trước: use case stub trong domain, `smooth_border` trong app |
| `flutter test` domain | 22/22 pass |
| `flutter test` data | 18/18 pass |
| `flutter test` app | 28/28 pass (27 test mới, 1 test có sẵn) |
| Ảnh chụp màn hình | 24 ảnh: HM-01, RD-01, LK-01, RV-01, VB-01, VB-02, HS-01, OB-01, ST-01, ở nền sáng và tối, và cỡ chữ 200%. Phát hiện và sửa 2 lỗi bảng tra (không chạm đáy màn; hàng ✕ trống) |
| Build APK/IPA | **Chưa chạy được**: máy không có Android SDK và Xcode |
| Chạy trên máy thật | **Chưa**: không có thiết bị hay giả lập |

## E. Rủi ro và việc còn lại

1. **Bắt buộc trước khi phát hành**:
   - Chế độ đọc (D2).
   - Dịch câu bằng ML Kit (D2).
   - Điểm vào Chia sẻ, PROCESS_TEXT, Share Extension.
   - Lớp sự kiện và báo lỗi có cổng đồng ý.
   - Nguồn từ điển có giấy phép rõ ràng (P0-3). Gói hiện tại dựng từ FVDP, chưa được luật sư xác nhận.
   - Đi hết 222 điểm nghiệm thu trên máy thật Android và iOS.
2. **Cần thử tay**: các mục I của báo cáo audit, đặc biệt là WebView ở EN-01/RD-02 (tái dùng một WebView giữa hai màn), kéo chọn nhiều từ, vuốt đóng bảng tra, lật thẻ, TalkBack/VoiceOver.
3. **Hạn chế đã biết**:
   - Tô cụm hiện là hai dấu tô rời, không phải một dấu liền phủ cả khoảng trắng.
   - Lưu từ LK-02 không tự đóng hộp.
   - 4 file dữ liệu trong `tools/vocab_pipeline/` vẫn hỏng.
4. **Quyết định cần bạn**: C-1 (VB-02 hay VB-03), C-2 (vuốt ở Lịch sử), C-3 (8 chi tiết hifi, gồm UX-032), C-4 (#77 Cổng 1), bài mẫu VOA thật (YC-1.13).
