# Báo cáo triển khai — hoàn thiện cho người dùng thật · Gaplai Bản 0

| | |
|---|---|
| Ngày | 16/10/2026 |
| Tiếp nối | [implementation-report-2026-10-15.md](implementation-report-2026-10-15.md) (giữ nguyên) |
| Căn cứ | `gaplai-thiet-ke/requirements.md` 1.0 (chuẩn chức năng), Hệ thống thiết kế 0.3.1 (`ReaderBlock`), Bảng chữ, `events/events.json` |
| Môi trường kiểm | Flutter 3.27.4 / Dart 3.6.2, Windows; không có Android SDK, Xcode, thiết bị |
| Nhánh | `projects/4English` — chỉ commit cục bộ, chưa push |

## A. Tóm tắt

Trước giai đoạn này, **mọi link người dùng dán vào đều chỉ mở ở trang gốc** (WebView). Ở trang gốc không tô từ đã lưu, không có khối Xong bài, và không đọc được khi mất mạng. Chế độ đọc chỉ chạy với bài mẫu dựng sẵn. Đây là khoảng trống lớn nhất giữa bản hiện tại và một sản phẩm dùng được hằng ngày.

Giai đoạn này đã làm xong:

1. **Chế độ đọc cho link thật** (YC-1.5, 1.5a, 1.6, 1.7, 1.9, 1.10, 10.4, 10.6):
   - Tải trang, tách nội dung chính, rồi dựng đủ các khối của YC-1.5a.
   - Lưu tạm phần chữ trên máy, giữ tối đa 50 bài.
   - Tách không được thì chuyển sang trang gốc.
   - Đã thử trên 7 trang thật.
2. **Báo cáo lỗi Sentry có cổng đồng ý** (YC-6.1 bản 1.0, YC-6.7, #87). Không gửi nội dung người dùng.
3. **Ba lỗi dữ liệu thật** tìm ra trong lúc làm (mục C.3).

Vẫn **chưa sẵn sàng phát hành**. Các việc chặn còn lại cần mã native, khóa dịch vụ hoặc quyết định của bạn (mục F, G).

## B. Danh sách việc còn lại, theo yêu cầu

Phân loại:
- **Xong + kiểm** = đã có test tự động chạy pass.
- **Xong, chưa kiểm đủ** = có mã, nhưng chưa thử trên máy thật.
- **Chặn** = cần thứ nằm ngoài kho mã.

| Yêu cầu | Trạng thái | Ghi chú |
|---|---|---|
| YC-1.1 Mở bài qua nút Chia sẻ | **Chặn** (native) | Cần intent-filter Android và Share Extension iOS; không có SDK để biên dịch, thử |
| YC-1.2, 1.3, 1.4 Dán link, gợi ý từ bộ nhớ tạm | Xong + kiểm | Giai đoạn trước |
| YC-1.5 Chế độ đọc | **Xong + kiểm** (giai đoạn này) | Thử trên 7 trang thật, mục D.2 |
| YC-1.5a Khối nội dung | **Xong + kiểm** | Tiêu đề phụ, danh sách, trích dẫn, liên kết + "Mở liên kết", mã, bảng, ảnh tải khi tới gần kèm khung lỗi, dòng thay video/nhúng/biểu mẫu |
| YC-1.6 Không tách được thì về trang gốc | **Xong + kiểm** | Cần đăng nhập, quá ngắn, trang danh mục, lỗi máy chủ, hết giờ, trang quá dài |
| YC-1.7 PDF, video, ảnh | **Xong + kiểm** | Theo đuôi link và theo `Content-Type`; đã thử với PDF thật trên arXiv |
| YC-1.8 Mở lại đúng chỗ | Xong + kiểm | Tải lại phần chữ vẫn giữ vị trí |
| YC-1.9 Đọc offline bài đã lưu tạm | **Xong + kiểm** | |
| YC-1.10 Lưu tạm 50 bài, không lưu ảnh, không gửi nội dung | **Xong + kiểm** | Ảnh chỉ nằm trong bộ nhớ đệm RAM |
| YC-1.11 Cỡ chữ, nền | Xong + kiểm | Giai đoạn trước |
| YC-1.12 Tra từ menu chọn chữ (Android) | **Chặn** (native) | Màn LK-02 đã có, còn thiếu điểm vào PROCESS_TEXT |
| YC-1.13 Bài mẫu VOA thật | **Cần quyết định** | Bài mẫu hiện là bài của prototype (`worknotes.example`) |
| YC-2 Tra từ | Xong + kiểm | YC-2.3 (nhiều từ gốc) chờ gói từ điển (P0-3) |
| YC-3 Dịch câu | **Chặn** (D2, native) | ML Kit; giao diện đã hiện đúng trạng thái lỗi |
| YC-4, YC-5 Lưu, Gặp lại | Xong + kiểm | Giai đoạn trước |
| YC-6.1–6.5, 6.9, 6.10 | Xong + kiểm | Báo lỗi có cổng đồng ý thêm ở giai đoạn này |
| YC-6.7 Không gửi nội dung, kể cả trong báo cáo lỗi | **Xong + kiểm** | Không gửi thông điệp lỗi; bỏ đường dẫn tệp trên máy |
| YC-6.8 Nhãn quyền riêng tư trên cửa hàng | **Cần làm khi phát hành** | Khai trên Play Console và App Store Connect |
| YC-6.11 Xin đồng ý lại khi chính sách đổi loại dữ liệu | Chưa làm (yêu cầu "NÊN") | Bảng chữ đã có câu chữ; hiện chỉ có một phiên bản chính sách |
| YC-7, YC-8 | Xong + kiểm | Giai đoạn trước |
| YC-9 Sự kiện | Xong + kiểm | Commit `f195a31`; chưa gửi thử lên PostHog thật |
| YC-10 Lịch sử, tiến độ | Xong + kiểm | YC-10.6 hoàn tất ở giai đoạn này |

## C. Thay đổi

### C.1 Chế độ đọc (`6b5631a` phần nền, `5ab62b6`, `7b94a99`)

- **Domain**:
  - Thêm `ContentBlock` và `TextLink` (`entity/article_content.dart`).
  - Phần chữ tra được vẫn nằm ở `Article.paragraphs`; `blocks` chỉ quy định cách xếp các khối. Nhờ vậy tô từ, tách câu, vị trí đọc và khối Xong bài dùng chung một danh sách chữ với bài mẫu.
  - Thêm `ArticleContentRepository` và hàm `ArticleRepository.saveContent` (hàm này không tăng `openCount`).
- **Data**:
  - `ContentExtractor` viết bằng Dart thuần, theo hướng Readability:
    - Bỏ menu, thanh bên, bình luận, quảng cáo, phần bị ẩn, chú thích, danh mục tham khảo.
    - Chấm điểm đoạn văn để tìm thân bài, có trừ điểm theo mật độ link.
    - Gom các `<section>` của cùng một bài.
    - Coi trang danh mục là không tách được.
  - `HttpPageFetcher`:
    - Giới hạn 20 giây và 5 MB; theo tối đa 5 lần chuyển hướng.
    - Chỉ đọc header với nội dung không phải trang web.
    - Giải mã theo charset của header hoặc thẻ `<meta>`.
  - Phần tách nội dung chạy trong `Isolate.run`.
- **App**:
  - EN-01 tách trước rồi mới chuyển màn; WebView chỉ được tạo khi phải về trang gốc.
  - RD-01 dựng theo khối.
  - Bảng tra có nút "Mở liên kết".
  - ArticleLauncher báo `articleReopenOffline` khi bài đã bị bỏ phần chữ mà máy mất mạng.
- **Giới hạn chủ ý**: bài dài hơn 120.000 ký tự mở ở trang gốc (mục F.3).

### C.2 Báo cáo lỗi (`482534d`)

- `ErrorReporterImpl` và `SentryEnvelopeTransport` gửi theo giao thức envelope HTTP, viết bằng Dart thuần.
- Chỉ gửi khi người dùng đã đồng ý.
- Chỉ gửi loại lỗi và vị trí trong mã.
- Lỗi lặp cùng chỗ chỉ gửi một lần; tối đa 20 lỗi mỗi phiên.
- Bắt cả `FlutterError.onError`, `PlatformDispatcher.onError` và `runZonedGuarded`.

### C.3 Lỗi dữ liệu thật đã sửa

1. **Một lần ghi lỗi làm mất mọi lần ghi sau trong phiên.** Các lần ghi nối nhau bằng `_writeChain.then(...)`. Một lần lỗi (ví dụ đổi tên tệp thất bại) làm hỏng cả chuỗi, và mọi thao tác lưu sau đó âm thầm không ghi xuống đĩa. Đã sửa, có test hồi quy.
2. **Tệp chính ghi lại toàn bộ phần chữ mỗi lần lưu tiến độ** (vài giây một lần khi đang đọc). Giờ phần chữ của mỗi bài nằm ở tệp riêng `gaplai_content/<băm>.json` và chỉ được ghi khi đổi. Dữ liệu cũ tự chuyển sang dạng mới.
3. Hai lỗi do test bắt được ngay trong lúc làm mục 2:
   - Bước chuyển dữ liệu cũ đánh dấu nhầm "đã ghi", dẫn tới mất phần chữ.
   - Bước dọn tệp thừa so sánh đường dẫn có dấu phân cách khác nhau, nên xóa nhầm tệp trên Windows.

   Cả hai đã sửa trước khi commit, có test.

## D. Kiểm chứng

### D.1 Đã chạy

| Kiểm | Kết quả |
|---|---|
| `flutter test` domain | 22/22 pass |
| `flutter test` data | 64/64 pass (trước giai đoạn: 28). Test kho chạy 5 lần liên tiếp đều pass |
| `flutter test` app | 45/45 pass (trước giai đoạn: 34) |
| `dart analyze` | 0 lỗi ở cả ba module. Số mục còn lại bằng mức trước (34 / 6 / 27, đều có từ trước) |
| Quét bí mật trên diff | Không thấy khóa hay mật khẩu |

### D.2 Thử bộ tách trên trang thật (mạng thật, `HttpPageFetcher`)

| Trang | Kết quả | Đúng mong đợi |
|---|---|---|
| VOA Learning English (bài học) | Chế độ đọc, 748 ký tự, tiêu đề phụ, danh sách, 2 ảnh | Có |
| Wikipedia "Remote work" | Chế độ đọc, 57 nghìn ký tự, bắt đầu đúng đoạn mở đầu, đã bỏ tham khảo, "[a]", "edit" | Có (sau 3 vòng sửa) |
| The Guardian (bài ngắn) | Chế độ đọc, 4 đoạn | Có |
| BBC News (trang chủ) | Trang gốc | Có |
| Flutter Blog (danh sách bài) | Trang gốc | Có |
| arXiv PDF | "Chưa hỗ trợ PDF" | Có |
| Gutenberg, *Pride and Prejudice* (714 nghìn ký tự) | Trang gốc, do vượt giới hạn độ dài | Có |

Đây chưa phải thử nghiệm D2 đầy đủ. D2 cần link và câu thật từ nhật ký đọc của người dùng (D5).

### D.3 Đo hiệu năng màn đọc (flutter test, chế độ debug, chỉ để so tương đối)

| Độ dài bài | Dựng lần đầu | Một khung cuộn |
|---|---|---|
| 20 nghìn ký tự | 739 ms | 89 ms |
| 120 nghìn ký tự | 541 ms | 109 ms |
| 400 nghìn ký tự | 1.655 ms | 449 ms |

### D.4 Chưa chạy được

- Build APK/IPA, chạy trên thiết bị, TalkBack/VoiceOver: không có SDK hay thiết bị.
- Gửi thật tới PostHog và Sentry: chưa có khóa và DSN.
- WebView ở EN-01/RD-02 và ảnh mạng thật trong màn đọc: test widget không có mạng. Mới kiểm được nhánh lỗi của ảnh (khung "Ảnh không tải được").

## E. Cấu hình vận hành

### E.1 Khóa dịch vụ

Đặt trong `env/<flavor>.env`, theo dạng `KHÓA=GIÁ_TRỊ`, mỗi dòng một khóa. Thư mục `env/` đã nằm trong `.gitignore`. `tools/build_and_run_app.sh` đọc tệp này rồi truyền từng dòng thành `--dart-define`.

| Khóa | Bắt buộc | Không đặt thì |
|---|---|---|
| `POSTHOG_API_KEY` | Khi muốn đo sự kiện | Sự kiện chỉ nằm trong hàng đợi trên máy (tối đa 1.000), không gửi đi đâu |
| `POSTHOG_HOST` | Không | Mặc định `https://eu.i.posthog.com` |
| `SENTRY_DSN` | Khi muốn nhận báo lỗi | Không gửi báo lỗi |

Cả hai dịch vụ chỉ gửi khi người dùng đã đồng ý ở OB-01 hoặc trong Cài đặt.

### E.2 Dữ liệu trên máy (thư mục tài liệu riêng của ứng dụng)

| Tệp | Nội dung | Ghi khi |
|---|---|---|
| `gaplai_store.json` | Sổ từ, lịch Gặp lại, lịch sử đọc (không kèm phần chữ), lịch sử tra | Mỗi thay đổi; tiến độ đọc ghi trễ 2 giây |
| `gaplai_content/<băm>.json` | Phần chữ đã tách của một bài (tối đa 50 tệp) | Khi tách hoặc tải lại bài; tự xóa khi bài vượt giới hạn hoặc bị xóa |
| SharedPreferences | Cài đặt, bản đồng ý, hàng đợi sự kiện | |

- Mọi tệp đều ghi nguyên tử (ghi tệp tạm rồi đổi tên).
- Tệp chính hỏng thì được giữ lại thành `*.corrupt` và app bắt đầu lại.
- Tệp phần chữ hỏng thì bài vẫn ở lịch sử, mở lại sẽ tải lại từ link.

### E.3 Mạng

Ứng dụng chỉ kết nối tới:
- Máy chủ của chính bài người dùng mở (tải trang, tải ảnh).
- PostHog và Sentry, khi đã đồng ý và có khóa.

Không có máy chủ riêng nào. Nội dung bài không bao giờ được gửi đi.

## F. Rủi ro và hạn chế đã biết

1. **Chưa build và chưa chạy trên máy thật.** Phải đi hết 222 điểm nghiệm thu trên Android và iOS trước khi phát hành.
2. **Chất lượng tách nội dung trên link người dùng thật** mới thử được 7 trang. Cần làm D2 với nhật ký đọc (D5). Những trang dựng nội dung bằng JavaScript sẽ ra quá ngắn, nên sẽ về trang gốc. Cách này an toàn nhưng người dùng mất tô từ ở những trang đó.
3. **Màn đọc chưa ảo hóa**: cả bài được dựng một lần. Giới hạn 120.000 ký tự giữ cho mức này chấp nhận được. Muốn bỏ giới hạn thì phải chuyển RD-01 sang danh sách dựng lười, mà vị trí đọc, đo câu và tiến độ hiện đều dựa vào việc mọi đoạn đã được dựng. Chưa đo trên máy 3 GB (NFR-13).
4. **Ảnh**: tải trực tiếp từ máy chủ của bài, nên máy chủ đó thấy được địa chỉ IP người dùng. Đây cũng là điều xảy ra khi đọc ở trình duyệt. Cần nêu trong chính sách nếu luật sư thấy cần (D3).
5. **Trang cần cookie hoặc đăng nhập** có thể tải được ở trang gốc (WebView có cookie) nhưng không tách được, vì `HttpPageFetcher` không gửi cookie. Đây là cách làm có chủ ý để không mang dữ liệu đăng nhập ra khỏi WebView.

## G. Cần bạn quyết định hoặc cung cấp

| Việc | Ai | Ảnh hưởng |
|---|---|---|
| Khóa PostHog, DSN Sentry (đặt vào `env/production.env`) | Bạn | Đo YC-9; nhận báo lỗi |
| Bài mẫu VOA thật (YC-1.13): chọn bài, ghi nguồn | Bạn | Thay hằng số trong `sample_article.dart`; nếu đổi từ gợi ý `negotiate` thì gợi ý tại chỗ đổi theo |
| Giấy phép từ điển (P0-3, D1) | Bạn và luật sư | Phát hành |
| Luật sư xem chính sách (D3), nhãn cửa hàng (YC-6.8) | Bạn | Phát hành |
| Chia sẻ Android, PROCESS_TEXT, Share Extension iOS; ML Kit | Cần máy có Android SDK và Xcode | YC-1.1, 1.12, YC-3 |
| C-1…C-4 (từ báo cáo trước) | Bạn | Giao diện |
| Push nhánh `projects/4English` | Bạn | Các commit hiện chỉ ở máy này |

## H. Bổ sung: điều tra lỗi mở BBC, Sky Sports và các trang tin khác

Thử thật ngày 16/10/2026 (khoảng 01:40–02:05 UTC), trên mạng công ty nơi máy phát triển đặt, bằng chính `HttpPageFetcher` và `ContentExtractor` của ứng dụng.

### H.1 Nguyên nhân, theo bằng chứng

| Trang | Hiện tượng | Bằng chứng | Nguyên nhân |
|---|---|---|---|
| BBC News (`bbc.com`, `bbc.co.uk` `/news/articles/…`) | Lúc mở được, lúc không. Ứng dụng báo **"Không có mạng"** | `SocketException: HTTP connection timed out after 0:00:10` tới IP Fastly 151.101.x.x. `curl` trên cùng máy cũng chập chờn (mã 000). NPR (IP khác) cùng lúc vẫn trả 200 | (B) Kết nối tới CDN Fastly chập chờn trên mạng này. **Lỗi của ứng dụng**: mọi `SocketException` bị coi là mất mạng, nên báo sai và không chuyển sang trang gốc |
| BBC News, lúc tải được | Mở chế độ đọc nhưng đầu bài là "7 hours ago", tên tác giả; cuối bài là các thẻ chủ đề "Tax", "UK banking" | Bài dựng bằng Next.js; các khối nằm trong `data-component="byline-block"`, `"tag-list-block"`, `"links-block"`, không có class gợi ý | (G) Bộ tách chỉ xét `class` và `id`, không xét `data-component` / `data-testid` |
| BBC Sport | Tách đúng | 8 đoạn, tiêu đề đúng | — |
| Sky Sports | Không mở được | Chứng chỉ do proxy giải mã TLS của mạng công ty cấp, `CRYPT_E_REVOKED`. Thân trả về 403, tiêu đề "Notification: Policy: URL Filtering", nội dung "…thuộc loại: Sports and Recreation" | (E) **Bộ lọc URL của mạng công ty** chặn chuyên mục thể thao. Không liên quan tới Sky Sports hay ứng dụng. Chưa kiểm được Sky Sports từ mạng khác |
| AP News | Không mở được ở chế độ đọc | 403, tiêu đề "Just a moment...", `/cdn-cgi/challenge-platform/` | (E) Thử thách chống bot của Cloudflare. Không vượt qua |
| Al Jazeera, BBC (trang chủ) | Ứng dụng mở ở chế độ đọc một mớ tiêu đề bài ghép lại | Trang chủ, khối teaser | (G) Chưa nhận ra trang chủ không phải một bài |

### H.2 Sửa

- **Phân loại lỗi tải** (`ArticleContentRepositoryImpl`, `NotReadableReason`, `OpenFailure`):
  - Lỗi kết nối và hết giờ trả `ContentLoadFailed`. EN-01 hỏi trạng thái mạng của máy: mất mạng thật thì báo "Không có mạng"; còn mạng thì chuyển sang trang gốc. WebView dùng ngăn mạng của hệ điều hành và có cách tải riêng, nên thường vẫn mở được.
  - Mã 401/403, trang thử thách CDN (kể cả khi trả mã 200), mã 429 và các mã lỗi khác được ghi lý do rõ, rồi chuyển sang trang gốc.
  - Lỗi chứng chỉ được ghi là `insecure`.
- **Báo lỗi đúng nguyên nhân ở EN-01**, khi chính trang gốc cũng không mở được:
  - Mất mạng: "Không có mạng", có Thử lại.
  - Có mạng nhưng trang không phản hồi: "Không mở được trang này…", có Thử lại và "Mở bằng trình duyệt".
  - Lỗi bắt tay TLS hoặc chứng chỉ: "…kết nối không an toàn…". Không có Thử lại; chỉ có "Mở bằng trình duyệt" để trình duyệt tự cảnh báo.

  Ba câu chữ mới **chưa có trong Bảng chữ**; đã ghi chú "chờ duyệt" trong tệp arb.
- **Bộ tách**:
  - Xét thêm `data-component` và `data-testid`.
  - Bỏ các khối byline, links, dateline, timestamp, author-bio, và dòng chỉ có `<time>`.
  - Đọc JSON-LD: nhận ra trang chủ (đường dẫn `/`, hoặc `CollectionPage`/`ItemList`) khi trang không khai báo bài nào.
  - Dùng `articleBody` khi phần lấy từ DOM thiếu rõ rệt (trang dựng bằng JavaScript). Bỏ qua khi trang khai báo `isAccessibleForFree: false`, để không vượt tường phí.
- **Không làm**:
  - Không giả trình duyệt khác.
  - Không tắt kiểm tra chứng chỉ.
  - Không vượt thử thách chống bot hay tường phí.
  - Không thêm trình duyệt không giao diện hay máy chủ tách nội dung: WebView ở trang gốc đã chạy JavaScript và tôn trọng mọi kiểm soát truy cập của trang.

### H.3 Kết quả trên trang thật, sau khi sửa

| Trang | Tải | Kết quả | Chất lượng | Cách kiểm |
|---|---|---|---|---|
| BBC News bài `c32l4k2xdvrzo` | 200 lúc kết nối được; hết giờ lúc mạng chập chờn | Chế độ đọc; lúc hết giờ thì sang trang gốc, không còn báo mất mạng | 17 đoạn, đúng đầu và cuối, không còn giờ đăng, tác giả, thẻ chủ đề | Trang thật lưu lúc 01:43 UTC chạy qua bộ tách mới; test widget cho nhánh hết giờ |
| BBC Sport bài `c3n04gy12r91o` (`.com`, `.co.uk`) | 200 | Chế độ đọc | 8 đoạn, đúng | Thật, 02:04 UTC |
| BBC News trang chủ | 200 | Trang gốc (`indexPage`) | — | Thật |
| Sky Sports | 403 từ bộ lọc mạng công ty | Trang gốc (`accessDenied`) | **Chưa kiểm được trang thật** | Thật (chỉ thấy trang chặn) |
| AP News | 403, Cloudflare | Trang gốc (`accessDenied`) | — | Thật |
| Al Jazeera trang chủ | 200 | Trang gốc (`indexPage`) | — | Thật |
| Wikipedia, VOA | 200 | Chế độ đọc | Như mục D.2 | Thật |
| Guardian, NPR | Hết giờ lúc thử (cùng tuyến Fastly chập chờn) | Trang gốc | Chưa kiểm lại được lần này | Thật |

### H.4 Còn lại

- **Sky Sports**: phải thử từ mạng không bị lọc (4G, mạng nhà). Nếu khi đó trang trả nội dung, bộ tách sẽ xử lý như các trang khác. Chưa có bằng chứng nào cho thấy Sky Sports chặn ứng dụng.
- **Trang có thử thách chống bot** (AP News…): chỉ đọc được ở trang gốc. Lối hợp lệ duy nhất là để WebView của người dùng vượt thử thách như trình duyệt thường. Bản 0 chưa tách nội dung từ DOM của WebView.
- **Trang dựng hoàn toàn bằng JavaScript mà không có JSON-LD `articleBody`**: vẫn về trang gốc.
- **Không thử lại tự động khi hết giờ kết nối**: trang gốc là lối dự phòng. Nếu thử trên máy thật cho thấy lỗi hết giờ hay gặp, có thể thêm một lần thử lại có giới hạn cho riêng bước kết nối.
- **SSRF**: việc tải chạy trên máy người dùng, không qua máy chủ trung gian, nên không có máy chủ nào bị lợi dụng. Link trỏ vào mạng nội bộ chỉ tới được những gì chính người dùng tới được.
