# Tương thích trang tin — chế độ đọc · Gaplai Bản 0

| | |
|---|---|
| Ngày thử | 16/10/2026, 01:40–03:02 UTC |
| Môi trường | Windows, Dart 3.6.2 (flutter test), **mạng công ty có bộ lọc URL và proxy giải mã TLS** |
| Bộ thử | `data/test/live/site_compatibility_test.dart`, danh sách trang ở `site_matrix.dart` |
| Căn cứ | requirements YC-1.5, 1.5a, 1.6, 1.7; Hệ thống thiết kế `ReaderBlock` |

## 1. Đường mở bài hiện tại

Mọi bước chạy **trên máy người dùng**. Không có máy chủ trung gian hay dịch vụ tách nội dung bên ngoài.

```
Ô Mở bài / Chia sẻ / Lịch sử
  └─ LinkParser (domain)            kiểm tra, chuẩn hóa link, bỏ utm_*, nhận PDF/video theo đuôi
  └─ ArticleLauncher (app)          bài đã lưu tạm → RD-01; chưa có → EN-01; mất mạng → báo
  └─ EN-01 ArticleOpeningBloc
       └─ ArticleContentRepositoryImpl.fetch (data)
            ├─ HttpPageFetcher      dart:io HttpClient; theo 5 chuyển hướng; 10 giây kết nối, 20 giây tổng; 5 MB;
            │                       chỉ đọc header với nội dung không phải trang web; không cookie
            ├─ phân loại            401/403/thử thách CDN → accessDenied; 429; 4xx/5xx; TLS; quá lớn
            ├─ decodeBody           charset theo header, rồi theo <meta>; mặc định UTF-8
            └─ ContentExtractor     trong Isolate.run (mục 2)
       ├─ tách được   → ghi phần chữ vào máy → thay bằng RD-01 (chế độ đọc)
       ├─ không tách  → WebView tải trang gốc → RD-02 (chạy JavaScript, cookie của WebView)
       ├─ PDF, video  → "Chưa hỗ trợ …"
       └─ lỗi tải     → hỏi trạng thái mạng: mất mạng → báo; còn mạng → trang gốc
            └─ trang gốc cũng lỗi → offline / unreachable / insecure, kèm Thử lại hoặc Mở bằng trình duyệt
```

**Chiến lược JavaScript: lai, không thêm trình duyệt không giao diện.**
- Bước 1 tách từ HTML ban đầu và JSON-LD.
- Trang cần JavaScript, hoặc bị chặn với ứng dụng, mở ở trang gốc (RD-02). WebView của hệ điều hành chạy JavaScript và vượt thử thách như trình duyệt thường, do người dùng tự làm. Người dùng vẫn tra được từ bằng cách chọn chữ (YC-1.6).
- Lý do không thêm trình duyệt không giao diện hay máy chủ render:
  - 31/32 bài Việt và mọi bài quốc tế tải được đều có sẵn nội dung trong HTML ban đầu.
  - Trên điện thoại, chạy thêm một trình duyệt ẩn tốn bộ nhớ và pin (NFR-13).
  - Máy chủ render thì trái YC-1.10: nội dung bài không được rời máy.

## 2. Bộ tách nội dung (`ContentExtractor`)

Bộ tách dùng heuristic chung, kiểu Readability. **Không có quy tắc riêng cho từng trang.**

1. Đọc meta: `og:title`, `og:site_name`, `canonical`, JSON-LD (loại trang, `headline`, `articleBody`, `isAccessibleForFree`).
2. Nhận ra trang chủ và trang danh mục: đường dẫn `/`, `CollectionPage`, hoặc phần lớn chữ nằm trong link.
3. Dọn trang:
   - Bỏ script, nav, footer, aside, phần bị ẩn.
   - Bỏ khối có class, id, `data-component` gợi ý quảng cáo, bình luận, chia sẻ, byline, thẻ chủ đề. **Trừ khi** khối chứa nhiều đoạn văn thật.
   - Bỏ lưới thẻ giới thiệu bài khác.
4. Chấm điểm đoạn văn để tìm thân bài. Rồi kiểm lại bằng "khối nhỏ nhất chứa phần lớn văn xuôi":
   - Mở rộng khi khối được chọn quá hẹp.
   - Thu hẹp khi khối quá rộng và phần thừa chủ yếu là link.
5. Dựng các khối của YC-1.5a:
   - Bỏ dòng chỉ có ngày giờ và thẻ link bọc khối.
   - Chú thích ảnh dài (bài ảnh) thành đoạn văn.
6. Dùng `articleBody` (JSON-LD) khi phần lấy từ DOM thiếu rõ rệt. Không dùng khi trang khai báo bài trả phí.
7. Từ chối khi:
   - Chữ dưới 500 ký tự → trang gốc.
   - Chữ trên 120.000 ký tự → trang gốc (NFR-13).

## 3. Kết quả trên trang thật (lượt cuối, 02:57–03:02 UTC)

**Ứng dụng** = kết quả của đúng đường mở bài: `reader` là chế độ đọc, `original(lý do)` là trang gốc. **Chất lượng đạt** khi qua cả 7 ngưỡng ở mục 4.

### 3.1 Trang tin Việt Nam — 23/24 đạt; bài còn lại mở đúng ở trang gốc

| Trang | Bài | Tải | Cần JS | Ứng dụng | Chất lượng | Ghi chú |
|---|---|---|---|---|---|---|
| VnExpress | `/mua-mua-di-thuong-o-tp-hcm-5132888.html` | 200 | Không | reader | 10.926 ký tự, 64 đoạn, đạt | |
| VnExpress | `/ha-noi-bat-dau-cat-tia-hoa-sua-5132913.html` | 200 | Không | reader | 2.848 / 13, đạt | |
| VnExpress | `/4-gio-ha-thuy-nhip-cau-di-bo-…-5132937.html` (bài ảnh) | Hết giờ ở lượt cuối; 200 ở lượt trước | Không | reader (lượt trước: 2.234 / 12, đạt) | | Mạng chập chờn |
| VnExpress | `/song-thap-thom-o-chung-cu-…-5132189.html` (bài video) | 200 (lượt 2) | Không | reader 7.621 / 28, đạt | | **Mốc ban đầu: không tách được** (mục 5, lỗi 1) |
| Tuổi Trẻ | 3 bài: chính trị, xã hội, thời tiết | 200 | Không | reader | 1.439–4.789 ký tự, đạt | |
| Thanh Niên | 3 bài | 200 | Không | reader | 1.596–7.734, đạt | |
| Dân Trí | 3 bài, gồm bài có bảng giá | 200 | Không | reader | 6.803–11.615, đạt | Bảng giữ thành khối bảng |
| VietnamNet | 3 bài | 200 | Không | reader | 2.103–8.099, đạt | |
| Nhân Dân | 3 bài | 200 | Không | reader | 1.249–3.823, đạt | 1 bài hết giờ ở lượt 2 (mạng) |
| VOV | `/chinh-tri/…-post1341566.vov`, `/xa-hoi/…-post1341329.vov` | 200 | Không | reader | 2.512 / 15 và 1.745 / 7, đạt | Lượt đầu, bài thứ hai gặp trang thử thách → nay nhận ra (lỗi 5) |
| VOV | `/the-gioi/thoi-su-quoc-te-sang-1610-…-post1341751.vov` | 200 | Không | original(noArticle) | — | Bản tin âm thanh: thân bài chỉ có một đoạn sapo. Trang gốc là đúng |
| Znews | 3 bài, gồm bài ảnh `-post1689963` | 200 | Không | reader | 3.283–7.541, đạt | **Mốc ban đầu: lấy cả trang** (lỗi 3, 4) |

### 3.2 Trang tin quốc tế

| Trang | Bài | Tải | Cần JS | Ứng dụng | Chất lượng | Phân loại |
|---|---|---|---|---|---|---|
| BBC News | `/news/articles/c32l4k2xdvrzo`, `/news/articles/cm89zp48k4kzo` | 200 | Không (Next.js, nhưng nội dung có trong HTML) | reader | 3.199 / 17 và 2.751 / 21, đạt | |
| BBC Sport | `/sport/football/articles/c3n04gy12r91o` | Hết giờ ở lượt cuối; 200 ở các lượt trước | Không | reader (8 đoạn) | | Kết nối tới Fastly chập chờn |
| The Guardian | 3 bài (info, commentisfree, wellness) | 200 | Không | reader | 1.145–5.506, đạt | Thẻ "Read more" đã bỏ (lỗi 6) |
| Al Jazeera | 3 bài (news, economy, features) | 200 | Không | reader | 2.413–7.747, đạt | |
| Reuters | Trang `/world/` (không lấy được link bài) | **401** | — | original(accessDenied) | — | Chặn ứng dụng tự động. Không vượt qua |
| AP News | Trang chủ và `/world-news` | **403**, Cloudflare "Just a moment..." | — | original(accessDenied) | — | Thử thách chống bot |
| CNN | Trang chủ | TCP ✓; TLS ✗ "unable to get local issuer certificate", chứng chỉ thật của GlobalSign | — | Trang gốc (lý do insecure) | — | Kho chứng chỉ của Dart trên desktop thiếu chuỗi; chưa kiểm được trên Android, iOS |
| Sky Sports | `/football/news` | **403** "URL Filtering" | — | original(accessDenied) | — | **Bộ lọc của mạng công ty** (chuyên mục thể thao). Chưa kiểm được trang thật |

### 3.3 Các kiểu kỹ thuật khác

| Kiểu | Trường hợp thật | Kết quả | Kiểm bằng mẫu cố định |
|---|---|---|---|
| HTML dựng sẵn ở máy chủ | Báo Việt, Al Jazeera, Guardian | reader | Có |
| Next.js, `data-component` | BBC | reader, sạch byline và thẻ chủ đề | Có (`_bbcStylePage`) |
| `<section>` lồng nhau, nhiều chú thích | Wikipedia "Remote work" (57 nghìn ký tự) | reader | Có |
| Bài ảnh (chữ trong chú thích hoặc ô bảng) | VnExpress, Znews | reader | Có |
| Trang chỉ có video hoặc âm thanh | VOA "Lesson One", bản tin VOV | trang gốc | Có |
| Trang mục lục tài liệu | VOA "Teacher tools" | reader, vụn đoạn (nhiều link tải về) | — |
| Trang chủ, trang danh mục | BBC, Al Jazeera, BBC News | original(indexPage) | Có |
| Chuyển hướng http → https | `http://en.wikipedia.org/wiki/Web_scraping` | reader (lượt 1); lỗi DNS ở lượt cuối (mạng) | — |
| Thử thách chống bot | AP (Cloudflare), VOV (CDN khác) | original(accessDenied) | Có |
| Bộ lọc mạng công ty | Sky Sports | original(accessDenied) | Có |
| Nội dung chỉ có sau JavaScript | Không gặp trường hợp thật trong mẫu thử | Dùng JSON-LD `articleBody` nếu có, không thì trang gốc | Có |
| Bài trả phí khai báo trong JSON-LD | Không gặp | Không dùng `articleBody` | Có |
| PDF | arXiv | "Chưa hỗ trợ PDF" | Có |

## 4. Ngưỡng chất lượng (bộ thử)

Một bài **đạt** khi qua cả 7 ngưỡng:
- Tiêu đề có ít nhất 8 ký tự.
- Tổng chữ có ít nhất 600 ký tự.
- Có ít nhất 3 đoạn.
- Đoạn trùng nhau không quá 10%.
- Không còn dòng rác ngắn ("Quảng cáo", "Xem thêm", "Read more"…).
- Không có lỗi mã hóa: không có chuỗi kiểu "Ã", và bài tiếng Việt phải còn dấu.
- Đoạn ngắn hơn 25 ký tự (không tính ô bảng) chiếm dưới 40%.

Bộ thử cũng ghi đoạn đầu, đoạn cuối và tiêu đề `og:title`, để người xem đối chiếu với bài thật trên trình duyệt.

## 5. Lỗi tìm ra và cách sửa

| # | Lỗi | Trang | Nguyên nhân gốc | Sửa (chung cho mọi trang) |
|---|---|---|---|---|
| 1 | Bài video không tách được | VnExpress | Thân bài nằm trong `div.block_ads_connect`; token `_ads_` khớp bộ lọc quảng cáo nên cả thân bài bị xóa | Không xóa khối chứa từ 3 đoạn văn thật trở lên (≥ 500 ký tự, ít link) |
| 2 | Bài ảnh không tách được | VnExpress | Đoạn văn nằm trong `<figcaption>` và chỉ được tính là chú thích | Chú thích có ≥ 2 đoạn hoặc ≥ 200 ký tự thành đoạn văn tra được |
| 3 | Lấy cả trang (76 đoạn, có cả bài liên quan) | Znews | Lưới thẻ `<article class="article-item …">` có đoạn tóm tắt, được chấm điểm như văn xuôi | Bỏ lưới thẻ giới thiệu: ≥ 3 thẻ anh em cùng class đầu, mỗi thẻ ngắn và có tiêu đề là link |
| 4 | Lấy cả trang | Znews (bài ảnh) | Mỗi đoạn văn nằm trong một ô `<td>` riêng nên không khối nào được dồn đủ điểm | Kiểm lại bằng "khối nhỏ nhất chứa phần lớn văn xuôi" |
| 5 | Trang thử thách bị coi là trang thường | VOV | Bộ nhận diện chỉ biết các mẫu của Cloudflare | Nhận ra lời nhắn kiểm tra trình duyệt trên trang nhỏ, ít đoạn văn |
| 6 | Còn dòng "Read more" và tiêu đề bài khác | Guardian | Thẻ `<a>` bọc khối (rich link) chèn giữa bài | Bỏ link bọc khối; link chỉ bọc ảnh vẫn giữ |
| 7 | Dòng ngày giờ lẫn vào bài | Znews, BBC | Dòng siêu dữ liệu không nằm trong `<time>` | Bỏ dòng chỉ có ngày giờ (tiếng Việt và tiếng Anh) |

Mỗi lỗi có một test hồi quy trong `data/test/gaplai/article_content_test.dart`, nhóm "Mẫu từ trang thật (hồi quy)". Đã kiểm: **7/7 test hồi quy trượt trên bộ tách cũ và đạt trên bộ tách mới.**

Mốc so sánh trên trang Việt: **19/24 đạt trước khi sửa**, **31/32 đạt sau khi sửa** (lượt 2, 4 bài mỗi trang). Bài còn lại hết giờ do mạng.

## 6. Mạng hay ứng dụng — cách tách

Bộ thử đo từng tầng: DNS → TCP (thử tới 3 địa chỉ) → TLS (ghi bên cấp chứng chỉ) → HTTP (đúng bộ tải của ứng dụng, ghi mã, link cuối, chuỗi chuyển hướng, loại nội dung, kích thước, thời gian) → đường tách của ứng dụng.

Những lỗi **do mạng hiện tại**, không phải do ứng dụng:
- **Kết nối tới CDN Fastly** (BBC, Guardian, CNN, Wikipedia, cùng dải IP) và một số trang Việt: lúc được, lúc hết giờ hoặc lỗi DNS. `curl` trên cùng máy gặp đúng như vậy.
- **Sky Sports**: trang chặn "URL Filtering" của mạng công ty.
- **CNN**: lỗi chuỗi chứng chỉ trong Dart trên desktop.

Ứng dụng xử lý cả ba bằng cách chuyển sang trang gốc. Ứng dụng chỉ báo "Không có mạng" khi máy thật sự mất mạng.

Báo cáo của bộ thử (`build/live_report/`, đã nằm trong `.gitignore`) có ghi bên cấp chứng chỉ, nên có thể chứa tên proxy của mạng nội bộ. **Không commit báo cáo này.**

## 7. Chạy lại

```bash
cd data
GAPLAI_LIVE=1 flutter test test/live/site_compatibility_test.dart
# tùy chọn: GAPLAI_LIVE_SITES=vnexpress,bbc  GAPLAI_LIVE_PER_SITE=3  GAPLAI_LIVE_OUT=build/live
```

- Lần `flutter test` thường **bỏ qua** bộ thử này, nên test thường không phụ thuộc mạng.
- Bộ thử chạy tuần tự, nghỉ 0,4–0,6 giây giữa các yêu cầu, mỗi trang tối đa 4 trang mục lục cộng N bài.

## 8. Hạn chế còn lại

- **Chưa kiểm từ mạng không bị lọc** (4G, mạng nhà): Sky Sports, CNN, và các trang chập chờn qua Fastly.
- **Reuters, AP News** chặn ứng dụng tự động: chỉ đọc được ở trang gốc. Không vượt qua.
- **Trang chỉ dựng chữ bằng JavaScript và không có JSON-LD `articleBody`**: về trang gốc. Chưa gặp trường hợp thật trong mẫu thử.
- **Khung thông tin không có link nằm cạnh thân bài** (ví dụ hộp giới thiệu doanh nghiệp) có thể bị lấy kèm vào bài.
- **Trang mục lục nhiều link tải về** (VOA "Teacher tools") ra nhiều đoạn ngắn.
- **Chưa so từng chữ với bản trình duyệt**: mới so đoạn đầu, đoạn cuối và số đoạn.
- **Chưa thử trên Android hay iOS thật**: kho chứng chỉ và ngăn mạng ở đó khác Dart trên desktop.

## 9. Lượt mở rộng (03:19–03:31 UTC): thêm 17 trang, nhiều kiểu CMS

| Trang | Kiểu | Kết quả | Ghi chú |
|---|---|---|---|
| 24h | CMS riêng | reader, 2/2 đạt | |
| CafeF | Trả link `m.` cho máy di động | reader, 2/2 đạt | |
| VTV | Link tương đối | reader, 2/2 đạt | |
| The Verge | Next.js / WordPress VIP | reader, 2/2 | Bài 2 còn một dòng rác ngắn |
| NPR | CMS riêng | reader, 2/2 | Bài 2 có đoạn trùng (chú thích lặp) |
| dev.to | Blog kỹ thuật, khối mã | reader, 2/2 đạt | |
| Lao Động | **Cổng cookie bằng JavaScript** (trang 177 byte: đặt cookie rồi tải lại) | original(accessDenied) | WebView ở trang gốc tự chạy script và qua |
| Ars Technica | **405 "Human Verification"** | original(accessDenied) | Trước đây bị xếp nhầm là lỗi HTTP chung |
| NYTimes | 403 | original(accessDenied) | Tường phí và chặn ứng dụng |
| Kênh14, Substack | 403 "URL Filtering" | original(accessDenied) | Bộ lọc của mạng công ty |
| MDN | 403 "Policy Blocked" | original(accessDenied) | Bộ lọc của mạng công ty |
| Medium | SPA | Không tìm được link bài | Một lượt hết giờ kết nối |
| BBC Learning English | — | Hết giờ | Tuyến Fastly chập chờn |
| Gutenberg | Sách 714 nghìn ký tự | original(tooLong) | Đúng thiết kế (NFR-13) |
| arXiv | PDF | "Chưa hỗ trợ PDF" | Đúng thiết kế (YC-1.7) |

## 10. Thử thách chống bot, CAPTCHA: chính sách

Ứng dụng **không vượt qua** thử thách chống bot, CAPTCHA, cổng cookie bằng JavaScript, tường phí hay bộ lọc mạng. Cụ thể, ứng dụng không:
- giả dấu vân tay trình duyệt;
- tự chạy script thử thách trong bộ tải;
- giải CAPTCHA tự động;
- đổi IP hay đi qua proxy.

Lý do: đây là kiểm soát truy cập mà chủ trang cố ý đặt ra. Vượt qua chúng thường vi phạm điều khoản sử dụng, có thể khiến IP của người dùng bị chặn, và đưa rủi ro pháp lý vào sản phẩm.

Cách hợp lệ đang dùng: **trang gốc (WebView)**.
- Người dùng xem trang như trong trình duyệt bình thường.
- Nếu trang hiện thử thách, chính người dùng tự vượt qua; trình duyệt tự chạy cổng cookie bằng JavaScript.
- Người dùng tra từ bằng cách chọn chữ (YC-1.6).

## 11. Chế độ đọc từ trang đã hiện trong WebView (đã làm)

Giống chế độ đọc của Safari và Firefox: ứng dụng chỉ đọc HTML của trang mà WebView của người dùng đang hiển thị (sau khi JavaScript của trang đã chạy), rồi đưa qua cùng `ContentExtractor`. Ứng dụng không tải gì thêm, không tự động hóa thử thách, và không gửi nội dung đi đâu.

| Bước | Hành vi |
|---|---|
| EN-01, bộ tải bị chặn hoặc không tách được | WebView ẩn tải trang. Khi trang xong: tách từ HTML đang hiện. Nếu đó vẫn là trang thử thách thì chờ trang tự tải lại (tối đa 6 giây, ví dụ cổng cookie bằng JavaScript như Lao Động) rồi thử lại một lần. Tách được → RD-01 (chế độ đọc); không thì RD-02 |
| RD-02, trang gốc | Mỗi lần trang tải xong, kể cả sau khi **người dùng tự giải** thử thách hay CAPTCHA, ứng dụng thử tách. Được thì thay dải "không mở được ở chế độ đọc" bằng lời mời **"Chuyển sang chế độ đọc"**. Chỉ chuyển khi người dùng bấm; vị trí và tiến độ đọc được giữ |
| Thử thách cần người dùng | Không tự qua ở EN-01 (WebView ẩn), nên mở RD-02 để người dùng tự làm |

Mã:
- `app/lib/gaplai/webview_reader.dart`
- `OriginalPageSession.html()` và `pageLoads`
- `ArticleContentRepository.extractFromHtml`

Kiểm thử:
- 7 test widget và đơn vị trong `app/test/gaplai/webview_reader_test.dart`, dùng phiên WebView giả lập.
- 1 test ở tầng data.

**Chưa kiểm trên máy thật**: máy phát triển không có WebView, Android SDK hay Xcode. Cần thử trên Android và iOS với Lao Động, Ars Technica, AP News, NYTimes:
- `runJavaScriptReturningResult` với trang lớn;
- WebView ẩn kích thước 1×1 ở EN-01 có thể khiến trang dùng tải lười chưa dựng hết nội dung. Nếu gặp, RD-02 vẫn mời chuyển sau khi trang hiện đầy đủ.

Hai câu chữ mới (`originalReaderAvailable`, `originalSwitchToReader`) chờ Bảng chữ duyệt.
