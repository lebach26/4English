# Audit UI/UX Gaplai Bản 0 — đối chiếu tài liệu, độ phủ màn hình, khả dụng, tương tác

| | |
|---|---|
| Ngày | 15/10/2026 |
| Phạm vi | Toàn bộ `app/lib` (giao diện), điều hướng, thành phần dùng chung, token, câu chữ; đối chiếu với bộ tài liệu `documents/gaplai-thiet-ke/` |
| Phương pháp | Đọc tài liệu và mã nguồn; script chỉ đọc (so token, so mã chữ, quét file hỏng). **Không chạy được ứng dụng** (xem mục A.4) |
| Trạng thái | Chỉ là audit. Chưa sửa bất kỳ file nào ngoài việc tạo file báo cáo này |

Quy ước bằng chứng: **[Đã kiểm]** là sự thật đọc thấy hoặc đo được trong mã/tài liệu. **[Suy luận]** là suy ra từ mã, cần chạy thật để xác nhận. **[Chưa kiểm]** là không có cách xác nhận trong môi trường này.

---

## A. Tóm tắt điều hành

### A.1 Trả lời bảy câu hỏi

1. **Giao diện có trung thành với tài liệu và thiết kế đã duyệt không?**
   - **Về hình thức tĩnh: phần lớn có**, theo những gì kiểm được từ mã.
     - Token màu, chữ, khoảng cách, chuyển động khớp 100% với `tokens/app_tokens.dart`.
     - 394 mã chữ trong ARB khớp 100% với Bảng chữ đã duyệt (#81).
     - Thang cỡ chữ lớn, giảm chuyển động, vùng chạm 48 và kiểu tô "màu + gạch chân" đều được cài đúng đặc tả.
   - **Về hành vi: không.** Toàn bộ 24 màn là "vòng dựng giao diện" dùng dữ liệu tĩnh trong `PreviewData`, đúng như chính mã nguồn ghi ([preview_data.dart:1-8](../app/lib/ui/preview_data.dart)). Hầu hết nút hành động có handler rỗng `() {}`.
2. **Thiếu gì?**
   - Không thiếu mã màn nào: cả 24/24 màn và lớp phủ đều có file.
   - Thiếu gần như toàn bộ **luồng đầu-cuối**: mở bài, tra thật, lưu, ôn thật, xóa/hoàn tác, xuất, đồng ý.
   - Thiếu điểm vào gốc của hệ điều hành: Chia sẻ trên Android, menu chọn chữ, tiện ích chia sẻ iOS.
   - Thiếu nhiều **trạng thái**. 102/394 mã chữ đã duyệt không được dùng, mỗi mã ứng với một trạng thái chưa dựng.
3. **Có gì sai so với yêu cầu?** Một số hành vi đang **chạy sai** chứ không chỉ thiếu:
   - Hôm nay luôn chào "Chào bạn quay lại".
   - Bảng tra hiện "Đã lưu 6 ngày trước" ngay sau khi vừa lưu.
   - "Chưa nhớ" được xử lý y hệt "Nhớ".
   - Tìm trong Sổ từ luôn báo không có kết quả.
   - Gợi ý tại chỗ hiện ở mọi bài.
   - Nhãn nút nổi thu lại khi mở tấm trượt thay vì khi mở bài đầu tiên.
   - Màn đồng ý không bao giờ hiện.
4. **Có trực quan, tiện cho người dùng thật không?**
   - Kiến trúc thông tin và bố cục theo thiết kế rất kỹ, nên khung xương UX tốt.
   - Nhưng một người dùng thật **không hoàn thành được nhiệm vụ nào** trong 7 nhiệm vụ của kịch bản thử 5 người: ô dán link không mở được bài, Lưu không lưu, ôn không ghi nhận.
   - Ứng dụng hiện ở mức **bản demo hình ảnh có thể bấm qua lại**.
5. **Tương tác, chuyển động nào cần sửa?**
   - Bảng tra trong màn đọc không vuốt để đóng được.
   - Lật thẻ chạy hai nửa chồng lên nhau thay vì nối tiếp.
   - Sau khi chấm, thẻ lật ngược lại thay vì thẻ mới trượt vào.
   - Thanh Hoàn tác không tự ẩn và không có hiệu ứng vào/ra.
   - Nút nổi không né thanh Hoàn tác.
   - Màn đọc dựng lại toàn bộ bài ở mỗi khung cuộn (rủi ro giật).
6. **Điều gì ngăn đạt chất lượng sản phẩm?** Theo thứ tự:
   - (1) Mã nguồn **không biên dịch được**: 52 file bị xoá trắng thành byte NUL, thiếu phông Be Vietnam Pro, thiếu file Gradle.
   - (2) Chưa có tầng dữ liệu cho mô hình của requirements §5.3.
   - (3) Hành vi chưa được nối.
   - (4) Thiếu điểm vào gốc của hệ điều hành.
   - (5) Chưa qua Cổng 1 (#77).
7. **Sửa gì trước, cái gì chỉ là đánh bóng?**
   - Trước: khôi phục mã nguồn và build (P0), rồi nối vòng lặp lõi theo đúng thứ tự xây trong Gói bàn giao.
   - Các vấn đề hình ảnh thực sự hiếm. Phần lớn các mục P3 là đánh bóng.

### A.2 Kết luận ngắn

| Khía cạnh | Đánh giá | Căn cứ |
|---|---|---|
| Tuân thủ hệ thống thiết kế (tĩnh) | Cao | Token giống hệt từng byte; 0 mã màu rời trong màn Gaplai (ngoài 2 chỗ nhỏ); chữ lấy từ ARB |
| Độ phủ màn hình (mã màn) | 24/24 có file | Mục D |
| Độ phủ trạng thái | Thấp | 102 mã chữ trạng thái chưa dùng; nhiều trạng thái chỉ có cờ `final` cố định |
| Hành vi theo requirements | Rất thấp | Mục C: phần lớn tiêu chí PHẢI ở trạng thái FAIL hoặc PARTIAL |
| Chuyển động | Đúng token, vài lỗi cách cài | Mục G |
| Khả năng chạy | Không chạy được | Mục A.4 |

Tôi **không chấm điểm số**, vì không có thang đánh giá đã thống nhất. Bảng trên là đánh giá định tính kèm căn cứ.

### A.3 Điểm làm tốt (nên giữ)

- `app_tokens.dart` trong app **giống hệt từng byte** bản sinh từ `tokens/build_tokens.py` [Đã kiểm: `diff` rỗng].
- `intl_vi.arb` chứa đủ 394 mã của `copy/app_vi.arb` với **giá trị giống hệt** [Đã kiểm bằng script].
- `AppTextScaler` cài đúng công thức `min(cỡ×hệ số, max(cỡ×1,5; 32))`, có trần 1,3 cho nhãn thanh dưới, ngưỡng 1,5 cho xếp dọc và tấm 90% ([app_theme_x.dart](../app/lib/resource/styles/app_theme_x.dart)).
- Giảm chuyển động được tôn trọng ở chuyển màn, tấm, lật thẻ, nút và vạch tải (`context.motion`, `reduceMotion`).
- Vùng chạm 48 được bảo đảm tập trung qua `AppTapTarget`. Nhấn nút thu về 0,97 trong 100 ms theo đúng đặc tả. Hàng danh sách đổi nền, không thu tỷ lệ.
- Dấu tô dùng nền `hl` cộng gạch chân `hlLine` 2 px, không chỉ dựa vào màu (YC-2.10, NFR-15).
- Trình đọc màn hình: mỗi đoạn là một điểm dừng, có thao tác tùy chỉnh "Tra từ trong đoạn này" và danh sách viên chữ, đúng mục "Tra từ bằng trình đọc màn hình".
- Bảng chuyển màn khớp đặc tả: đẩy màn 24 px/280 ms, chế độ tập trung 16 px, RV-02 mờ dần. Back khi tấm tra đang mở chỉ đóng tấm.
- "Nhớ" và "Chưa nhớ" cùng cỡ, không dùng đỏ. Hai nút đồng ý/từ chối cùng kiểu trung tính.

### A.4 Giới hạn của audit — vì sao không kiểm được lúc chạy

| Rào cản | Bằng chứng |
|---|---|
| Máy không có Flutter, Dart, Python | `which flutter dart python3` không thấy [Đã kiểm] |
| **52 file nguồn bị xoá trắng thành byte NUL** | Ví dụ: `app_bottom_sheet.dart` dài 6.643 byte, toàn bộ là `\0`. Danh sách đủ ở UX-001 [Đã kiểm] |
| Thiếu phông Be Vietnam Pro mà pubspec khai báo | `app/assets/fonts/` chỉ có JetBrainsMono, Literata, NotoSans [Đã kiểm] |
| Thiếu `build.gradle` của Android | `app/android/` chỉ có `settings.gradle`, `gradle.properties`; `gradle-wrapper.properties` là NUL [Đã kiểm] |
| Kho git hỏng | `.git/HEAD`, `config`, `index`, `refs/heads/main` ở thư mục cha đều là NUL. Đối tượng (pack) còn nguyên; remote ở `FETCH_HEAD` còn đọc được [Đã kiểm] |

Vì vậy mọi nhận định về **độ mượt, độ lệch so với khung hifi khi hiển thị, hành vi trình đọc màn hình thật** đều ở mức [Suy luận] hoặc [Chưa kiểm]. Mục I liệt kê các bước phải thử tay.

---

## B. Danh mục tài liệu và nguồn chuẩn

### B.1 Thứ bậc thẩm quyền (theo chính tài liệu: #76, #81 và Gói bàn giao mục "Khi hai nơi khác nhau")

| Phần | Nguồn chuẩn | Phiên bản | Trạng thái |
|---|---|---|---|
| Chức năng, điều kiện KHI/THÌ | `requirements.md` | 1.0, 14/10/2026 | Đã duyệt (vòng 24, #44–#88) |
| Giá trị thiết kế (màu, chữ, khoảng, chuyển động) | `tokens/tokens.json`, `tokens/app_tokens.dart` | 0.2 (sinh tự động) | Chuẩn |
| Quy tắc thành phần, bố cục, tiếp cận, chuyển màn | `he-thong-thiet-ke.html` | 0.3.1 | Chuẩn |
| Câu chữ | `copy/app_vi.arb` (Bảng chữ `bang-chu.html`) | 0.2, 394 mã ARB + 9 mã hệ thống | Đã duyệt (#81) |
| Sự kiện | `events/events.json` (`bang-su-kien.html`) | 0.2, 14 sự kiện | Đã duyệt (#81) |
| Hình dáng màn, trạng thái | `hifi.html` | 0.8, 58 khung | "Đã duyệt hướng; chờ thử với người dùng" |
| Hành vi, thứ tự thao tác | `prototype.html` | 0.6 | Chuẩn hành vi |
| Danh sách nghiệm thu | `ban-giao.html` | 1.0, 222 điểm/24 màn | Chuẩn bàn giao |
| Đánh giá độ hoàn thiện | `danh-gia-lan-3.html` | Lần 3, kết luận C | Tham khảo (nêu 8 chi tiết **chưa duyệt**) |
| Kịch bản thử 5 người | `handoff/kich-ban-thu-5-nguoi.md` | — | Tham khảo cho mục I |

### B.2 Tài liệu không có thẩm quyền hoặc đã lỗi thời

| Tài liệu | Lý do |
|---|---|
| `.kiro/steering/product.md`, `tech.md`, `structure.md` | Mô tả base template có đăng nhập, Dart 2.18, Melos 2.8. Không còn đúng |
| `CODEBASE_IMPROVEMENTS.md`, `UPGRADE_PLAN.md`, `DEPENDENCIES.md` | Viết cho dự án "aiWallet" |
| `document/architecture.jpg` | Sơ đồ của template |
| "Phase 3 bản 0.1" | Đã hết hiệu lực theo #76 |
| `documents/design/mobile/` | Thư mục rỗng |

### B.3 Mâu thuẫn trong tài liệu (chưa tự chọn cách hiểu)

| # | Mâu thuẫn | Nguồn | Ảnh hưởng |
|---|---|---|---|
| C-1 | Mã màn của Chi tiết mục từ | requirements YC-4.3 gọi là **VB-03**; Gói bàn giao và hifi gọi là **VB-02** (VB-03 là Sửa câu gốc) | Truy vết test theo mã màn có thể sai chỗ. Code đi theo Gói bàn giao |
| C-2 | Vuốt ngang ở hàng Lịch sử | hifi HS-01: "vuốt ngang để đánh dấu xong hoặc xóa"; Hệ thống thiết kế, ArticleRow: "**Bản 0 không có vuốt để xóa**"; prototype: "nút ⋯ thay cho vuốt" | Code không có vuốt, nên khớp Hệ thống thiết kế. Cần chốt |
| C-3 | 8 chi tiết thiết kế đã áp dụng trong hifi nhưng **chưa ghi thành quyết định** (danh-gia-lan-3, mục "Chi tiết thiết kế cần bạn xác nhận") | Ví dụ: bước 2 xóa dữ liệu "Hủy bên trái, Xóa toàn bộ bên phải" | Code xếp dọc, Xóa ở trên ([wipe_data_dialog.dart:104-115](../app/lib/ui/popups/wipe_data_dialog.dart#L104-L115)). Không biết nên theo hifi hay chờ duyệt |
| C-4 | Code sản phẩm có trước Cổng 1 | requirements §7.5, #77: "chỉ viết code sản phẩm sau Cổng 1" | Cần xác định code này là sản phẩm hay "bản thử bỏ đi" |

### B.4 Thông tin còn thiếu trong tài liệu

- Danh sách khung trong `hifi.html` sinh bằng JavaScript, nên bản trích văn bản không có. Tôi không so được từng điểm ảnh với 58 khung khi không render.
- Câu chữ pháp lý (ST-04) còn là bản nháp, chờ luật sư (#56).
- Nguồn từ điển chưa chốt (P0-3). Cấu trúc bảng tra còn phụ thuộc vào đó.

---

## C. Ma trận truy vết yêu cầu → giao diện

Trạng thái theo đúng định nghĩa của đề bài. "Có hình" nghĩa là có widget trông đúng nhưng không có hành vi.

### YC-1 Mở bài và đọc

| Mã | Mong đợi (tóm tắt) | Vị trí trong code | Trạng thái | Bằng chứng / khoảng trống |
|---|---|---|---|---|
| 1.1 | Chia sẻ mở bài (Android); iOS thêm vào Đọc tiếp | Không có | **FAIL** | Manifest chỉ có MAIN và deep link `/web/reset-password`; không có `ACTION_SEND`; không có target Share Extension iOS. `share_extension_page.dart` chỉ là màn Flutter mô phỏng, không route nào trỏ tới [Đã kiểm] |
| 1.2 | Lấy link đầu tiên trong đoạn chữ | — | FAIL | Không có xử lý |
| 1.3 | Dán link mở bài; link sai báo dưới ô | [open_link_sheet.dart:106-111](../app/lib/ui/popups/open_link_sheet.dart#L106-L111) | **FAIL** | Nút Mở/Dán không làm gì; không kiểm hợp lệ; trạng thái lỗi không bao giờ đạt được |
| 1.4 | Gợi ý link trong bộ nhớ tạm | [open_link_sheet.dart:73-78](../app/lib/ui/popups/open_link_sheet.dart#L73-L78) | FAIL | Gợi ý luôn hiện với tên miền giả; `onOpen: () {}` |
| 1.5 / 1.5a | Chế độ đọc; liên kết, mã, bảng, ảnh, nhúng | [reader_page.dart](../app/lib/ui/reader/reader_page.dart) | **PARTIAL** | Chỉ có đoạn văn. Mã `imageOffline`, `embedHidden`, `embedOpenOriginal`, `codeBlockA11y`, `lookupOpenLink` chưa dùng |
| 1.6 | Trang gốc, tra bằng chọn chữ | [reader_original_page.dart](../app/lib/ui/reader_original/reader_original_page.dart) | FAIL | Khung giữ chỗ, chưa có WebView; nút mở ngoài rỗng; không route nào tới màn này |
| 1.7 | Báo chưa hỗ trợ PDF/video | — | FAIL | `linkErrorUnsupported` chưa dùng |
| 1.8 / 8.2 | Mở lại đúng vị trí | — | FAIL | Không lưu vị trí |
| 1.9 / 1.10 | Đọc offline từ bản lưu tạm; giới hạn 50 bài | — | FAIL | Không có kho bài |
| 1.11 | Chỉnh cỡ chữ (PHẢI); nền trắng/kem/tối | [display_settings_sheet.dart](../app/lib/ui/popups/display_settings_sheet.dart), [reader_page.dart:72](../app/lib/ui/reader/reader_page.dart#L72) | **FAIL** | Tấm Hiển thị đổi state cục bộ; `_fontSize` trong màn đọc là `final`; `AppThemes.readerTheme` không được dùng ở đâu |
| 1.12 | Tra từ menu chọn chữ Android | [quick_lookup_page.dart](../app/lib/ui/quick_lookup/quick_lookup_page.dart) | FAIL | Có hình LK-02; không có `PROCESS_TEXT` trong manifest |
| 1.13 | Bài mẫu VOA có ghi nguồn | `PreviewData` | PARTIAL | Bài mẫu là chữ giả `worknotes.example`; `sampleSourceName` chưa dùng |

### YC-2 Tra từ, YC-3 Dịch câu, YC-4 Lưu

| Mã | Mong đợi | Vị trí | Trạng thái | Bằng chứng / khoảng trống |
|---|---|---|---|---|
| 2.1 | Bảng tra: từ, IPA, phát âm, nghĩa theo từ loại, nghĩa chọn sẵn, đổi được | [lookup_sheet_view.dart](../app/lib/ui/popups/lookup_sheet_view.dart) | **PARTIAL** | Hình đúng; chọn nghĩa hoạt động. Nhưng **mọi từ đều hiện cùng một bộ nghĩa** của "negotiate" và nhãn từ loại cố định "động từ" (dòng 123) |
| 2.1a | Chạm giữ rồi kéo để chọn nhiều từ | — | **FAIL** | Chỉ có `TapGestureRecognizer` |
| 2.2 | Ghi dạng từ ("ran: quá khứ của run") | — | FAIL | Mã `form*` chưa dùng |
| 2.3 | Nhiều từ gốc, mỗi khối một nút Lưu | — | FAIL | `lookupMultiRoot` chưa dùng |
| 2.4 | Tra cụm; cụm chưa có thì gợi ý dịch đoạn | — | FAIL | `lookupPhrase`, `lookupPhraseMissing`, `lookupTranslateSelection` chưa dùng |
| 2.5 | "Chưa có trong từ điển" | `LookupSheetNotFound` | PARTIAL | Widget có nhưng **không được dùng ở đâu**; nút Dịch rỗng |
| 2.7 / 2.8 | Phát âm; dừng khi đổi từ | `onPlay: () {}` (dòng 108) | FAIL | `PronunciationService` có nhưng không nối |
| 2.9 | Câu đang tra nằm trên mép bảng; đóng bằng chạm ngoài **hoặc vuốt** | [reader_page.dart:366-415](../app/lib/ui/reader/reader_page.dart) | **PARTIAL** | Cuộn câu và trả vị trí đúng công thức prototype; chạm ngoài để đóng có. **Vuốt để đóng không có**: tấm là `AnimatedSlide` tự viết, không phải `DraggableScrollableSheet` như đặc tả |
| 2.10 | Tô từ đã lưu (kể cả dạng chia, cụm) | `ReaderText.buildBlock` | PARTIAL | Tô theo tập từ cố định `savedWordsInArticle` |
| 2.11 | Nguồn và giấy phép từ điển | [about_page.dart](../app/lib/ui/about/about_page.dart) | PARTIAL | Có hình; nguồn chờ D1 |
| 2.12 | Ghi lịch sử tra | — | FAIL | Không có kho |
| 2.13 | Chuẩn hóa, "có thể là tên riêng" | — | FAIL | `lookupProperNoun` chưa dùng |
| 3.1 | Dịch câu trong bảng tra, ghi nguồn ML Kit | dòng 76-82, 139-145 | PARTIAL | Bật/tắt hiện bản dịch viết sẵn ngay lập tức |
| 3.3 / 3.4 / 3.5 | Tải bộ dịch, tiến trình, offline, lỗi | [download_model_dialog.dart](../app/lib/ui/popups/download_model_dialog.dart) | FAIL | Hộp thoại LK-03 không được mở từ đâu; `lookupTranslating`, `lookupModelLoading`, `lookupTranslateError`, `lookupTranslateOffline` chưa dùng |
| 4.1 / 4.6 | Lưu một chạm; chạm lại để bỏ lưu | dòng 92 | PARTIAL | Đổi trạng thái nút. Không lưu gì |
| 4.11 | Sau khi lưu: "Sẽ gặp lại từ ngày mai" **và tô ngay trong bài** | dòng 71-74, 146-151 | **FAIL (sai hành vi)** | Có `lookupJustSaved`, nhưng **cùng lúc hiện "Đã lưu 6 ngày trước · 2 câu gốc"** (dòng 149), mâu thuẫn với chính câu trên. Từ không được tô trong bài |
| 4.3 | Sửa phạm vi câu ở Chi tiết mục từ | [edit_sentence_sheet.dart](../app/lib/ui/popups/edit_sentence_sheet.dart) | PARTIAL | Có hình VB-03, tay nắm không kéo được; Lưu chỉ đóng tấm |

### YC-5 Gặp lại

| Mã | Mong đợi | Vị trí | Trạng thái | Bằng chứng |
|---|---|---|---|---|
| 5.2 | Ưu tiên quá hạn; thẻ cuối là thẻ nhớ chắc nhất | — | FAIL | Không có dữ liệu thật |
| 5.3 | Mặt trước: nguồn, lúc lưu, lời nhắc. Mặt sau: nghĩa, IPA, phát âm, **dạng từ**, Dịch câu, **link về bài** | [review_page.dart](../app/lib/ui/review/review_page.dart) | **PARTIAL** | Bố cục đúng. Thiếu dòng dạng từ. Dòng nguồn được tô như link (màu nhấn, gạch chân) nhưng **không chạm được** (dòng 282-294). Đây là một điều khiển gây hiểu lầm |
| 5.5 | Đổi kiểu thẻ qua menu ⋯ | `CardTypeMenuSheet` | PASS (hình và trạng thái cục bộ) | Chưa nhớ cho lượt sau |
| 5.7 | Nhớ / Chưa nhớ ngang nhau; Chưa nhớ cho thẻ quay lại trong phiên | dòng 90-91 | **FAIL (sai hành vi)** | `onForgot: _grade, onRemembered: _grade`: hai nút làm **cùng một việc**; Chưa nhớ vẫn trừ bộ đếm, không xếp lại thẻ. Phần hình (cùng độ nặng, không đỏ) PASS |
| 5.12 | Màn kết thúc: "Bạn nhớ X trên Y từ"; nút phụ chỉ khi còn thẻ | [review_done_page.dart](../app/lib/ui/review_done/review_done_page.dart) | PARTIAL | Một biến thể; nút "Gặp lại thêm" luôn hiện; `rvDoneAllRemembered`, `rvDoneNoneRemembered` chưa dùng |
| 5.13 | Hoàn tác vài giây; hủy hẳn lần chấm, thẻ hiện lại | dòng 77-83 | **FAIL** | Hoàn tác chỉ ẩn thanh; không khôi phục thẻ hay bộ đếm; thanh không tự ẩn (không có `Timer` nào trong toàn app); câu luôn là `rvSnackRemembered(3)` kể cả khi chọn Chưa nhớ |
| 5.14 | Bộ đếm "Còn N từ", tính cả thẻ quay lại | dòng 54-62 | PARTIAL | Đếm lùi đơn giản; có live region (đúng đặc tả) |
| 5.15 | Thoát ngay, không hỏi | dòng 48-51 | PASS (hành vi) | `rvExitToast` chưa dùng |
| 5.10 | Không có thẻ: báo và gợi ý mở bài | `ReviewBlockDone` | PARTIAL | Có trên Hôm nay ở trạng thái `nothingToDo`, nhưng trạng thái đó không bao giờ được chọn |

### YC-6 Quyền riêng tư, YC-7 Bắt đầu sử dụng

| Mã | Mong đợi | Vị trí | Trạng thái | Bằng chứng |
|---|---|---|---|---|
| 6.1 / 7.1 | Lần mở đầu tiên: OB-01 rồi OB-02 rồi bài mẫu | [my_app.dart:98-110](../app/lib/app/my_app.dart#L98-L110) | **FAIL** | Route khởi đầu **luôn là `MainRoute`**. Không có chỗ nào đẩy tới `onboardingConsent` [Đã kiểm bằng grep], nên OB-01 không bao giờ hiện |
| 6.1 | Hai nút cùng kiểu, cùng cỡ | [onboarding_consent_page.dart:49-59](../app/lib/ui/onboarding_consent/onboarding_consent_page.dart#L49-L59) | PASS (hình) | Cả hai đều `AppButton.neutral` |
| 6.2 / 6.3 | Từ chối thì không gửi gì; lưu lựa chọn kèm thời điểm, phiên bản | dòng 51, 57 | FAIL | Đồng ý và Từ chối **cùng gọi `_goNext`**, không lưu gì |
| 6.4 | Rút đồng ý trong Cài đặt | [privacy_page.dart:26,56-59](../app/lib/ui/privacy/privacy_page.dart#L26) | PARTIAL | Công tắc đổi state cục bộ; dòng xác nhận có ngày cố định '14/10/2026'; Cài đặt luôn ghi "Tắt" |
| 6.5 | Xóa toàn bộ, hai bước | [settings_page.dart:163-176](../app/lib/ui/settings/settings_page.dart) | PARTIAL | Hai hộp thoại có; nút xóa chỉ đóng; `wipeDoneToast` chưa dùng; "Xuất trước" rỗng |
| 6.6 | Mở chính sách trong app | Cài đặt và OB-01 | PASS | Điều hướng tới ST-04 có |
| 6.9 | Báo dữ liệu có thể mất kèm cách xuất | ST-02 | PASS (hình) | Nút Xuất rỗng |
| 6.10 | Xuất CSV qua bảng chia sẻ | dòng 107 | FAIL | `onTap: () {}`; mã `csv*` chưa dùng |
| 6.11 | Xin đồng ý lại | — | FAIL | `reconsent*` chưa dùng |
| 7.3 | Hướng dẫn theo Android/iOS, lối "Không thấy ứng dụng" | [onboarding_share_page.dart](../app/lib/ui/onboarding_share/onboarding_share_page.dart) | PASS (hình và chuyển nền tảng) | — |
| 7.4 | Mở bài mẫu kèm gợi ý một lần | [onboarding_share_page.dart:137](../app/lib/ui/onboarding_share/onboarding_share_page.dart#L137); [reader_page.dart:75](../app/lib/ui/reader/reader_page.dart#L75) | **FAIL** | "Thử với bài mẫu" **về Hôm nay** thay vì mở bài. Gợi ý `_showCoachMark = true` hiện **ở mọi lần mở bất kỳ bài nào**, không lưu "đã xem" |
| 7.6 / 7.7 | Mở lần đầu qua Chia sẻ; không hỏi lại | — | FAIL | Phụ thuộc 1.1 và 6.3 |

### YC-8 Điều hướng, Hôm nay, Sổ từ

| Mã | Mong đợi | Vị trí | Trạng thái | Bằng chứng |
|---|---|---|---|---|
| 8.0 | Thanh dưới 3 mục; Cài đặt từ Hôm nay; đọc/ôn toàn màn | [main_page.dart](../app/lib/ui/main/main_page.dart) | PASS | — |
| 8.1 | Thứ tự Hôm nay; Đọc tiếp là nút chính duy nhất; khối Gặp lại khung viền | [today_tab.dart](../app/lib/ui/today/today_tab.dart) | PARTIAL | Bố cục đúng. Trạng thái **cố định** `returning` (dòng 32); các trạng thái người mới, không việc, ngoại tuyến không bao giờ hiện lúc chạy |
| 8.1 (nút nổi có chữ) | Thu về "+" **sau lần mở bài đầu tiên** | [main_page.dart:111-118](../app/lib/ui/main/main_page.dart#L111-L118) | **FAIL (sai hành vi)** | Thu lại ngay khi **mở tấm trượt**, kể cả khi đóng tấm mà không mở bài; không lưu qua lần mở app |
| 8.6 | Mở bài nhanh: nút nổi hoặc ô dán link, hiệu lực ngay | [main_page.dart:51](../app/lib/ui/main/main_page.dart#L51); [settings_page.dart:31](../app/lib/ui/settings/settings_page.dart#L31) | **FAIL** | `_quickOpenIsField` là hằng `false`; lựa chọn ở Cài đặt chỉ đổi state cục bộ của Cài đặt. `homeInviteBodyField`, `homeNewUserHintField` chưa dùng |
| 8.3 | Sổ từ: tổng số, tìm theo từ, sắp xếp Mới nhất/A–Z, nhóm Hôm nay/Tuần này/Trước đó | [vocab_book_tab.dart](../app/lib/ui/vocab_book/vocab_book_tab.dart) | **FAIL (sai hành vi)** | `_hasNoResult => _query.isNotEmpty` (dòng 40): **gõ bất kỳ chữ nào cũng ra "không tìm thấy"**. A–Z không sắp lại danh sách. Chỉ có một nhóm "Hôm nay" |
| 8.4 | Chi tiết mục từ: lịch gặp lại trung tính, câu gốc, sửa/xóa | [entry_detail_page.dart](../app/lib/ui/entry_detail/entry_detail_page.dart) | PARTIAL | Bố cục đúng, không đếm "Nhớ N lần" (#82 PASS). Viên lịch luôn "Có trong lượt Gặp lại hôm nay"; Xóa mục, Xóa câu, Mở bài đều rỗng |
| 8.5 | Xóa ngay, có Hoàn tác vài giây | Nhiều nơi | **FAIL** | Không thao tác xóa nào xóa thật hay hiện thanh Hoàn tác (ngoài RV-01). `TabScaffold.undoBar` không bao giờ được truyền; nút nổi không bao giờ dịch lên |
| 8.7 | Không cảm giác tồn đọng | Toàn app | PASS (câu chữ) | Không thấy "quá hạn", số ngày trễ hay nhãn đến hạn trong Sổ từ và Lịch sử |
| 8.8 | Mở thẳng bài nếu quay lại trong 30 phút | — | FAIL | Không có |
| 8.9 | Menu thẻ Đọc tiếp: "Không đọc tiếp bài này" kèm Hoàn tác; lối sang Lịch sử | [today_tab.dart:140-148](../app/lib/ui/today/today_tab.dart#L140-L148) | FAIL | Cả hai mục chỉ đóng tấm; `continueDismissedSnack` chưa dùng; "Xem Lịch sử" không đổi tab |
| 8.10 | "Chào bạn quay lại" **chỉ** khi vắng từ 3 ngày | [today_tab.dart:52](../app/lib/ui/today/today_tab.dart#L52) | **FAIL (sai hành vi)** | Dòng ngày **luôn** dùng `homeDateWelcomeBack` với ngày cố định "Thứ Ba, 14 tháng 10" |

### YC-9 Sự kiện; YC-10 Lịch sử

| Mã | Trạng thái | Bằng chứng |
|---|---|---|
| YC-9.1–9.5 | **FAIL** | Không có lớp sự kiện, PostHog hay Sentry trong code; không có cổng đồng ý |
| 10.1–10.4, 10.9–10.11 | FAIL | Không có kho lịch sử |
| 10.2 Tiến độ theo vị trí **xa nhất**; chỉ vạch, không số ở màn đọc | PARTIAL | Màn đọc chỉ có vạch, đúng. Nhưng giá trị là **vị trí cuộn hiện tại** ([reader_page.dart:113-127](../app/lib/ui/reader/reader_page.dart)), nên cuộn lên thì vạch lùi. Mẫu số còn gồm khối Xong bài và khoảng trống nửa màn, nên đọc hết chữ vẫn chưa đầy vạch [Suy luận] |
| 10.5 Lọc Tất cả/Đang đọc/Đã xong, tìm theo tiêu đề | **FAIL (sai hành vi)** | Bấm lọc chỉ đổi viên được chọn, danh sách không đổi; ô tìm không có `onChanged`; chỉ có nhóm "Tuần này" ([history_tab.dart](../app/lib/ui/history/history_tab.dart)) |
| 10.6 Chạm bài thì mở đúng vị trí; nội dung đã xóa thì tải lại | PARTIAL | Chạm mở RD-01 (bài mẫu); `articleReopenOffline` chưa dùng |
| 10.7 Xem các mục đã lưu từ bài | PARTIAL | HS-02 hiện viên chữ, nhưng chạm viên chỉ **đóng tấm** thay vì mở VB-02 |
| 10.8 Xóa bài, xóa toàn bộ (menu ⋯) kèm Hoàn tác | FAIL | Menu có hình; chạm chỉ đóng; `historyClearedSnack`, `historyRemovedSnack` chưa dùng |
| 10.12 Khối Xong bài | PARTIAL | Có hình. Thiếu biến thể không có thẻ đến hạn (`finHome`); thiếu "Đánh dấu đã đọc xong" cho bài ngắn (`finMarkDone`); "Mở bài mới" **quay lại màn trước** thay vì mở LN-01 |

### NFR liên quan đến UI

| Mã | Trạng thái | Bằng chứng |
|---|---|---|
| NFR-10 Cỡ chữ hệ thống | PASS (cài đặt) | `AppTextScaler` |
| NFR-10 Nền tối (PHẢI cho màn đọc) | **FAIL** | `themeMode` chỉ là `dark` khi prefs đã lưu `isDarkMode=true` (mặc định false); không có UI để bật; không theo hệ thống (`ThemeMode.system`); màn đọc không áp `readerTheme` ([my_app.dart:74](../app/lib/app/my_app.dart#L74)) |
| NFR-13 Tô từ không làm chậm quá 300 ms | Chưa kiểm | Rủi ro ở G.2 |
| NFR-15 Vùng chạm 48 | PASS (cơ chế) | `AppTapTarget`, `AppButton` có ràng buộc tối thiểu 48 |
| NFR-15 Tương phản | Chưa kiểm lúc chạy | Token đã đo 51/51 ô đạt ở phía thiết kế; code dùng đúng token |
| NFR-14 Mã định danh trung tính | FAIL | Package vẫn là `jp.flutter.app` (template) |

---

## D. Ma trận độ phủ màn hình (24 mã màn của Gói bàn giao)

Cột "Vào được?" cho biết có đường điều hướng thật tới màn hay không. Cột "Trạng thái thiếu" lấy từ mã chữ chưa dùng và cờ trạng thái cố định.

| Mã | Màn | File | Vào được? | Hình | Hành vi | Trạng thái thiếu |
|---|---|---|---|---|---|---|
| OB-01 | Giới thiệu, đồng ý | `onboarding_consent/` | **Không** (route đầu luôn là Main) | Có | Không lưu đồng ý | Đồng ý lại (`reconsent*`) |
| OB-02 | Hướng dẫn mở bài | `onboarding_share/` | Chỉ từ OB-01 | Có | "Thử bài mẫu" sai đích | — |
| HM-01 | Hôm nay | `today/today_tab.dart` | Có | Có | Trạng thái cố định | Người mới, không việc, ngoại tuyến (có code nhưng không bao giờ chọn); ô dán link; "Chào bạn quay lại" có điều kiện; tất cả đều xong (`reviewAllDone`) |
| LN-01 | Mở bài | `popups/open_link_sheet.dart` | Có (nút +) | Có | Không mở được bài | Lỗi link sai/không hỗ trợ/mất mạng; nội dung chia sẻ không có link |
| EN-01 | Đang mở bài | `article_opening/` | **Không** | Có | Cờ `_isSlow` là `final false` | Quá 8 giây; mở lại (`loadingReopen`) |
| SX-01 | Tiện ích chia sẻ iOS | `share_extension/` | **Không** (cần target gốc iOS) | Có | — | Đã có trong Lịch sử; không có link |
| RD-01 | Đọc | `reader/` | Có | Có | Tra được bằng dữ liệu giả | Khối ảnh/mã/bảng/nhúng/liên kết; bài ngắn; không có thẻ đến hạn ở Xong bài |
| RD-02 | Trang gốc | `reader_original/` | **Không** | Khung giữ chỗ | Không có WebView | Toàn bộ |
| RD-03 | Hiển thị | `popups/display_settings_sheet.dart` | Có (Aa) | Có | Không ảnh hưởng bài | Xem trước tức thì |
| LK-01 | Bảng tra | `popups/lookup_sheet_view.dart` | Có | Có | Nội dung cố định | Dạng từ, nhiều từ gốc, cụm, cụm chưa có, chưa có trong từ điển (widget có nhưng không dùng), tên riêng, đã lưu ở câu khác, đang dịch, đang tải bộ dịch, lỗi dịch, offline, mở liên kết, "Chọn từ khác" |
| LK-02 | Tra nhanh Android | `quick_lookup/` | **Không** (cần PROCESS_TEXT) | Có | — | — |
| LK-03 | Tải bộ dịch | `popups/download_model_dialog.dart` | **Không** | Có | — | — |
| RV-01 | Gặp lại | `review/` | Có | Có | Chấm sai; Hoàn tác giả | Thẻ quay lại (`rvAgainPrefix`); không có câu gốc (`rvDictExample`); câu Hoàn tác cho Chưa nhớ; thông báo khi thoát |
| RV-02 | Kết thúc lượt | `review_done/` | Có | Có | Điều hướng đúng | Nhớ hết; không nhớ từ nào |
| VB-01 | Sổ từ | `vocab_book/` | Có | Có | Tìm và sắp xếp sai | Nhóm Hôm qua/Trước đó; trống (có code nhưng không bao giờ chọn) |
| VB-02 | Chi tiết mục từ | `entry_detail/` | Có | Có | Xóa, mở bài rỗng | Ngày mai/sau N ngày; xóa kèm Hoàn tác |
| VB-03 | Sửa câu gốc | `popups/edit_sentence_sheet.dart` | Có | Có | Tay nắm tĩnh | — |
| HS-01 | Lịch sử | `history/` | Có | Có | Lọc, tìm, xóa rỗng | Trống theo bộ lọc (`historyEmptyDone*`, `historyEmptyReading*`); "khoảng N%" cho trang gốc |
| HS-02 | Chi tiết bài | `popups/article_detail_sheet.dart` | Có (⋯) | Có | Các nút chỉ đóng tấm | Mở lại khi mất mạng |
| ST-01 | Cài đặt | `settings/` | Có | Có | Hiển thị/Bộ dịch/Xuất rỗng | Giá trị thật; bộ dịch sẵn sàng/đang tải; xuất lỗi/trống |
| ST-02 | Quyền riêng tư | `privacy/` | Có | Có | Không lưu | Đã rút đồng ý; thông báo bật/tắt |
| ST-03 | Giới thiệu | `about/` | Có | Có | — | — |
| ST-04 | Chính sách | `policy/` | Có | Có | — | Lời văn chờ luật sư |
| DL-01 | Xóa toàn bộ | `popups/wipe_data_dialog.dart` | Có | Có | Không xóa | Thông báo đã xóa; về Hôm nay của người mới |

**Màn hoặc phần tử có trong code nhưng không có trong tài liệu:** `EmptyPage`, `UiConstants.materialAppTitle` và phần còn sót của template (mapper đăng nhập, `RouteGuard`, các khóa ARB như `login`, `email`, `invalidPhoneNumber`). Không có màn Gaplai nào thừa so với tài liệu.

---

## E. Sổ đăng ký phát hiện

Định dạng mỗi mục: **Mã · Mức · Nhóm**: mô tả. *Bằng chứng*. *Ảnh hưởng*. *Đề xuất*. *Phụ thuộc*. *Độ tin cậy*.

### P0 — Nghiêm trọng

**UX-001 · P0 · Toàn vẹn mã nguồn**: 52 file bị xoá trắng thành byte NUL. Gồm:
- `common_view/gaplai/app_bottom_sheet.dart`: chứa `AppBottomSheet`, dùng ở mọi tấm trượt, nên mọi tấm không biên dịch.
- 6 file `paged_view/*`, `shimmer/circle_shimmer.dart`.
- 39 file BLoC/event/state trong `ui/*/bloc/`, ví dụ `main_bloc.dart`, `today_bloc.dart`, `reader_event.dart`, `review_state.dart`.
- `data/.../none_auth_app_server_api_client.dart`.
- `app/android/gradle/wrapper/gradle-wrapper.properties`.
- `tools/vocab_pipeline/vocabularies_full.json` (35 MB) và `wiktionary_extract.json` (20 MB).
- Metadata git ở thư mục cha (`HEAD`, `config`, `index`, `refs/heads/main`) cũng là NUL. Mọi file hỏng có cùng mốc thời gian 15/10 13:29.

*Bằng chứng*: quét byte toàn repo [Đã kiểm]. *Ảnh hưởng*: ứng dụng không biên dịch; không audit runtime được. *Đề xuất*: khôi phục trước mọi việc khác, theo thứ tự:
- (a) Khôi phục metadata git từ pack và remote còn trong `FETCH_HEAD`, `packed-refs`.
- (b) Kiểm xem code Gaplai đã từng commit chưa (commit gần nhất có ghi nhận là 17/06).
- (c) Nếu chưa commit: lấy lại từ lịch sử cục bộ của editor (VS Code/Kiro Local History). Có thể sinh lại các file BLoC bằng `make create`. `AppBottomSheet` phải viết lại theo Hệ thống thiết kế 0.3.1.

*Phụ thuộc*: bạn quyết cách khôi phục. *Độ tin cậy*: cao.

**UX-002 · P0 · Build/Chữ**: `pubspec.yaml` khai báo 5 tệp Be Vietnam Pro, nhưng thư mục không tồn tại. *Bằng chứng*: [app/pubspec.yaml](../app/pubspec.yaml), `ls app/assets/fonts` [Đã kiểm]. *Ảnh hưởng*: `flutter build` báo lỗi thiếu tài nguyên. Nếu bỏ khai báo thì toàn bộ chữ giao diện rơi về phông hệ thống, trái #59 (Be Vietnam Pro là phông giao diện và nghĩa tiếng Việt). *Đề xuất*: thêm tệp phông (OFL) cùng `OFL.txt`. *Độ tin cậy*: cao.

**UX-003 · P0 · Luồng lõi**: Vòng lặp "đọc → tra → lưu → gặp lại hôm sau" (requirements §1.1) không chạy được ở bước nào.
- *Bằng chứng*: [preview_data.dart:1-8](../app/lib/ui/preview_data.dart). 17 BLoC màn hình không có logic. Các use case `LookupWordUseCase`, `FlashcardReviewUseCase`, `GetDueVocabulariesUseCase` không được app gọi. LN-01 không mở bài (C, YC-1.3).
- *Ảnh hưởng*: không đạt tiêu chí hoàn thành Bản 0 (§7.1); không thử được với người dùng trên bản thật.
- *Đề xuất*: theo "Thứ tự xây" của Gói bàn giao: kho dữ liệu §5.3, rồi vòng lặp lõi, rồi Gặp lại và Hôm nay.
- *Phụ thuộc*: P0-3 nguồn từ điển; quyết định Cổng 1 (C-4). *Độ tin cậy*: cao.

**UX-004 · P0 · Bắt đầu sử dụng/Đồng ý**: OB-01 không bao giờ hiện; đồng ý không được ghi.
- *Bằng chứng*: [my_app.dart:98-110](../app/lib/app/my_app.dart#L98-L110) luôn trả `MainRoute`; [onboarding_consent_page.dart:51,57](../app/lib/ui/onboarding_consent/onboarding_consent_page.dart#L51).
- *Ảnh hưởng*: vi phạm YC-6.1, 6.3, 7.1 (yêu cầu có ràng buộc pháp lý theo Luật BVDLCN 2025); khi lớp sự kiện được thêm sẽ không có cổng đồng ý.
- *Đề xuất*: định tuyến lần đầu theo cờ đã lưu; lưu bản ghi đồng ý (lựa chọn, thời điểm, phiên bản chính sách). *Độ tin cậy*: cao.

### P1 — Cao

| Mã | Nhóm | Mô tả | Bằng chứng | Đề xuất | Tin cậy |
|---|---|---|---|---|---|
| UX-005 | Điểm vào | Không có Chia sẻ Android (`ACTION_SEND`), menu chọn chữ (`PROCESS_TEXT`), tiện ích chia sẻ iOS. Đây là **điểm vào chính** theo nguyên tắc 1 | AndroidManifest; `ios/` chỉ có Runner | Thêm intent-filter, target Share Extension; SX-01/LK-02 làm bằng native hoặc Flutter tùy kỹ thuật | Cao |
| UX-006 | Bảng tra | Mọi từ hiện cùng IPA và nghĩa "negotiate"; nhãn từ loại cố định; thiếu 13 trạng thái của LookupSheet | [lookup_sheet_view.dart:104-145](../app/lib/ui/popups/lookup_sheet_view.dart#L104-L145) | Nối dữ liệu; dựng đủ trạng thái theo bảng "Trạng thái" của LookupSheet | Cao |
| UX-007 | Bảng tra | Ngay sau khi lưu hiện cả "Sẽ gặp lại từ ngày mai" lẫn "Đã lưu 6 ngày trước · 2 câu gốc" | dòng 71-74 và 146-151 | Dòng "Đã lưu … trước" chỉ dành cho trạng thái "đã lưu từ trước" | Cao |
| UX-008 | Tra từ | Không có chạm giữ rồi kéo để chọn cụm (YC-2.1a, 2.4) | `reader_page.dart` chỉ có tap | Thêm chọn vùng; kéo chọn mở bảng tra cụm | Cao |
| UX-009 | Gặp lại | "Chưa nhớ" và "Nhớ" gọi cùng hàm; Hoàn tác không khôi phục; câu Hoàn tác luôn là câu của "Nhớ"; thanh không tự ẩn | [review_page.dart:77-91](../app/lib/ui/review/review_page.dart#L77-L91) | Tách hai hành vi; xếp lại thẻ khi Chưa nhớ; lưu bản chụp trước khi chấm để hoàn tác; hẹn giờ 5/8 giây | Cao |
| UX-010 | Hoàn tác (toàn app) | Mẫu "xóa ngay kèm Hoàn tác" (YC-8.5) không chạy ở đâu; nút nổi không né thanh vì `TabScaffold.undoBar` không bao giờ được truyền; không có `Timer` nào | grep `Timer(`, `holdDuration` [Đã kiểm] | Một dịch vụ Hoàn tác dùng chung ở `MainPage`/scaffold, kèm hiệu ứng `snackIn`/`snackOut` | Cao |
| UX-011 | Hiển thị đọc | RD-03 không ảnh hưởng bài: cỡ chữ là `final`, phông và nền không áp dụng; `readerTheme` không dùng | [reader_page.dart:72](../app/lib/ui/reader/reader_page.dart#L72) | Đưa cài đặt hiển thị vào state chung; bọc màn đọc bằng `Theme(readerTheme)`; đổi tức thì khi kéo | Cao |
| UX-012 | Chủ đề tối | Không bao giờ vào nền tối, không theo hệ thống; trái NFR-10 và tiêu chí "đúng ở nền sáng và tối" của Gói bàn giao | [my_app.dart:74](../app/lib/app/my_app.dart#L74) | `ThemeMode.system` cho giao diện; màn đọc theo RD-03 ("Theo máy") | Cao |
| UX-013 | Hôm nay | Trạng thái cố định `returning`; luôn "Chào bạn quay lại" với ngày cố định | [today_tab.dart:32,52](../app/lib/ui/today/today_tab.dart#L32) | Chọn trạng thái từ dữ liệu; lời chào chỉ khi vắng từ 3 ngày (YC-8.10); ngày theo `fmtDateLong` | Cao |
| UX-014 | Mở bài nhanh | Cài đặt không ảnh hưởng nút nổi và Hôm nay; nhãn nút nổi thu sai lúc và không được lưu | [main_page.dart:48-51,111-118](../app/lib/ui/main/main_page.dart#L48-L51) | Lưu cài đặt và cờ "đã mở bài đầu tiên"; thu nhãn khi về Hôm nay lần đầu sau khi mở bài (đặc tả "Nút nổi thu chữ") | Cao |
| UX-015 | Sổ từ | Tìm kiếm luôn ra "không tìm thấy"; A–Z không sắp xếp; chỉ một nhóm | [vocab_book_tab.dart:40,110](../app/lib/ui/vocab_book/vocab_book_tab.dart#L40) | Lọc tiền tố trên máy; sắp xếp; nhóm theo ngày lưu; nhớ lựa chọn | Cao |
| UX-016 | Lịch sử | Lọc và tìm không có tác dụng; xóa toàn bộ rỗng | [history_tab.dart:90-116](../app/lib/ui/history/history_tab.dart#L90-L116) | Như trên; trạng thái trống theo bộ lọc | Cao |
| UX-017 | Màn đọc | Chỉ hỗ trợ đoạn văn; thiếu khối liên kết, mã, bảng, ảnh, nhúng (YC-1.5a); không có WebView trang gốc (YC-1.6) | `ReaderBlockModel.parse` trên `sampleParagraphs` | Trình tách nội dung kèm `ReaderBlock` theo bảng "Khối nội dung trong bài" | Cao |
| UX-018 | Bắt đầu sử dụng | "Thử với bài mẫu" về Hôm nay; gợi ý tại chỗ hiện ở mọi bài và mọi lần | [onboarding_share_page.dart:137](../app/lib/ui/onboarding_share/onboarding_share_page.dart#L137), [reader_page.dart:75](../app/lib/ui/reader/reader_page.dart#L75) | Mở RD-01 với bài mẫu; lưu cờ đã xem gợi ý | Cao |
| UX-019 | Dữ liệu và quyền riêng tư | Xuất CSV, xóa toàn bộ, công tắc đồng ý không có tác dụng | [settings_page.dart:69-107](../app/lib/ui/settings/settings_page.dart#L69-L107), [privacy_page.dart:26](../app/lib/ui/privacy/privacy_page.dart#L26) | Nối dịch vụ; thông báo `wipeDoneToast`, `privacyOnToast`/`privacyOffToast` | Cao |
| UX-020 | Mở bài | EN-01, RD-02, LK-03 không có đường vào; trạng thái chậm 8 giây không bao giờ bật | [article_opening_page.dart:31](../app/lib/ui/article_opening/article_opening_page.dart#L31) | Nối LN-01, EN-01, RD-01 theo bảng chuyển màn (EN-01 được **thay** bằng RD-01) | Cao |
| UX-021 | Sự kiện | Không có lớp sự kiện, cổng đồng ý, hàng đợi (YC-9) | — | Sinh từ `events.json` như Gói bàn giao mô tả | Cao |

### P2 — Trung bình

| Mã | Nhóm | Mô tả | Bằng chứng | Đề xuất | Tin cậy |
|---|---|---|---|---|---|
| UX-022 | Điều khiển gây hiểu lầm | Dòng nguồn ở mặt sau thẻ trông như link nhưng không chạm được | [review_page.dart:282-294](../app/lib/ui/review/review_page.dart#L282-L294) | Bọc `AppTapTarget` để mở bài (YC-5.3; `article_opened` nguồn "màn kết thúc Gặp lại"/thẻ) | Cao |
| UX-023 | Back Android | Ở tab Sổ từ hoặc Lịch sử, Back thoát app; đặc tả nói phải về Hôm nay | Không có `PopScope` trong `main_page.dart` | `PopScope` ở `MainPage` | Cao |
| UX-024 | Tấm tra | Không vuốt để đóng, không kéo mở rộng 50↔90% | [reader_page.dart:232-293](../app/lib/ui/reader/reader_page.dart) | Đổi sang `DraggableScrollableSheet` như đặc tả mà vẫn giữ cơ chế cuộn câu | Cao |
| UX-025 | Lật thẻ | Hai nửa chạy **cùng lúc** (cả hai mặt cùng hiện, xoay chồng nhau) thay vì "0→90°, đổi mặt, −90→0" | [review_card.dart:235-260](../app/lib/common_view/gaplai/review_card.dart) | Một `AnimationController` hai pha | Trung bình [Suy luận, cần chạy] |
| UX-026 | Chuyển thẻ | Sau khi chấm, `showBack` về `false` nên thẻ **lật ngược lại** thay vì thẻ mới trượt vào 16 px/200 ms | `_grade()` [review_page.dart:111-121](../app/lib/ui/review/review_page.dart#L111-L121) | Khóa `ValueKey` theo id thẻ; chuyển cảnh `cardAdvance` | Trung bình [Suy luận] |
| UX-027 | Khối Xong bài | "Mở bài mới" làm `pop`; thiếu biến thể không có thẻ đến hạn và nút "Đánh dấu đã đọc xong" | [reader_page.dart:210-220](../app/lib/ui/reader/reader_page.dart) | Mở LN-01; các biến thể theo YC-10.12 và ca biên "Bài rất ngắn" | Cao |
| UX-028 | HS-02 | Chạm viên từ chỉ đóng tấm; "Đọc tiếp" chỉ đóng tấm; "Đánh dấu đã xong" rỗng | [article_detail_sheet.dart:30,92,101](../app/lib/ui/popups/article_detail_sheet.dart) | Mở VB-02, RD-01; đổi trạng thái | Cao |
| UX-029 | Thẻ Đọc tiếp | Menu ⋯ không làm gì; "Xem Lịch sử" không đổi tab | [today_tab.dart:140-148](../app/lib/ui/today/today_tab.dart#L140-L148) | Theo YC-8.9 | Cao |
| UX-030 | Hiệu năng màn đọc | `setState` ở **mỗi** sự kiện cuộn dựng lại toàn bộ đoạn văn và span; với bài 5.000 từ có nguy cơ giật | [reader_page.dart:113-127](../app/lib/ui/reader/reader_page.dart) | Tách vạch tiến độ và thanh trên ra `ValueListenableBuilder`; chỉ đổi khi hướng cuộn đổi | Trung bình [Suy luận; đo bằng DevTools] |
| UX-031 | Gợi ý tại chỗ | Vị trí cố định `Alignment(-0.6, 0.1)`, không neo vào từ chọn sẵn; có thể chỉ sai từ trên màn khác cỡ | [reader_page.dart:258-266](../app/lib/ui/reader/reader_page.dart) | Neo theo hộp của từ (`getBoxesForSelection` đã có sẵn) | Trung bình [Suy luận] |
| UX-032 | Xóa dữ liệu bước 2 | Nút xếp dọc, Xóa ở trên; hifi (chi tiết chờ duyệt) là Hủy trái, Xóa phải cùng cỡ | [wipe_data_dialog.dart:104-115](../app/lib/ui/popups/wipe_data_dialog.dart#L104-L115) | Chờ quyết định C-3 | Trung bình |
| UX-033 | Cài đặt | Các hàng Hiển thị, Bộ dịch, Xuất không làm gì; giá trị cố định ("Kem", "Tắt", "24 mục") | [settings_page.dart:61-108](../app/lib/ui/settings/settings_page.dart) | Nối state; Hiển thị mở RD-03 (cần xác nhận đích, J-6) | Cao |
| UX-034 | Hành vi trình đọc màn hình | Từ danh sách chọn từ, bảng tra không có "Chọn từ khác" (`showChooseAnotherWord` không truyền; `onBackToWords: () {}`); tiêu điểm không quay về đoạn | [reader_page.dart:450-484](../app/lib/ui/reader/reader_page.dart), [lookup_sheet_view.dart:112](../app/lib/ui/popups/lookup_sheet_view.dart#L112) | Theo mục "Tra từ bằng trình đọc màn hình" | Cao |
| UX-035 | Phát âm | Mọi `AudioButton` có `onTap: () {}`; các trạng thái đang phát, chuẩn bị, không phát được không có | review, entry_detail, lookup | Nối `PronunciationService` (một nguồn âm thanh mỗi lúc) | Cao |

### P3 — Thấp

| Mã | Mô tả | Bằng chứng |
|---|---|---|
| UX-036 | Phiên bản hiển thị "0.1.0" viết cứng, lệch với `pubspec` 1.0.0+1 | [settings_page.dart:141](../app/lib/ui/settings/settings_page.dart#L141) |
| UX-037 | `debugPrint("-----------123")` còn sót | [my_app.dart:99](../app/lib/app/my_app.dart#L99) |
| UX-038 | Ô tìm Lịch sử dùng chuỗi trình đọc màn hình `historySearchA11y` làm chữ gợi ý hiển thị | [history_tab.dart:90-94](../app/lib/ui/history/history_tab.dart#L90-L94) |
| UX-039 | Shimmer và mã màu cứng của template (`shimmer.dart`, `rounded_rectangle_shimmer.dart`), `ScreenUtilInit` vẫn bọc app dù UI Gaplai dùng token; nên bỏ để tránh lệch hệ | [my_app.dart:35](../app/lib/app/my_app.dart#L35) |
| UX-040 | ARB còn khóa của template (`login`, `email`, `invalidPhoneNumber`…) | `intl_vi.arb` dòng 3-20 |
| UX-041 | Ngày, "6 ngày trước", "2 ngày trước", "08/10" viết cứng; mã `rel*`, `fmt*` chưa dùng | today_tab:52, review_page:158,199, article_detail_sheet:70 |

---

## F. Rà soát hành trình người dùng

Mỗi hành trình lấy từ 7 nhiệm vụ của kịch bản thử và các luồng trong Gói bàn giao.

| # | Hành trình | Mong đợi (requirements/prototype) | Hiện tại | Điểm vướng |
|---|---|---|---|---|
| J1 | **Lần đầu mở app** | OB-01 → OB-02 → bài mẫu (RD-01) kèm gợi ý | Vào thẳng Hôm nay; OB-01 không có đường vào | Người mới không được giải thích dữ liệu; không được mời thử bài mẫu |
| J2 | **Mở bài bằng link** | + → dán → Mở → EN-01 → RD-01 | + → tấm hiện, có tiêu điểm vào ô → Dán/Mở không làm gì | **Ngõ cụt.** Người dùng không có phản hồi nào sau khi bấm Mở |
| J3 | **Mở bài bằng Chia sẻ** | Chrome → Chia sẻ → Gaplai → RD-01 | Gaplai không xuất hiện trong bảng Chia sẻ | Điểm vào chính không tồn tại |
| J4 | **Đọc, tra, lưu** | Chạm từ → bảng tra đúng từ → Lưu → tô ngay | Chạm từ → bảng tra **luôn là nghĩa của negotiate** → Lưu đổi nút, kèm dòng "Đã lưu 6 ngày trước" | Thông tin sai, gây mất tin tưởng; lưu không có hiệu lực |
| J5 | **Gặp lại** | Hôm nay → Bắt đầu → lật → chấm → Hoàn tác → kết thúc | Chạy được bằng dữ liệu giả; Chưa nhớ bằng Nhớ; Hoàn tác không khôi phục; thẻ lật ngược thay vì đổi thẻ | Người dùng không phân biệt được đã sang thẻ mới chưa (UX-026) |
| J6 | **Tìm lại từ** | Sổ từ → gõ → kết quả → chi tiết | Gõ bất kỳ thì "Không tìm thấy" | **Ngõ cụt** và gây hiểu lầm: người dùng nghĩ từ chưa được lưu |
| J7 | **Đọc tiếp bài cũ** | Hôm nay → Đọc tiếp → đúng vị trí; hoặc Lịch sử → bài | Luôn mở cùng bài mẫu từ đầu | Không giữ vị trí (YC-1.8) |
| J8 | **Đổi hiển thị đọc** | Aa → kéo cỡ → bài đổi ngay | Thanh trượt di chuyển, bài không đổi | Phản hồi giả: điều khiển có vẻ hoạt động nhưng không có tác dụng |
| J9 | **Xóa và hoàn tác** | Xóa → thanh Hoàn tác 5 giây | Không có gì xảy ra | Không có phản hồi |
| J10 | **Rút đồng ý, xuất, xóa dữ liệu** | Công tắc lưu; CSV qua bảng chia sẻ; xóa hai bước | Công tắc đổi tạm; Xuất rỗng; xóa chỉ đóng hộp thoại | Rủi ro pháp lý khi phát hành |

**Số bước** của các luồng có hình (J1 theo thiết kế, J5) khớp với prototype. Kiến trúc thông tin không có bước thừa. Vấn đề nằm ở **hành vi**, không ở cấu trúc.

---

## G. Thiết kế hình ảnh và chuyển động

### G.1 Hình ảnh

| Hạng mục | Kết quả | Loại |
|---|---|---|
| Token màu, chữ, khoảng, bo góc, độ nổi | Dùng qua `context.colors`, `AppType`, `AppSpace`, `AppRadius`; còn 2 mã màu rời trong thành phần Gaplai (`Colors.black` 8% để làm tối nút khi nhấn ở [app_button.dart:338](../app/lib/common_view/gaplai/app_button.dart#L338); chữ trắng `0xFFFFFFFF` ở [source_badge.dart:72](../app/lib/common_view/gaplai/source_badge.dart#L72), đúng đặc tả "chữ trắng" của ô chữ cái) | Chấp nhận được |
| Phông giao diện | **Thiếu Be Vietnam Pro** (UX-002) nên giao diện không hiển thị đúng phông đã duyệt | Vi phạm đặc tả |
| Nền tối, nền kem | Có token nhưng không áp dụng lúc chạy (UX-011, UX-012) | Vi phạm đặc tả |
| Biểu tượng | Lucide nét mảnh qua `AppIcons`; nhất quán | Đạt |
| Biểu tượng ứng dụng | Ô chữ "G" tạm, chờ P1-6 | Chờ quyết định tên |
| So từng khung hifi | **Chưa kiểm**: không render được hifi lẫn app | Mục I |

Ngoài các mục trên, tôi **không thấy dấu hiệu** gradient, bóng thừa hay trang trí lệch hệ trong các màn Gaplai. Phần đánh bóng có tác động lớn nhất **chưa phải hình ảnh**, mà là phản hồi hành vi (UX-007, UX-010, UX-026).

### G.2 Chuyển động

| Tương tác (đặc tả) | Cài đặt | Kết luận |
|---|---|---|
| Nhấn nút 0,97/100 ms | `AppTapTarget`, `AppButton` | Đạt [Đã kiểm mã] |
| Nhấn hàng: đổi nền | `list_rows.dart`, `settings_group.dart` | Đạt về cơ chế; chưa kiểm có chuyển 150 ms hay không |
| Đổi tab: mờ 150 ms, giữ vị trí cuộn | `IndexedStack` + `FadeTransition` | Đạt |
| Đẩy màn 24 px, tập trung 16 px | `slideAndFade` | Đạt; **chưa kiểm** cử chỉ vuốt quay lại iOS với `CustomRoute` |
| Tấm trượt: kéo theo ngón, thả quá 30% thì đóng | Không có (UX-024) | Thiếu |
| Chạm từ: câu và từ đổi nền, bài cuộn cùng nhịp tấm | Có | Đạt [Suy luận] |
| Lưu từ: dấu tô lan trái sang phải 220 ms | Thành phần có (`_SpreadIn` trong [highlight_mark.dart:101-125](../app/lib/common_view/gaplai/highlight_mark.dart#L101-L125)), nhưng màn đọc không bao giờ đổi tập từ đã lưu khi bấm Lưu nên hiệu ứng không chạy | Có thành phần, chưa nối |
| Lật thẻ hai nửa | Chồng nhau (UX-025) | Lệch |
| Chuyển thẻ 16 px/200 ms | Không có (UX-026) | Thiếu |
| Thanh Hoàn tác vào 180 ms / ra 120 ms, giữ 5 giây | Không có hiệu ứng, không hẹn giờ | Thiếu |
| Thông báo nhanh 2,4 giây | `AppToast` có nhưng không bao giờ hiển thị | Thiếu |
| Nút nổi thu chữ 132→58, 200 ms | `AnimatedSize` 200 ms ở [app_fab.dart:41-42](../app/lib/common_view/gaplai/app_fab.dart#L41-L42) | Đạt cơ chế; sai lúc kích hoạt (UX-014) |
| Xong bài: dấu tích phóng 0,85→1, chỉ khi đọc tới 90% | `TweenAnimationBuilder` 0,85→1 ở [finish_block.dart:150-163](../app/lib/common_view/gaplai/finish_block.dart#L150-L163) chạy **ngay khi khối được dựng**, tức lúc mở bài khi khối còn ở ngoài màn hình, chứ không phải khi đọc tới cuối | Lệch thời điểm [Suy luận] |
| Vạch tiến độ 120 ms tuyến tính; thanh trên ẩn/hiện 200 ms | Có | Đạt; xem UX-030 về hiệu năng |
| Đang mở bài: vạch chạy, ánh sáng lướt | `LoadingBar`, `ReaderSkeleton` có nhánh giảm chuyển động | Đạt cơ chế; màn không vào được |
| Giảm chuyển động | Có ở mọi chuyển động đã cài | Đạt |

---

## H. Lộ trình khắc phục theo ưu tiên

### Giai đoạn 0 (chặn, phải làm trước): khôi phục

1. Khôi phục git và 52 file hỏng (UX-001); thêm phông Be Vietnam Pro (UX-002); khôi phục Gradle.
2. Chạy được `flutter analyze` và chạy app trên máy giả lập. Chụp ảnh 24 màn để so với hifi.

*Vì sao đứng đầu*: không có bản chạy được thì không nghiệm thu được gì.

### Giai đoạn 1: tuân thủ và đầy đủ (bắt buộc)

Theo đúng "Thứ tự xây" của Gói bàn giao:

1. **Nền móng**: kho dữ liệu §5.3; cài đặt và đồng ý; theme theo hệ thống và nền đọc (UX-011, UX-012); lớp sự kiện có cổng đồng ý (UX-021).
2. **Bắt đầu sử dụng**: định tuyến lần đầu; ghi đồng ý; bài mẫu kèm gợi ý một lần (UX-004, UX-018).
3. **Vòng lặp lõi**: LN-01 → EN-01 → RD-01/RD-02; điểm vào Chia sẻ và menu chọn chữ; bảng tra với dữ liệu thật và đủ trạng thái; lưu; kéo chọn cụm (UX-003, 005, 006, 007, 008, 017, 020).
4. **Gặp lại và Hôm nay**: chấm đúng, Hoàn tác thật, thang 1-3-7-14-30; Hôm nay theo dữ liệu; mở bài nhanh (UX-009, 013, 014).
5. **Quản lý**: tìm, sắp xếp, lọc; xóa kèm Hoàn tác dùng chung; xuất CSV; xóa toàn bộ (UX-010, 015, 016, 019).

*Phụ thuộc*: P0-3 (nguồn từ điển) chặn bước 3; quyết định Cổng 1 (J-1).

### Giai đoạn 2: khả dụng và tương tác

Gồm UX-022 đến UX-029, UX-033 đến UX-035: link nguồn chạm được, Back Android, tấm kéo được, lật thẻ và chuyển thẻ đúng đặc tả, khối Xong bài đủ biến thể, HS-02, menu Đọc tiếp, trình đọc màn hình, phát âm.

*Vì sao ở đây*: mỗi mục gây ma sát rõ, nhưng chỉ có ý nghĩa sau khi luồng lõi đã chạy.

### Giai đoạn 3: hình ảnh, chuyển động, hiệu năng

- UX-030: đo trên máy 3 GB với bài 5.000 từ, NFR-13.
- UX-031.
- Hiệu ứng lưu từ, Xong bài, thanh Hoàn tác (G.2).
- UX-036 đến UX-041.
- Đi hết 222 điểm so khung trên Android và iOS thật.

### Giai đoạn 4: cần duyệt sản phẩm

Gồm C-2 (vuốt ở Lịch sử), C-3 (8 chi tiết chờ duyệt, gồm UX-032), P2-2 (khóa màn dọc, máy tính bảng), biểu tượng ứng dụng sau khi chốt tên. Không đề xuất tính năng mới ngoài phạm vi Bản 0.

---

## I. Danh sách kiểm tra thủ công

Chạy sau Giai đoạn 0. Mỗi mục kiểm trên Android 8+ và iOS 16+, ở nền sáng và tối (màn đọc thêm nền kem và trắng), cỡ chữ 100% và 200%, có và không có giảm chuyển động.

1. **Lần đầu**: cài mới → phải thấy OB-01. Chọn Từ chối → mở lại app → không hỏi lại (YC-7.7).
2. **Hai nút đồng ý**: đo bằng Layout Inspector, cùng chiều cao và chiều rộng.
3. **LN-01**: dán `abc` → viền đỏ sẫm, lỗi dưới ô, nút thành "Xóa". Dán link PDF → "Chưa hỗ trợ". Tắt mạng → lỗi mất mạng tại ô, không đổi màn.
4. **Chia sẻ Android**: từ Chrome chia sẻ link → Gaplai có trong danh sách → mở thẳng bài. Back → về Chrome.
5. **Tra từ**: chạm một từ ở dòng cuối màn → câu nằm trên mép bảng ≥ 16 px, không bị thanh trên che. Đóng bằng chạm ngoài, rồi **bằng vuốt xuống** → bài về đúng vị trí cũ (YC-2.9).
6. **Âm thanh**: bấm phát âm rồi chạm ngay từ khác → âm thanh cũ dừng (YC-2.8).
7. **Lưu**: Lưu → dấu tô lan 220 ms trong bài; dòng "Sẽ gặp lại từ ngày mai"; không có dòng "Đã lưu … trước". Chạm "Đã lưu" → bỏ lưu, dấu tô mờ đi.
8. **Kéo chọn**: chạm giữ "rolled" rồi kéo sang "out" → bảng tra cụm "roll out".
9. **Hiển thị**: kéo cỡ chữ → bài đổi ngay. Chọn Kem → dấu tô dùng `#F7D98C`/`#9A6414`.
10. **Gặp lại**: Lật thẻ → quan sát lật hai nửa, không thấy hai mặt cùng lúc. Chấm Chưa nhớ → bộ đếm không giảm; thẻ quay lại với "Gặp lại trong lượt ·". Hoàn tác → về mặt sau của thẻ vừa chấm. Thanh tự ẩn sau 5 giây (8 giây với TalkBack). Thanh không che nút.
11. **Thoát giữa lượt**: ✕ → thoát ngay, không hỏi; kết quả đã chấm còn nguyên.
12. **Sổ từ**: gõ "neg" → thấy negotiate trong 100 ms. A–Z → bỏ nhóm. Thoát rồi vào lại → giữ cách sắp xếp.
13. **Xóa kèm Hoàn tác**: xóa câu gốc → thanh 5 giây → nút nổi dịch lên cùng lúc → Hoàn tác khôi phục.
14. **Back Android**: ở tab Lịch sử bấm Back → về Hôm nay; bấm lần nữa → thoát.
15. **Quay lại trong 30 phút**: đang đọc, khóa máy 5 phút, mở lại → vào thẳng bài đúng vị trí. Sau 31 phút → Hôm nay.
16. **Cỡ chữ 200%**: bảng tra mở 90%, hai nút xếp dọc với Lưu dưới cùng; nút nổi chỉ còn "+"; không chữ nào bị cắt ở 360 và 320 điểm.
17. **TalkBack/VoiceOver**: mỗi đoạn là một điểm dừng; chạm hai lần mở "Chọn từ cần tra"; "Chọn từ khác" quay về danh sách; đóng thì tiêu điểm về đoạn; "Còn N từ" được đọc khi đổi.
18. **Hiệu năng**: bài 5.000 từ, sổ từ 5.000 mục → mở chế độ đọc tăng ≤ 300 ms; cuộn không rớt khung (DevTools Performance).
19. **Xuất CSV**: mở tệp bằng Excel → tiếng Việt hiển thị đúng (UTF-8 BOM); sổ từ trống → thông báo, không mở bảng chia sẻ.
20. **Xóa toàn bộ**: hai bước → về Hôm nay của người mới; bài mẫu ở thẻ Đọc tiếp; công tắc đồng ý giữ nguyên.

---

## J. Quyết định sản phẩm cần bạn xác nhận

| # | Câu hỏi | Vì sao cần bạn |
|---|---|---|
| J-1 | Code hiện tại là **code sản phẩm** hay **bản thử bỏ đi** trước Cổng 1 (#77)? | Quyết định có đầu tư Giai đoạn 1 trên nền này hay không |
| J-2 | Khôi phục 52 file hỏng bằng cách nào: remote git, lịch sử editor, hay dựng lại? | Có thể mất việc; tôi chưa đụng vào |
| J-3 | Mã màn Chi tiết mục từ là VB-02 hay VB-03 (C-1)? | Sửa requirements hay Gói bàn giao để truy vết test |
| J-4 | Lịch sử có vuốt ngang ở Bản 0 không (C-2)? | hifi và Hệ thống thiết kế nói ngược nhau |
| J-5 | Duyệt 8 chi tiết thiết kế chờ (#89 trở đi), đặc biệt thứ tự nút ở bước 2 xóa dữ liệu (UX-032) | Code đang lệch hifi ở điểm này |
| J-6 | Hàng "Hiển thị" trong Cài đặt mở gì? Tài liệu không ghi đích (RD-03 hay một màn riêng) | Thiếu đặc tả |
| J-7 | Màn hình chính có theo nền tối của hệ thống không? Requirements chỉ bắt buộc nền tối cho màn đọc, còn Gói bàn giao yêu cầu mọi màn đúng ở nền sáng và tối | Ảnh hưởng UX-012 |
| J-8 | Khóa màn dọc trên điện thoại (P2-2): code đang khóa theo `UiConstants.mobileOrientation` | Đề xuất mặc định của thiết kế, chưa duyệt |
