# Tài liệu yêu cầu — Bản 0

| | |
|---|---|
| **Sản phẩm** | Ứng dụng đọc và luyện từ vựng tiếng Anh. Tên làm việc: **Gaplai** (tạm thời, quyết định #64) |
| **Phạm vi** | Bản 0: prototype trên điện thoại, Android và iOS, viết bằng Flutter |
| **Phiên bản tài liệu** | 1.0, 14/10/2026 |
| **Trạng thái** | Bản làm việc. Các thay đổi ở 0.4 đã được người sáng lập duyệt ngày 14/10/2026 (vòng 24) |
| **Căn cứ** | Tài liệu Product Concept, 43 quyết định qua 23 vòng trao đổi, 14 quyết định mới ở vòng 24 (mục 11), UX Blueprint Phase 1 và 2, báo cáo nghiên cứu "Đọc và ôn thú vị" |

**Lịch sử phiên bản**

| Bản | Ngày | Thay đổi |
|---|---|---|
| 0.2 | 13/10/2026 | Thêm YC-10 lịch sử đọc |
| 0.3 | 13/10/2026 | Thêm tô từ đã lưu và lịch sử tra |
| 0.4 | 14/10/2026 | Áp dụng phê duyệt UX Phase 1 và 2, báo cáo rà soát trước thiết kế: ngoại lệ iOS cho Chia sẻ; dịch câu chỉ qua nút trong bảng tra; mô hình dịch tải nền; sửa câu gốc ở Sổ từ; chọn nghĩa khi lưu; lưu cụm từ; quy tắc khối nội dung trong chế độ đọc; giới hạn và đếm thẻ trong phiên; Hoàn tác; xuất sổ từ; thuật toán ôn; phiên bản hệ điều hành tối thiểu; trả lời Q1, Q2, Q3, Q5, Q6, Q7. Các chỗ đổi được đánh dấu **(0.4)** |
| 0.5 | 14/10/2026 | Nút nổi "Mở bài" làm mặc định, có cài đặt chuyển về ô dán link (YC-8.1, YC-8.6); nút nổi có chữ cho người mới (YC-8.1); quyết định #58–#61. Các chỗ đổi được đánh dấu **(0.5)** |
| 0.6 | 14/10/2026 | Không hiện nhãn đến hạn, quá hạn hay số tồn ngoài Hôm nay và phiên ôn (YC-8.7); Sổ từ sắp xếp "Mới nhất" hoặc "A–Z" (YC-8.3); lần ôn tới nói bằng lời trung tính (YC-8.4); Lịch sử mặc định "Tất cả", bộ lọc không kèm số (YC-10.5); tên làm việc Gaplai; quyết định #62–#64. Các chỗ đổi được đánh dấu **(0.6)** |
| 0.7 | 14/10/2026 | Áp dụng báo cáo "Đọc và ôn thú vị" (Đ1–Đ10): Hôm nay mở đầu bằng thẻ Đọc tiếp (YC-8.1, 8.2, 8.9); mở thẳng bài khi quay lại trong 30 phút (YC-8.8); ôn hiển thị là "Gặp lại" (YC-5.14); thẻ có nguồn và thời điểm lưu (YC-5.3); thẻ cuối lượt là từ nhớ chắc nhất, màn kết thúc mới (YC-5.2, 5.12); đón người quay lại (YC-5.9, YC-8.10); khoảnh khắc Xong bài (YC-10.12); phần trăm chỉ ở Lịch sử (YC-10.2); không cắt ngang khi đọc (YC-8.7); đo nơi bắt đầu Gặp lại (YC-9); ghi B1–B6 cho Bản 1; quyết định #65–#75. Các chỗ đổi được đánh dấu **(0.7)** |
| 0.8 | 14/10/2026 | Sau báo cáo "Độ hoàn thiện thiết kế": nguồn chuẩn cho thiết kế (#76); chỉ viết code sản phẩm sau Cổng 1 (mục 7, #77); tương phản và vùng chạm (NFR-15, #78); hệ thống thiết kế 0.2 và đặc tả chuyển động (#79). Các chỗ đổi được đánh dấu **(0.8)** |
| 0.9 | 14/10/2026 | Xác nhận bốn điểm sau vòng hoàn thiện thị giác (#80). Không đổi yêu cầu chức năng |
| 1.0 | 14/10/2026 | Duyệt Bảng chữ 0.1 và Bảng sự kiện 0.1 (#81–#88): bảng chữ và đặc tả sự kiện là nguồn chuẩn; Chi tiết mục từ bỏ "Nhớ N lần" (YC-8.4); xóa toàn bộ lịch sử ở menu ⋯ của Lịch sử (YC-10.8); báo lỗi cũng cần đồng ý (YC-6.1, YC-9.1); bảng sự kiện và cách tính chỉ số (YC-9); tạo mã cài đặt mới khi xóa toàn bộ dữ liệu (YC-6.5). Hệ thống thiết kế 0.3 thay hẳn Phase 3. Các chỗ đổi được đánh dấu **(1.0)** |

## Cách đọc tài liệu này

- **PHẢI**: bắt buộc có trong Bản 0.
- **NÊN**: làm nếu không làm chậm Bản 0; có thể dời sang Bản 1.
- **CÓ THỂ**: tùy chọn.
- Tiêu chí chấp nhận viết theo dạng **KHI** … **THÌ** ứng dụng **PHẢI** …, để kiểm thử được.
- Con số có ghi "(đề xuất)" là chỉ tiêu ban đầu, sẽ chốt sau ba thử nghiệm kỹ thuật.
- Mã tính năng (F1, F2, …) khớp với mục 9 của Product Concept. Mã yêu cầu dạng YC-1.1 dùng để truy vết ở mục 10.
- Mã màn hình (HM-01, LK-01, …) khớp với UX Blueprint Phase 2.

---

## 1. Mục đích và phạm vi

### 1.1. Mục đích

Bản 0 chứng minh một vòng lặp duy nhất trên điện thoại: **đọc bài mình chọn → tra từ → lưu từ kèm câu gốc → ôn lại hôm sau.**

Bản 0 dành cho nhóm thử 30–50 người tuyển từ diễn đàn VOZ (Giai đoạn 2 trong kế hoạch kiểm chứng), và phải đo được các chỉ số của Cổng 2 (xem mục 7).

### 1.2. Tính năng trong Bản 0

| Mã | Tính năng | Yêu cầu |
|---|---|---|
| F14 | Mở bài và đọc trên điện thoại | YC-1 |
| F1 | Tra từ tại chỗ, nhận dạng từ đã chia, phát âm offline, tô từ đã lưu khi gặp lại, ghi lịch sử tra | YC-2 |
| F2 | Dịch câu trên máy bằng ML Kit | YC-3 |
| F3 | Lưu từ hoặc cụm từ kèm câu gốc | YC-4 |
| F4 | Ôn tập hằng ngày dạng flashcard | YC-5 |
| F8 | Quyền riêng tư, xin đồng ý, xuất sổ từ | YC-6 |
| — | Bắt đầu sử dụng | YC-7 |
| — | Điều hướng, màn hình chính và sổ từ | YC-8 |
| — | Sự kiện sử dụng để đo chỉ số | YC-9 |
| F14 (mở rộng) | Lịch sử bài đã đọc và tiến độ đọc | YC-10 |

### 1.3. Nguyên tắc xuyên suốt

1. **Không bắt người dùng đổi thói quen đọc.** Bài đến từ nút Chia sẻ hoặc link dán vào; không có trình duyệt đầy đủ trong ứng dụng.
2. **Dữ liệu học tập chỉ lưu trên máy.** Bản 0 không có máy chủ lưu dữ liệu người dùng và không có tài khoản.
3. **Chạy được khi mất mạng.** Tra từ, phát âm, lưu, ôn tập và đọc lại bài đã mở đều không cần mạng.
4. **Không dùng AI tạo sinh.** Dịch câu dùng ML Kit trên máy; Bản 0 chưa có Azure.
5. **Không gửi nội dung ra khỏi máy.** Nội dung bài, câu, từ và link không bao giờ được gửi đi; chỉ gửi sự kiện sử dụng khi người dùng đồng ý.
6. **(0.4) Lưu một chạm.** Không yêu cầu nào được thêm bước bắt buộc vào thao tác Lưu. Mọi lựa chọn bổ sung (đổi nghĩa, sửa câu) đều là tùy chọn.

---

## 2. Thuật ngữ

| Thuật ngữ | Nghĩa trong tài liệu này |
|---|---|
| Bài | Một trang web người dùng mở trong ứng dụng qua link |
| Chế độ đọc | Cách hiển thị bài sau khi tách nội dung chính khỏi trang, bằng giao diện của ứng dụng |
| Trang gốc | Cách hiển thị dự phòng: trang web nguyên bản trong khung trình duyệt nhúng |
| Từ gốc | Dạng từ điển của một từ: run là từ gốc của ran, running |
| Dạng từ | Dạng biến đổi theo thì, số, so sánh: ran, children, better |
| **(0.4)** Cụm từ | Mục từ điển gồm nhiều từ: cụm động từ (roll out), thành ngữ phổ biến |
| Mục đã lưu | Một từ gốc hoặc một cụm từ người dùng đã lưu, kèm một hoặc nhiều câu gốc |
| **(0.4)** Nghĩa đã chọn | Nghĩa được đánh dấu trong bảng tra tại lúc lưu; mặc định là nghĩa đầu tiên |
| Câu gốc | Câu trong bài chứa từ được lưu, kèm nghĩa đã chọn lúc lưu, tiêu đề và link bài |
| Thẻ ôn | Cách hiển thị một mục đã lưu trong phiên ôn: thẻ theo câu hoặc thẻ theo từ |
| Lịch ôn | Thời điểm đến hạn tiếp theo của từng mục, tính theo lặp lại ngắt quãng |
| Phiên ôn | Một lượt ôn tối đa 20 thẻ đến hạn. **(0.7)** Trên giao diện gọi là "lượt Gặp lại" |
| **(0.7)** Gặp lại | Tên hiển thị của việc ôn trên giao diện, thay cho "Ôn hôm nay". Trong tài liệu này, "ôn" và "phiên ôn" vẫn là thuật ngữ kỹ thuật |
| **(0.7)** Thẻ Đọc tiếp | Khối đầu tiên của màn Hôm nay, chứa đúng một bài đang đọc gần nhất (YC-8.9) |
| Gói từ điển | Dữ liệu từ điển Anh–Việt cài cùng ứng dụng |
| Gói âm thanh | Tệp phát âm sinh sẵn cho khoảng 10.000 từ, cài cùng ứng dụng |
| Mô hình dịch | Mô hình dịch Anh–Việt của ML Kit, tải về máy một lần |
| Sự kiện sử dụng | Bản ghi hành vi (ví dụ "đã lưu một mục") gửi về dịch vụ phân tích, không kèm nội dung |

---

## 3. Người dùng và tình huống chính

**Người dùng Bản 0:** người Việt thường xuyên tự đọc tiếng Anh, vì công việc hay sở thích (tài liệu, báo, blog, truyện trên web), tuyển từ diễn đàn VOZ.

**Tình huống chính:**

1. **Đọc và lưu.** Đang đọc một bài trên Chrome, người dùng bấm Chia sẻ, chọn ứng dụng, chạm vào từ lạ, xem nghĩa rồi bấm Lưu.
2. **Hiểu câu khó.** Gặp một câu dài, người dùng bấm Dịch câu trong bảng tra, hiểu và đọc tiếp.
3. **Ôn hôm sau.** Lúc chờ xe, người dùng mở ứng dụng, bấm "Gặp lại" và ôn khoảng 2–5 phút bằng chính các câu đã lưu.
4. **Tra nhanh trong ứng dụng khác (Android).** Đang đọc truyện trong một ứng dụng khác, người dùng chọn chữ, chọn "Tra bằng [tên ứng dụng]", xem nghĩa và lưu.
5. **Mất mạng.** Trên tàu điện, người dùng vẫn ôn tập và đọc tiếp bài đã mở.
6. **Đọc tiếp.** Hôm qua đọc dở một bài dài; hôm nay người dùng mở ứng dụng, thấy bài đó ở thẻ Đọc tiếp kèm câu mình dừng lại, chạm vào và đọc tiếp đúng chỗ. **(0.7)**
7. **Gặp lại từ cũ.** Đọc một bài mới, người dùng thấy từ "negotiate" được tô, nhận ra đây là từ đã lưu tuần trước, thử nhớ nghĩa rồi mới chạm vào để kiểm tra.
8. **(0.4) Quay lại sau nhiều ngày.** Bỏ ứng dụng một tuần, người dùng quay lại và chỉ gặp một phiên tối đa 20 thẻ, không có con số tồn đọng hay lời trách.

---

## 4. Yêu cầu chức năng

### YC-1. Mở bài và đọc (F14)

**Câu chuyện người dùng:** Là người đang đọc một bài tiếng Anh ở ứng dụng khác, tôi muốn mở bài đó trong ứng dụng bằng một chạm, để tra từ và lưu câu ngay khi đọc.

**Tiêu chí chấp nhận:**

- **YC-1.1 (0.4)** KHI người dùng chọn Chia sẻ một link từ ứng dụng khác và chọn ứng dụng này:
  - Trên **Android**, ứng dụng PHẢI mở bài đó mà không cần thêm bước nào.
  - Trên **iOS**, ứng dụng PHẢI thêm bài vào lịch sử với trạng thái "Đang đọc" và nói rõ người dùng cần mở ứng dụng để đọc. Lần mở ứng dụng tiếp theo, bài vừa thêm PHẢI nằm ở thẻ Đọc tiếp trên màn hình chính **(0.7)**. Lý do: iOS không cho tiện ích chia sẻ mở ứng dụng chính.
  - KHI người dùng quay lại từ bài mở qua Chia sẻ trên Android, THÌ ứng dụng NÊN trả về ứng dụng đã chia sẻ.
- **YC-1.2** KHI nội dung được chia sẻ là một đoạn chữ có chứa link, THÌ ứng dụng PHẢI lấy link đầu tiên trong đoạn đó.
- **YC-1.3** KHI người dùng sao chép một link ở bất kỳ đâu rồi dán vào ô "Mở bài" trên màn hình chính, THÌ ứng dụng PHẢI mở bài đó. KHI chuỗi dán vào không phải link hợp lệ, THÌ ứng dụng PHẢI báo lỗi ngay dưới ô.
- **YC-1.4** KHI mở ứng dụng mà bộ nhớ tạm có một link chưa từng mở, THÌ ứng dụng CÓ THỂ gợi ý mở link đó. Trên iOS, ứng dụng PHẢI tuân theo hộp thoại hỏi quyền dán của hệ điều hành.
- **YC-1.5** KHI tách được nội dung chính, THÌ ứng dụng PHẢI hiển thị bài ở chế độ đọc, gồm tiêu đề, tên nguồn và nội dung; bỏ quảng cáo, menu, thanh bên, phần bình luận và các phần không phải nội dung.
- **YC-1.5a (0.4)** Chế độ đọc PHẢI hiển thị các khối nội dung như sau:
  - **Tiêu đề phụ, đoạn văn, danh sách, trích dẫn:** hiển thị đầy đủ; tra từ và tô từ bình thường.
  - **Liên kết:** chữ trong liên kết hiển thị gạch chân mảnh màu chữ phụ, không dùng màu nhấn và không lẫn với dấu tô. Chạm vào chữ trong liên kết PHẢI mở bảng tra như mọi từ khác. Bảng tra PHẢI có nút "Mở liên kết" khi từ nằm trong liên kết.
  - **Khối mã:** chữ đơn cách, cuộn ngang trong khung riêng; không tra, không tô, không tính vào việc tách câu.
  - **Bảng:** cuộn ngang trong khung riêng; vẫn tra được từ trong ô.
  - **Ảnh:** hiển thị kèm chú thích, chỉ tải khi cuộn tới gần; không lưu tạm ảnh. KHI mất mạng, THÌ ảnh chưa tải PHẢI hiện thành khung "Ảnh không tải được" và không làm xô bố cục.
  - **Video, khung nhúng, biểu mẫu:** không hiển thị; NÊN thay bằng một dòng ghi chú có link về trang gốc.
- **YC-1.6** KHI không tách được nội dung (trang cần đăng nhập, nội dung quá ngắn, không tìm được khối nội dung chính), THÌ ứng dụng PHẢI chuyển sang hiển thị trang gốc và cho biết một số tính năng bị hạn chế. Ở trang gốc, người dùng PHẢI vẫn tra được từ bằng cách chọn chữ.
- **YC-1.7** KHI link trỏ tới nội dung không phải trang web (PDF, video, ảnh), THÌ ứng dụng PHẢI báo chưa hỗ trợ loại nội dung này.
- **YC-1.8** KHI người dùng rời bài rồi mở lại, THÌ ứng dụng PHẢI đưa về đúng đoạn đang đọc.
- **YC-1.9** KHI bài đã từng mở ở chế độ đọc và máy mất mạng, THÌ phần chữ của bài PHẢI vẫn đọc được từ bản lưu tạm trên máy.
- **YC-1.10** Ứng dụng PHẢI không gửi nội dung bài lên bất kỳ máy chủ nào. Phần chữ tách ra chỉ lưu tạm trên máy, tối đa 50 bài gần nhất (đề xuất); ảnh không được lưu tạm (0.4). Lịch sử đọc và tiến độ (YC-10) được giữ lâu hơn nội dung lưu tạm.
- **YC-1.11** Chế độ đọc PHẢI cho chỉnh cỡ chữ và NÊN có nền trắng, kem và tối.
- **YC-1.12** (Android) KHI người dùng chọn chữ trong ứng dụng khác và chọn "Tra bằng [tên ứng dụng]" trong menu chọn chữ, THÌ ứng dụng PHẢI hiện bảng tra (YC-2) mà không mở bài. KHI đoạn được chọn có nhiều từ, THÌ ứng dụng PHẢI cho chọn từ cần tra trong đoạn đó và dùng đoạn đó làm câu gốc khi lưu.
- **YC-1.13** Ứng dụng PHẢI có sẵn ít nhất một bài mẫu từ nguồn công cộng (VOA Learning English, có ghi nguồn), để người mới thử tra và lưu ngay khi cài đặt.

### YC-2. Tra từ (F1)

**Câu chuyện người dùng:** Là người đang đọc, khi gặp từ lạ tôi muốn chạm vào là thấy nghĩa tiếng Việt, để đọc tiếp mà không bị đứt mạch.

**Tiêu chí chấp nhận:**

- **YC-2.1 (0.4)** KHI người dùng chạm vào một từ ở chế độ đọc, THÌ ứng dụng PHẢI hiện bảng tra gồm: từ, IPA (giọng Anh–Mỹ), nút phát âm, các nghĩa tiếng Việt nhóm theo từ loại, và ví dụ (nếu có). Nghĩa đầu tiên PHẢI được đánh dấu là nghĩa đã chọn. Người dùng CÓ THỂ chạm vào một nghĩa khác để đổi nghĩa đã chọn trước khi lưu.
- **YC-2.1a (0.4) Cử chỉ trong bài:** chạm một từ là tra từ; chạm giữ rồi kéo là chọn nhiều từ. Ứng dụng PHẢI không gán thêm hành động nào khác cho chạm giữ.
- **YC-2.2** KHI từ được chạm là một dạng biến đổi, THÌ ứng dụng PHẢI tra theo từ gốc và ghi rõ dạng từ, ví dụ "ran: quá khứ của run", "children: số nhiều của child".
- **YC-2.3 (0.4)** KHI một dạng ứng với nhiều từ gốc (left, saw, found), THÌ ứng dụng PHẢI hiện mỗi từ gốc thành một khối riêng, khả năng phổ biến hơn xếp trước. Mỗi khối PHẢI có nút Lưu riêng.
- **YC-2.4 (0.4)** KHI người dùng kéo chọn liền nhiều từ, THÌ ứng dụng PHẢI tra cả cụm nếu gói từ điển có mục cụm từ đó (ví dụ "roll out"), và cụm đó PHẢI lưu được như một mục (YC-4.9). Nếu không có mục cụm từ, ứng dụng PHẢI gợi ý dịch đoạn đã chọn.
- **YC-2.5** KHI từ không có trong gói từ điển, THÌ ứng dụng PHẢI báo "chưa có trong từ điển" và gợi ý dịch câu.
- **YC-2.6** Tra từ PHẢI hoạt động khi mất mạng.
- **YC-2.7** KHI người dùng bấm nút phát âm, THÌ ứng dụng PHẢI phát âm thanh từ gói âm thanh nếu từ có trong gói; nếu không, ứng dụng PHẢI dùng giọng đọc có sẵn trên máy.
- **YC-2.8** KHI người dùng chạm sang từ khác, đóng bảng tra hoặc rời bài trong lúc âm thanh đang phát hoặc đang chờ phát, THÌ ứng dụng PHẢI dừng ngay âm thanh đó. Ứng dụng PHẢI không bao giờ phát âm thanh của một từ sau khi người dùng đã chuyển sang từ khác.
- **YC-2.9 (0.4)** Bảng tra là tấm trượt từ dưới lên. KHI bảng tra mở, THÌ ứng dụng PHẢI cuộn bài sao cho câu đang tra nằm ngay trên mép bảng tra. Người dùng PHẢI đóng được bảng tra bằng một chạm ra ngoài hoặc một lần vuốt.
- **YC-2.10 (0.4)** KHI mở một bài ở chế độ đọc, dù là bài mới hay bài mở lại từ lịch sử, THÌ ứng dụng PHẢI tô các mục đã có trong sổ từ, kể cả khi chúng xuất hiện ở dạng biến đổi (đã lưu run thì gặp ran cũng được tô). Với cụm từ, ứng dụng PHẢI tô khi các từ của cụm đứng liền nhau, kể cả khi từ đầu cụm ở dạng chia (rolled out); ứng dụng không cần tô cụm bị tách (roll it out). Bản 0 dùng một kiểu tô duy nhất; kiểu tô PHẢI kết hợp màu với gạch chân, không chỉ dựa vào màu. Việc tô PHẢI không hiện nghĩa; người dùng phải chạm vào mới thấy nghĩa, để có cơ hội tự nhớ trước. Ở trang gốc (YC-1.6), Bản 0 không tô.
- **YC-2.11** Ứng dụng PHẢI hiển thị nguồn và giấy phép của dữ liệu từ điển trong mục "Giới thiệu và nguồn dữ liệu".
- **YC-2.12** Mỗi lần tra PHẢI được ghi lại trên máy, kể cả khi người dùng không lưu: từ như xuất hiện, từ gốc, bài nơi tra (hoặc "menu chọn chữ"), thời điểm, và đã lưu hay chưa. Ở Bản 0, lịch sử tra chưa hiển thị cho người dùng; nó là dữ liệu nền cho tính năng tô từ đầy đủ ở Bản 1 (F20). KHI người dùng xóa một bài khỏi lịch sử đọc, THÌ các bản ghi tra gắn với bài đó PHẢI bị xóa theo; các mục đã lưu vẫn giữ (YC-10.8).
- **YC-2.13 (0.4)** Trước khi tra, ứng dụng NÊN chuẩn hóa từ được chạm: bỏ dấu câu dính kèm, tách sở hữu cách ('s) và dạng viết tắt (don't, it's), đưa về chữ thường. KHI từ có khả năng là tên riêng và không có trong từ điển, THÌ bảng tra NÊN ghi "có thể là tên riêng" và gợi ý dịch câu.

### YC-3. Dịch câu (F2)

**Câu chuyện người dùng:** Là người đang đọc, khi hiểu từng từ mà vẫn không hiểu câu, tôi muốn dịch nhanh câu đó sang tiếng Việt ngay tại chỗ.

**Tiêu chí chấp nhận:**

- **YC-3.1 (0.4)** KHI người dùng bấm "Dịch câu" trong bảng tra, THÌ ứng dụng PHẢI dịch câu chứa từ đang tra sang tiếng Việt bằng ML Kit trên máy, và hiển thị bản dịch trong bảng tra, bên dưới phần nghĩa. Ứng dụng PHẢI không chèn bản dịch vào nội dung bài. Dịch câu chỉ mở được qua nút này (bỏ cử chỉ chạm giữ của bản 0.3).
- **YC-3.2** Ứng dụng PHẢI dịch từng câu theo yêu cầu, không tự dịch cả bài.
- **YC-3.3 (0.4)** KHI máy chưa có mô hình dịch Anh–Việt và đang kết nối Wi-Fi, THÌ ứng dụng PHẢI tự tải mô hình ở chế độ nền, không hỏi. KHI người dùng bấm "Dịch câu" mà mô hình chưa có và máy đang dùng dữ liệu di động, THÌ ứng dụng PHẢI hỏi trước khi tải, cho biết dung lượng khoảng 30 MB, và cho chọn "Để sau". Trong lúc tải, ứng dụng PHẢI hiển thị tiến trình.
- **YC-3.4** KHI chưa có mô hình dịch và máy mất mạng, THÌ ứng dụng PHẢI báo rõ chưa dịch được và cách khắc phục; tra từ và lưu PHẢI vẫn hoạt động.
- **YC-3.5** KHI dịch thất bại vì lý do khác, THÌ ứng dụng PHẢI báo lỗi ngắn gọn và không làm treo bài đang đọc.
- **YC-3.6** Trong Bản 0, ứng dụng PHẢI không gửi câu ra khỏi máy để dịch.
- **YC-3.7** Ứng dụng PHẢI tuân thủ hướng dẫn sử dụng của ML Kit, gồm yêu cầu ghi nguồn khi hiển thị bản dịch.
- **YC-3.8** Ứng dụng NÊN giải phóng mô hình dịch khỏi bộ nhớ khi người dùng rời màn hình đọc.

### YC-4. Lưu từ kèm câu gốc (F3)

**Câu chuyện người dùng:** Là người đang đọc, khi gặp một từ đáng nhớ tôi muốn lưu nó cùng câu vừa đọc chỉ bằng một chạm, để ôn lại sau.

**Tiêu chí chấp nhận:**

- **YC-4.1** KHI người dùng bấm "Lưu" trong bảng tra, THÌ ứng dụng PHẢI lưu ngay, không mở thêm màn hình nào.
- **YC-4.2 (0.4)** Mỗi lần lưu PHẢI ghi lại: từ như xuất hiện trong bài, từ gốc hoặc cụm từ, nghĩa đã chọn (kèm mã của nghĩa đó trong gói từ điển), câu gốc, tiêu đề và link bài, thời điểm lưu.
- **YC-4.3 (0.4)** Ứng dụng PHẢI tự xác định câu gốc chứa từ khi lưu. Người dùng PHẢI chỉnh được phạm vi câu (mở rộng hoặc thu hẹp) sau khi lưu, tại Chi tiết mục từ trong Sổ từ (VB-03). Bảng tra không có thao tác chỉnh câu.
- **YC-4.4** KHI người dùng lưu một dạng khác của từ gốc đã có (đã lưu run, nay lưu ran), THÌ ứng dụng PHẢI không tạo mục mới mà thêm câu gốc mới vào mục đã có.
- **YC-4.5** KHI người dùng lưu lại đúng câu gốc đã có của cùng một từ, THÌ ứng dụng PHẢI không tạo bản trùng.
- **YC-4.6** Người dùng PHẢI bỏ lưu được ngay trong bảng tra (nút "Đã lưu" chạm lần nữa là bỏ lưu), và xóa được một câu gốc hoặc cả mục trong sổ từ.
- **YC-4.7** Lưu PHẢI hoạt động khi mất mạng.
- **YC-4.8 (0.4)** KHI lưu từ menu chọn chữ (YC-1.12) mà đoạn được chọn chỉ có một từ, THÌ mục được lưu không có câu gốc, và thẻ ôn của mục đó PHẢI dùng ví dụ trong từ điển (nếu có). KHI câu gốc không có tiêu đề và link bài (lưu từ menu chọn chữ), THÌ nơi hiển thị nguồn PHẢI ghi "Tra từ ứng dụng khác" và ẩn link.
- **YC-4.9 (0.4)** Cụm từ có trong gói từ điển PHẢI lưu được như một mục riêng, theo cùng quy tắc với từ.
- **YC-4.10 (0.4)** Mỗi mục đã lưu ứng với đúng một từ gốc hoặc một cụm từ. Một từ gốc có nhiều từ loại (ví dụ record là danh từ và động từ) vẫn là một mục. Hai từ gốc khác nhau có cùng một dạng (saw của see và saw là cái cưa) là hai mục. Mỗi câu gốc giữ nghĩa đã chọn của riêng nó.
- **YC-4.11 (0.4)** Ngay sau khi lưu, bảng tra PHẢI cho biết khi nào mục được ôn lần đầu (ví dụ "Sẽ gặp lại từ ngày mai", **(0.7)** theo cách gọi "Gặp lại"), và từ vừa lưu PHẢI được tô ngay trong bài.

### YC-5. Ôn tập hằng ngày (F4)

**Câu chuyện người dùng:** Là người học, mỗi ngày tôi muốn ôn khoảng 5 phút những từ sắp quên, bằng chính câu tôi đã đọc.

**Tiêu chí chấp nhận:**

- **YC-5.1** Mỗi mục đã lưu PHẢI có đúng một lịch ôn, dùng chung cho mọi kiểu thẻ.
- **YC-5.2** KHI người dùng mở "Gặp lại", THÌ ứng dụng PHẢI đưa ra các mục đến hạn, ưu tiên mục quá hạn lâu nhất. **(0.7)** KHI lượt có từ 2 thẻ trở lên, THÌ thẻ cuối cùng của lượt PHẢI là mục đang ở bậc cao nhất trên thang khoảng cách (mục nhớ chắc nhất), để lượt kết thúc bằng một lần nhớ.
- **YC-5.3** Thẻ theo câu là kiểu mặc định. Mặt trước PHẢI là câu gốc, với từ cần nhớ được làm nổi bật. Mặt sau PHẢI có nghĩa đã chọn, IPA, nút phát âm, dạng từ, nút dịch câu và link về bài gốc (theo YC-4.8 khi không có nguồn). **(0.7)** Mặt trước PHẢI ghi tên bài và thời điểm lưu theo kiểu tương đối ("6 ngày trước"), và một dòng nhắc: "Nghĩ thử nghĩa trước khi lật. Đoán sai cũng giúp nhớ lâu hơn."
- **YC-5.4** Thẻ theo từ: mặt trước PHẢI là từ và nút phát âm; mặt sau PHẢI có nghĩa và câu gốc.
- **YC-5.5 (0.4)** Người dùng PHẢI chuyển được giữa hai kiểu thẻ, qua menu của màn ôn, không qua nút trên từng thẻ. Một mục PHẢI không xuất hiện hai lần trong cùng một phiên, trừ khi được chấm "Chưa nhớ" (YC-5.7).
- **YC-5.6** KHI một mục có nhiều câu gốc, THÌ thẻ theo câu NÊN lần lượt dùng các câu khác nhau qua các lần ôn.
- **YC-5.7 (0.4)** Sau khi lật thẻ, người dùng PHẢI chọn "Nhớ" hoặc "Chưa nhớ"; hai nút có trọng lượng thị giác ngang nhau và "Chưa nhớ" không dùng màu đỏ. Lịch ôn theo thang cố định:
  - Lần ôn đầu tiên là ngày hôm sau ngày lưu.
  - Mỗi lần "Nhớ", khoảng cách tăng theo thang 1, 3, 7, 14, 30 ngày; sau 30 ngày, mỗi lần "Nhớ" nhân đôi khoảng cách.
  - KHI chọn "Chưa nhớ", THÌ mục PHẢI xuất hiện lại trong cùng phiên, và khoảng cách đến lần ôn sau quay về 1 ngày.
  - Mọi lần chấm PHẢI được ghi vào lịch sử chấm thẻ, để có thể chuyển sang thuật toán khác ở Bản 1 mà không mất dữ liệu.
- **YC-5.8** Một phiên PHẢI có tối đa 20 thẻ (đề xuất), để xong trong khoảng 5 phút. Mỗi ngày, ứng dụng đưa tối đa 10 mục mới vào ôn lần đầu (đề xuất).
- **YC-5.9** KHI người dùng bỏ lỡ nhiều ngày, THÌ ứng dụng PHẢI không dồn toàn bộ thẻ quá hạn vào một phiên mà vẫn giữ giới hạn ở YC-5.8. **(0.7)** KHI người dùng mở ứng dụng sau từ 3 ngày không mở trở lên, THÌ lượt Gặp lại đầu tiên PHẢI có tối đa 10 thẻ (đề xuất); các lượt sau trong ngày theo giới hạn thường. Ứng dụng PHẢI không nhắc số ngày đã vắng (YC-8.10).
- **YC-5.10** KHI không có thẻ đến hạn, THÌ ứng dụng PHẢI báo rõ và gợi ý mở bài để đọc.
- **YC-5.11** Ôn tập PHẢI hoạt động khi mất mạng.
- **YC-5.12 (0.4)** Khi kết thúc phiên, ứng dụng PHẢI cho biết số thẻ đã ôn và số thẻ đã nhớ. KHI vẫn còn thẻ đến hạn, THÌ ứng dụng PHẢI cho bắt đầu thêm một phiên bằng một nút phụ; nút chính vẫn là kết thúc hoặc đọc tiếp bài đang dở. **(0.7)** Tiêu đề màn kết thúc PHẢI gộp hai con số thành một câu ("Bạn nhớ 4 trên 5 từ"). Ứng dụng NÊN nêu một mục đã nhớ liên tiếp nhiều lần nhất ("negotiate đã nhớ 3 lần liền"). Các mục của lượt hiện thành viên chữ: mục đã nhớ có dấu tô, mục chưa nhớ ghi "gặp lại ngày mai". Ứng dụng PHẢI không dùng điểm, huy hiệu hay hiệu ứng ăn mừng.
- **YC-5.13 (0.4)** Sau mỗi lần chấm, ứng dụng PHẢI hiện nút "Hoàn tác" trong vài giây. KHI người dùng bấm Hoàn tác, THÌ lần chấm đó PHẢI bị hủy hoàn toàn, lịch ôn trở về như trước, và thẻ hiện lại để chấm lại.
- **YC-5.14 (0.4)** Con số trên khối "Gặp lại" PHẢI là số thẻ của phiên sắp mở (tối đa 20), không phải tổng số thẻ tồn. Trong phiên, chỉ báo tiến độ PHẢI là số thẻ còn lại, tính cả thẻ xuất hiện lại do "Chưa nhớ". **(0.7)** Giao diện gọi thẻ là "từ": khối trên Hôm nay ghi "Gặp lại 5 từ", trong lượt ghi "Còn 8 từ".
- **YC-5.15 (0.4)** KHI người dùng thoát giữa phiên, THÌ ứng dụng PHẢI thoát ngay, không hỏi xác nhận, và giữ kết quả các thẻ đã chấm.
- **YC-5.16 (0.4)** Bản 0 không hiện huy hiệu số thẻ trên biểu tượng ứng dụng.

### YC-6. Quyền riêng tư, xin đồng ý và xuất dữ liệu (F8)

**Câu chuyện người dùng:** Là người dùng, tôi muốn biết rõ dữ liệu nào rời khỏi máy và tự quyết định có cho phép hay không.

**Tiêu chí chấp nhận:**

- **YC-6.1** Lần mở đầu tiên, ứng dụng PHẢI giải thích ngắn gọn: dữ liệu học tập chỉ lưu trên máy; ứng dụng muốn gửi sự kiện sử dụng (liệt kê các loại ở YC-9) không kèm nội dung. Sau đó ứng dụng PHẢI xin đồng ý rõ ràng; nút đồng ý và nút từ chối PHẢI có cùng kiểu và cùng kích thước. **(1.0)** Cùng một sự đồng ý áp dụng cho báo cáo lỗi (Sentry): chưa đồng ý hoặc đã rút đồng ý thì không gửi báo cáo lỗi (#87).
- **YC-6.2** KHI người dùng từ chối, THÌ ứng dụng PHẢI không gửi bất kỳ sự kiện nào, và mọi tính năng khác PHẢI vẫn dùng được.
- **YC-6.3** Ứng dụng PHẢI lưu lại lựa chọn đồng ý, kèm thời điểm và phiên bản chính sách, để kiểm chứng được (theo Luật Bảo vệ dữ liệu cá nhân 2025).
- **YC-6.4** Người dùng PHẢI rút lại được sự đồng ý trong Cài đặt. KHI rút lại, THÌ ứng dụng PHẢI dừng gửi ngay và xóa các sự kiện chưa gửi.
- **YC-6.5 (0.4)** Người dùng PHẢI xóa được toàn bộ dữ liệu trên máy (sổ từ, lịch ôn, lịch sử đọc, lịch sử tra, bài lưu tạm) trong Cài đặt, qua xác nhận hai bước, không có Hoàn tác. Sau khi xóa, ứng dụng NÊN trở về trạng thái như mới cài nhưng giữ lựa chọn đồng ý, và bài mẫu quay lại với trạng thái "Đang đọc" (hiện ở thẻ Đọc tiếp, YC-8.9). **(1.0)** Ứng dụng PHẢI tạo mã cài đặt ngẫu nhiên mới, để sự kiện sau khi xóa không nối với sự kiện trước (#88).
- **YC-6.6** Chính sách quyền riêng tư PHẢI mở được từ trong ứng dụng.
- **YC-6.7** Ứng dụng PHẢI không gửi nội dung bài, câu, từ đã lưu hay link ra khỏi máy dưới bất kỳ hình thức nào, kể cả trong báo cáo lỗi.
- **YC-6.8** Ứng dụng PHẢI khai báo đúng dữ liệu thu thập trên App Store (nhãn quyền riêng tư) và Google Play (mục an toàn dữ liệu).
- **YC-6.9** Ứng dụng PHẢI cho người dùng biết trước rằng dữ liệu có thể mất khi đổi máy hoặc cài lại, vì Bản 0 chưa có đồng bộ, và chỉ cho họ cách xuất sổ từ (YC-6.10).
- **YC-6.10 (0.4)** Người dùng PHẢI xuất được toàn bộ sổ từ ra một tệp CSV từ Cài đặt, qua bảng chia sẻ của hệ điều hành. Mỗi dòng là một câu gốc, gồm: từ gốc hoặc cụm từ, từ như xuất hiện, nghĩa đã chọn, câu gốc, tiêu đề bài, link bài, ngày lưu. Tệp PHẢI dùng mã hóa UTF-8 có BOM để Excel hiển thị đúng tiếng Việt. Việc xuất PHẢI diễn ra hoàn toàn trên máy. Bản 0 không có chức năng nhập lại.
- **YC-6.11 (0.4)** KHI phiên bản chính sách mới thay đổi loại dữ liệu được thu thập, THÌ ứng dụng NÊN xin đồng ý lại bằng màn đồng ý rút gọn. KHI chỉ sửa câu chữ, ứng dụng không cần hỏi lại.

### YC-7. Bắt đầu sử dụng

**Câu chuyện người dùng:** Là người mới cài, tôi muốn thử được tính năng chính trong vài phút, không phải đọc hướng dẫn dài.

**Tiêu chí chấp nhận:**

- **YC-7.1 (0.4)** Lần mở đầu tiên có đúng 2 màn: (1) giới thiệu ngắn và xin đồng ý (YC-6.1); (2) hướng dẫn mở bài bằng nút Chia sẻ, có nút "Bỏ qua". Sau đó ứng dụng mở bài mẫu.
- **YC-7.2 (0.4)** Bắt đầu sử dụng PHẢI không hỏi về việc tải mô hình dịch; mô hình tải nền theo YC-3.3.
- **YC-7.3** Ứng dụng PHẢI hướng dẫn cách mở bài bằng nút Chia sẻ, có minh họa riêng cho Android và iOS. Màn hướng dẫn NÊN có lối "Không thấy ứng dụng trong danh sách?" chỉ cách bật ứng dụng trong bảng Chia sẻ (iOS) hoặc menu chọn chữ (Android).
- **YC-7.4 (0.4)** Ứng dụng PHẢI mở bài mẫu (YC-1.13) và hiện một gợi ý tại chỗ mời người dùng chạm một từ rồi lưu. Gợi ý chỉ hiện một lần và tắt khi người dùng chạm vào bất kỳ đâu.
- **YC-7.5** Người dùng PHẢI vào được màn hình chính trong không quá 2 phút kể từ lần mở đầu tiên (đề xuất).
- **YC-7.6 (0.4)** KHI lần đầu mở ứng dụng là qua nút Chia sẻ (Android), THÌ ứng dụng PHẢI chỉ hiện màn giới thiệu và đồng ý, rồi mở thẳng bài được chia sẻ; bỏ qua màn hướng dẫn.
- **YC-7.7 (0.4)** KHI người dùng thoát giữa chừng, THÌ lần mở sau ứng dụng PHẢI không hỏi lại lựa chọn đồng ý đã có.

### YC-8. Điều hướng, màn hình chính và sổ từ

**Câu chuyện người dùng:** Là người dùng, mỗi khi mở ứng dụng tôi muốn đọc tiếp ngay bài đang dở, và được mời gặp lại vài từ cũ, chứ không phải thấy một danh sách việc còn nợ. **(0.7)**

**Tiêu chí chấp nhận:**

- **YC-8.0 (0.4)** Điều hướng chính là thanh dưới với ba mục: Hôm nay, Sổ từ, Lịch sử. Cài đặt mở từ màn Hôm nay. Màn đọc và phiên ôn là chế độ toàn màn hình, ẩn thanh dưới.
- **YC-8.1 (0.7)** Màn hình chính (Hôm nay) PHẢI có, theo thứ tự từ trên xuống:
  1. **Thẻ Đọc tiếp** (YC-8.9), khi có bài thỏa điều kiện. Nút "Đọc tiếp" là hành động chính duy nhất trên màn (nền màu nhấn).
  2. **Khối "Gặp lại"**, khi có thẻ đến hạn: tiêu đề "Gặp lại N từ" (N theo YC-5.14), thời lượng ước tính, tối đa 3 từ của lượt hiện bằng dấu tô và không kèm nghĩa, dòng "từ K bài bạn đã đọc" kèm ô chữ cái các bài, nút viền "Bắt đầu". Khối có khung viền, không nền màu, để là lời mời chứ không phải việc chính. Khi không có thẻ đến hạn, khối thu thành một dòng: "Hôm nay chưa có từ nào cần gặp lại."
  3. Hôm nay PHẢI không có danh sách bài đang đọc. Các bài khác nằm ở Lịch sử.

  Lối mở bài bằng link PHẢI theo cài đặt "Mở bài nhanh" (YC-8.6):
  - **Mặc định, nút nổi:** nút "+" ở góc dưới bên phải của cả ba tab (Hôm nay, Sổ từ, Lịch sử). Chạm vào mở tấm trượt "Mở bài" gồm: ô dán link, gợi ý link trong bộ nhớ tạm (YC-1.4), một dòng hướng dẫn nút Chia sẻ, lối mở bài mẫu. Nút nổi PHẢI có nhãn cho trình đọc màn hình ("Mở bài mới") và PHẢI dịch lên khi thanh thông báo có Hoàn tác xuất hiện.
  - **(0.5) Nút nổi có chữ cho người mới:** KHI người dùng chưa từng tự mở một bài (ngoài bài mẫu), THÌ nút nổi PHẢI hiện dạng có chữ "+ Mở bài"; sau lần mở bài đầu tiên bằng bất kỳ cách nào (Chia sẻ, dán link, nút nổi), nút PHẢI thu về dạng chỉ có dấu "+".
  - **Tùy chọn, ô dán link:** ô dán link nằm trên màn Hôm nay, dưới thẻ Đọc tiếp và khối Gặp lại **(0.7)**; KHI không có thẻ Đọc tiếp và không có thẻ đến hạn thì ô dán link đứng đầu; không có nút nổi.
  - KHI không có thẻ đến hạn hoặc người dùng mới, THÌ Hôm nay PHẢI hiện một dòng hướng dẫn cách mở bài phù hợp với cài đặt đang chọn.
- **YC-8.6 (0.5)** Cài đặt PHẢI có mục "Mở bài nhanh" với hai lựa chọn "Nút nổi +" (mặc định) và "Ô dán link trên Hôm nay". Thay đổi PHẢI có hiệu lực ngay, không cần khởi động lại.
- **YC-8.2 (0.7)** KHI người dùng chạm "Đọc tiếp" hoặc chạm vào thẻ Đọc tiếp, THÌ ứng dụng PHẢI mở lại đúng vị trí đọc (YC-1.8).
- **YC-8.3 (0.6)** Sổ từ PHẢI liệt kê các mục đã lưu, hiển thị tổng số mục, và tìm kiếm được theo từ. Người dùng PHẢI chọn được cách sắp xếp:
  - **"Mới nhất"** (mặc định): mục mới lưu đứng trước, nhóm nhẹ theo thời điểm lưu (Hôm nay, Tuần này, Trước đó). Tiêu đề nhóm là chữ nhỏ, không màu, không số đếm.
  - **"A–Z"**: theo thứ tự chữ cái, không nhóm.
  - Ứng dụng NÊN nhớ lựa chọn sắp xếp gần nhất. Mỗi dòng PHẢI không hiện trạng thái ôn của mục (YC-8.7).
- **YC-8.4 (0.4)** KHI người dùng chạm một mục trong sổ từ, THÌ ứng dụng PHẢI hiện nghĩa, các câu gốc kèm nghĩa đã chọn và link bài của từng câu. Màn này là nơi sửa phạm vi câu gốc (YC-4.3) và xóa câu hoặc mục. Màn này NÊN cho biết lần ôn tiếp theo của mục. **(0.6)** Lần ôn tới PHẢI được nói bằng lời trung tính, ví dụ "Gặp lại sau 2 ngày"; khi mục đã đến hạn, ghi "Có trong lượt Gặp lại hôm nay" **(0.7: đổi chữ theo #67)**. **(1.0)** Đây là con số học tập duy nhất của màn; màn PHẢI không hiện số lần đã nhớ (#82). Số câu gốc được phép vì là số lượng nội dung.
- **YC-8.7 (0.6) Không tạo cảm giác tồn đọng:** ở mọi màn, ứng dụng PHẢI không dùng chữ "quá hạn", không hiện số ngày trễ và không hiện tổng số thẻ tồn. Thông tin về lịch ôn chỉ xuất hiện ở ba chỗ: Hôm nay (số thẻ của phiên, YC-5.14), trong phiên ôn (số thẻ còn lại) và Chi tiết mục từ (YC-8.4). Sổ từ và Lịch sử PHẢI không hiện nhãn đến hạn hay số bài chưa đọc xong.
  - **(0.7) Không cắt ngang khi đọc:** khi người dùng đang ở màn đọc, ứng dụng PHẢI không hiện thông báo, câu hỏi, lời chúc hay gợi ý ôn nào ngoài những gì người dùng tự mở (bảng tra, hiển thị). Mọi phản hồi về bài dồn về khối Xong bài ở cuối bài (YC-10.12).
  - **(0.7) Lời văn:** ứng dụng PHẢI không dùng câu gây cảm giác có lỗi hay tiếc nuối ("bạn đã bỏ lỡ", "đừng để mất chuỗi", "còn nợ"). Một màn có nhiều nhất một con số về tiến độ hay số lượng học tập.
- **YC-8.8 (0.7) Quay lại bài vừa đọc:** KHI người dùng rời màn đọc (chuyển ứng dụng, khóa máy, hoặc hệ điều hành tắt ứng dụng) và mở lại ứng dụng trong vòng 30 phút (đề xuất), THÌ ứng dụng PHẢI mở thẳng bài đó ở đúng vị trí đọc, không qua Hôm nay. Quá 30 phút, ứng dụng mở Hôm nay như thường. Quy tắc này không áp dụng khi người dùng tự thoát bài bằng nút quay lại.
- **YC-8.9 (0.7) Thẻ Đọc tiếp:**
  - Thẻ chứa đúng một bài: bài có trạng thái "Đang đọc" và được đọc gần nhất, trong vòng 7 ngày (đề xuất), chưa bị người dùng bỏ khỏi thẻ.
  - Thẻ gồm: nhãn "Đọc tiếp", ô chữ cái của nguồn, tiêu đề, tên nguồn, câu tại vị trí đọc kèm nhãn nhỏ "Bạn dừng ở đây", vạch tiến độ mảnh không kèm số, nút "Đọc tiếp". KHI bài chưa được đọc (bài mẫu sau khi bỏ qua hướng dẫn, bài vừa thêm từ iOS), THÌ thẻ hiện câu đầu bài và nút ghi "Bắt đầu đọc".
  - Menu ⋯ trên thẻ PHẢI có "Không đọc tiếp bài này". Chọn xong, bài rời thẻ ngay, trạng thái trong Lịch sử giữ nguyên, thanh thông báo có Hoàn tác (YC-8.5). Thẻ chuyển sang bài thỏa điều kiện kế tiếp, nếu có.
  - Bài quá 7 ngày không mở tự rời thẻ, không có lời nhắc. Mở lại bài đó từ Lịch sử thì bài trở lại thẻ.
  - KHI không có bài nào thỏa điều kiện, THÌ chỗ của thẻ là lời mời mở bài: một dòng hướng dẫn theo cài đặt "Mở bài nhanh" và lối mở bài mẫu.
- **YC-8.10 (0.7) Đón người quay lại:** KHI người dùng mở ứng dụng sau từ 3 ngày không mở trở lên, THÌ dòng ngày trên Hôm nay PHẢI kèm lời chào "Chào bạn quay lại", và lượt Gặp lại đầu tiên theo YC-5.9. Ứng dụng PHẢI không nói đã vắng bao lâu.
- **YC-8.5 (0.4)** Các thao tác xóa một câu gốc, một mục hoặc một bài khỏi lịch sử PHẢI thực hiện ngay và cho Hoàn tác qua thanh thông báo trong vài giây; không dùng hộp thoại xác nhận. Chỉ xóa toàn bộ dữ liệu dùng xác nhận hai bước (YC-6.5).

### YC-9. Sự kiện sử dụng

**Câu chuyện người dùng:** Là người sáng lập, tôi muốn đo được các chỉ số của Cổng 2 mà không thu thập nội dung của người dùng.

**Tiêu chí chấp nhận:**

- **YC-9.1** Ứng dụng PHẢI chỉ gửi sự kiện khi người dùng đã đồng ý (YC-6). **(1.0)** `first_open` được ghi trên máy khi mở lần đầu và chỉ gửi nếu người dùng chọn Đồng ý ở OB-01, với thời điểm gốc. Báo cáo lỗi theo cùng quy tắc (#87).
- **YC-9.2** Mỗi sự kiện PHẢI chỉ gồm: tên sự kiện, thời điểm, mã cài đặt ngẫu nhiên (không gắn danh tính), nền tảng, phiên bản ứng dụng, và các thuộc tính trong bảng dưới. Sự kiện PHẢI không chứa nội dung bài, câu, từ hay link. **(1.0)** Đặc tả đầy đủ (giá trị được phép, màn, thao tác, khi nào không gửi) nằm trong `events.json` và trang Bảng sự kiện; ứng dụng PHẢI bỏ mọi sự kiện hay giá trị không có trong đặc tả (#81).
- **YC-9.3** KHI máy mất mạng, THÌ sự kiện PHẢI được giữ lại trên máy và gửi khi có mạng.
- **YC-9.4** Từ các sự kiện, PHẢI tính được: tỷ lệ kích hoạt, tỷ lệ ôn hôm sau, giữ chân tuần 4, số phiên ôn mỗi tuần, tỷ lệ mở bài thành công ở chế độ đọc, tỷ lệ tra từ không có trong từ điển, tỷ lệ bài được mở lại để đọc tiếp, tỷ lệ bài được đọc xong, tỷ lệ lần tra rơi vào từ đang được tô (người dùng chưa nhớ từ đã lưu). **(0.7)** Tỷ lệ phiên ôn theo nơi bắt đầu, để biết việc đặt Gặp lại dưới Đọc tiếp có làm giảm số phiên ôn mỗi tuần hay không. **(1.0)** Công thức M1–M11 ở trang Bảng sự kiện là cách tính chuẩn (#88): ngày tính theo giờ Việt Nam (UTC+7); giữ chân tuần 4 là có ít nhất một sự kiện trong ngày 22–28 sau `first_open`; tỷ lệ mở bài thành công chỉ tính trên bài đã mở (mở thất bại không đo ở Bản 0).
- **YC-9.5 (0.4)** Dịch vụ phân tích (PostHog) và báo lỗi (Sentry) PHẢI được cấu hình để chỉ gửi các sự kiện trong bảng dưới: tắt tự thu thập thao tác, màn hình, thông tin thiết bị ngoài nền tảng và phiên bản. Báo cáo lỗi PHẢI được lọc để không chứa chữ của bài, câu, từ hay link (YC-6.7). **(1.0)** Dự án PostHog PHẢI bật "Discard client IP data" và tắt làm giàu GeoIP.

| Sự kiện | Khi nào | Thuộc tính được phép |
|---|---|---|
| `first_open` | Lần mở đầu tiên | Không có |
| `consent_changed` | Đồng ý ở OB-01 hoặc bật lại ở ST-02. **(1.0)** Rút đồng ý: không gửi gì (#85) | Trạng thái: đồng ý |
| `article_opened` | Nội dung bài đã hiện | Cách mở (chia sẻ, dán link, bài mẫu, **(0.7)** thẻ Đọc tiếp, tự mở lại theo YC-8.8, lịch sử, **(1.0)** Chi tiết mục từ, màn kết thúc Gặp lại); cách hiển thị (chế độ đọc, trang gốc); **(1.0)** lần mở thứ mấy (1, 2, từ 3). Lần đầu ghi bài vào ứng dụng bằng cách nào; lần sau ghi người dùng chạm ở đâu (#86) |
| `continue_dismissed` **(0.7)** | Chọn "Không đọc tiếp bài này" và thanh Hoàn tác hết thời gian mà không bị bấm **(1.0)** | Tiến độ bài theo nấc 10% |
| `article_finished` | Bài chuyển sang "Đã đọc xong" | Cách hiển thị; tự đánh dấu hay đọc tới cuối |
| `word_looked_up` | Mở bảng tra | Có trong từ điển hay không; nơi tra (trong bài, menu chọn chữ); từ đó có đang được tô hay không; **(0.4)** từ hay cụm từ |
| `sentence_translated` | Dịch một câu | Thành công hay lỗi; loại lỗi **(1.0)**: chưa có bộ dịch và mất mạng, dịch lỗi, tải bộ dịch lỗi |
| `item_saved` | Lưu một mục hoặc thêm câu gốc | Mục mới hay thêm câu; **(0.4)** từ hay cụm từ; nghĩa đã chọn là nghĩa mặc định hay đã đổi |
| `review_started` | Bắt đầu phiên ôn | Số thẻ của phiên; **(0.7)** nơi bắt đầu (Hôm nay, Xong bài, kết thúc lượt trước); có phải lượt đầu sau khi vắng từ 3 ngày |
| `card_answered` | Chấm một thẻ | Kiểu thẻ; nhớ hay chưa nhớ |
| `card_undone` **(0.4)** | Hoàn tác một lần chấm | Kiểu thẻ |
| `review_completed` | Hoàn thành phiên ôn | Số thẻ đã ôn; số thẻ nhớ. **(1.0)** Đếm theo từ khác nhau; "nhớ" là lần chấm đầu là Nhớ, khớp tiêu đề "Bạn nhớ X trên Y từ" |
| `audio_played` | Phát âm một từ | Nguồn âm thanh (gói âm thanh, giọng trên máy) |
| `vocab_exported` **(0.4)** | Xuất sổ từ | Không có |

### YC-10. Lịch sử đọc và tiến độ đọc (F14, mở rộng)

**Câu chuyện người dùng:** Là người đọc, tôi muốn xem lại các bài đã đọc và biết mỗi bài đang đọc tới đâu, để đọc tiếp đúng chỗ hoặc tìm lại bài cũ.

**Tiêu chí chấp nhận:**

- **YC-10.1** KHI người dùng mở một bài (qua nút Chia sẻ, dán link hoặc bài mẫu), THÌ ứng dụng PHẢI ghi bài đó vào lịch sử đọc trên máy, gồm: tiêu đề, tên nguồn, link, thời điểm mở lần đầu, thời điểm đọc gần nhất, tiến độ đọc, trạng thái và số mục đã lưu từ bài.
- **YC-10.2** Ở chế độ đọc, tiến độ PHẢI tính theo vị trí xa nhất người dùng đã đọc tới, hiển thị bằng phần trăm và thanh tiến độ. Ở trang gốc, tiến độ PHẢI tính theo vị trí cuộn và được ghi rõ là ước lượng. **(0.7)** Phần trăm chỉ hiển thị ở Lịch sử và Chi tiết bài. Màn đọc và thẻ Đọc tiếp chỉ có vạch tiến độ mảnh, không kèm số; ứng dụng PHẢI không hiện số chữ hay số phút đã đọc ở bất kỳ đâu.
- **YC-10.3** Bài có trạng thái "Đang đọc" cho tới khi người dùng đọc tới cuối bài (từ 90% trở lên, đề xuất) hoặc tự đánh dấu "Đã đọc xong". Người dùng PHẢI chuyển được một bài đã đọc xong về lại "Đang đọc".
- **YC-10.4** KHI người dùng mở một link đã có trong lịch sử (dán lại hoặc chia sẻ lại), THÌ ứng dụng PHẢI không tạo bản ghi mới mà mở lại đúng vị trí đọc. Hai link được coi là cùng một bài khi giống nhau sau khi bỏ các tham số theo dõi (ví dụ `utm_*`). **(0.4)** Ứng dụng NÊN dùng link chuẩn mà trang khai báo (canonical) khi có.
- **YC-10.5** Màn hình Lịch sử PHẢI liệt kê các bài theo thời điểm đọc gần nhất, lọc được theo "Đang đọc" và "Đã đọc xong", và tìm được theo tiêu đề hoặc tên nguồn. **(0.6)** Mặc định hiển thị "Tất cả", nhóm nhẹ theo thời điểm đọc gần nhất; các bộ lọc PHẢI không kèm số lượng (YC-8.7).
- **YC-10.6** KHI người dùng chạm một bài trong lịch sử, THÌ ứng dụng PHẢI mở lại đúng vị trí đọc. KHI nội dung lưu tạm của bài đã bị xóa (vượt giới hạn ở YC-1.10), THÌ ứng dụng PHẢI tải lại bài từ link khi có mạng; khi mất mạng, ứng dụng PHẢI báo rõ.
- **YC-10.7** Từ một bài trong lịch sử, người dùng PHẢI xem được danh sách các mục đã lưu từ bài đó.
- **YC-10.8** Người dùng PHẢI xóa được một bài khỏi lịch sử hoặc xóa toàn bộ lịch sử. Xóa lịch sử PHẢI không xóa các mục đã lưu; câu gốc vẫn giữ tiêu đề và link bài. **(1.0)** Xóa toàn bộ lịch sử nằm ở menu ⋯ trên thanh tiêu đề của Lịch sử, thực hiện ngay và cho Hoàn tác như YC-8.5 (#84). Thẻ Đọc tiếp trống theo; bài mẫu không tự quay lại.
- **YC-10.9** Tiến độ đọc PHẢI được lưu liên tục trong lúc đọc; KHI ứng dụng bị đóng đột ngột, THÌ vị trí đọc mất đi PHẢI không quá vài giây đọc gần nhất.
- **YC-10.10** Lịch sử PHẢI giữ ít nhất 500 bài gần nhất (đề xuất), chỉ lưu trên máy, và hoạt động khi mất mạng.
- **YC-10.11** Dữ liệu lịch sử và tiến độ PHẢI được tổ chức để đồng bộ được ở Bản 2 (F16, đọc tiếp giữa máy tính và điện thoại).
- **YC-10.12 (0.7) Xong bài:** ở chế độ đọc, ngay sau đoạn cuối của bài, ứng dụng PHẢI hiện khối "Xong bài" nằm trong dòng chảy của bài (không bật lên che bài), gồm:
  - Các mục đã lưu từ trước khi mở bài này mà xuất hiện trong bài (là những từ đang được tô), dạng viên chữ có dấu tô: "Trong bài này bạn gặp lại N từ đã lưu". Không có mục nào thì bỏ dòng này.
  - Các mục mới lưu trong lần đọc này: "Lưu thêm N từ mới: …". Không có thì bỏ dòng này.
  - Nút chính "Gặp lại N từ" khi có thẻ đến hạn (bắt đầu phiên ôn, YC-9 ghi nơi bắt đầu là Xong bài); nút phụ "Mở bài mới". Không có thẻ đến hạn thì nút chính là "Mở bài mới" và nút phụ là "Về Hôm nay".
  - Khối PHẢI không có số chữ, số phút, phần trăm, điểm hay câu hỏi kiểm tra. Bài chuyển sang "Đã đọc xong" theo YC-10.3, không phụ thuộc việc người dùng bấm nút nào.

---

## 5. Yêu cầu dữ liệu

### 5.1. Gói từ điển

- PHẢI cài cùng ứng dụng và dùng được khi mất mạng.
- Mỗi mục từ gốc PHẢI có: IPA giọng Anh–Mỹ, từ loại, một hoặc nhiều nghĩa tiếng Việt, ví dụ (nếu có).
- **(0.4)** Mỗi nghĩa PHẢI có một mã định danh ổn định qua các lần cập nhật gói từ điển, để câu gốc trỏ được tới nghĩa đã chọn (YC-4.2). KHI một nghĩa bị bỏ ở bản cập nhật, THÌ câu gốc PHẢI vẫn giữ được chữ của nghĩa đã lưu.
- PHẢI có bảng dạng từ trỏ về từ gốc: quy tắc chia có quy luật (-s, -ed, -ing, -er, -est, kể cả đổi chính tả) và bảng dạng bất quy tắc.
- **(0.4)** PHẢI có mục cụm từ (cụm động từ, thành ngữ phổ biến) nếu nguồn dữ liệu có, kèm thông tin từ đầu cụm để tô được dạng chia (YC-2.10).
- NÊN đánh dấu từ thuộc danh sách NGSL, để dùng cho F10 ở Bản 1.
- PHẢI chỉ dùng nguồn có giấy phép rõ ràng, và ghi nguồn theo yêu cầu giấy phép (ví dụ CC BY-SA) trong mục "Giới thiệu và nguồn dữ liệu".
- **Trạng thái:** danh sách nguồn cụ thể đang chờ người sáng lập tổng kết (phụ thuộc D1). Nguồn gợi ý ở vòng 24: Wiktionary (bản trích xuất JSON), CMU Pronouncing Dictionary cho IPA giọng Mỹ, Tatoeba cho ví dụ, NGSL. FVDP (GPL) chỉ dùng sau khi luật sư xác nhận.

### 5.2. Gói âm thanh

- Gồm khoảng 10.000 từ gốc thông dụng và các dạng bất quy tắc.
- Sinh một lần bằng giọng neural **Anh–Mỹ** của Azure (0.4), dùng một giọng, ở gói trả theo dùng (không dùng gói miễn phí, để được dùng cho mục đích thương mại).
- PHẢI cài cùng ứng dụng, phát được khi mất mạng.
- Định dạng nén dành cho giọng nói; tổng dung lượng ước tính 20–40 MB.
- Từ ngoài gói dùng giọng đọc có sẵn trên máy.
- PHẢI ghi rõ trong mục "Giới thiệu và nguồn dữ liệu" rằng phát âm dùng giọng tổng hợp.

### 5.3. Dữ liệu người dùng trên máy

Đây là mô tả ở mức khái niệm, không phải thiết kế cơ sở dữ liệu.

| Nhóm dữ liệu | Nội dung chính |
|---|---|
| Lịch sử đọc | Link đã chuẩn hóa, tiêu đề, nguồn, thời điểm mở lần đầu và đọc gần nhất, vị trí đọc, tiến độ, trạng thái |
| Nội dung bài lưu tạm | Phần chữ tách ra ở chế độ đọc, không gồm ảnh; có thể bị xóa khi vượt giới hạn |
| Lịch sử tra | Từ như xuất hiện, từ gốc, bài nơi tra hoặc nguồn tra, thời điểm, đã lưu hay chưa |
| Mục đã lưu | Từ gốc hoặc cụm từ; loại (từ, cụm từ); danh sách câu gốc |
| Câu gốc | Câu, từ như xuất hiện, mã và chữ của nghĩa đã chọn, link và tiêu đề bài (có thể trống), thời điểm lưu |
| Trạng thái ôn | Thời điểm đến hạn tiếp theo, bậc hiện tại trên thang khoảng cách, số lần nhớ và chưa nhớ |
| Lịch sử chấm thẻ | Từng lần chấm: mục, kiểu thẻ, kết quả, thời điểm, đã hoàn tác hay chưa |
| Cài đặt và đồng ý | Lựa chọn đồng ý, thời điểm, phiên bản chính sách, cài đặt hiển thị |
| Hàng đợi sự kiện | Sự kiện chưa gửi |

Mọi bản ghi PHẢI được tổ chức sao cho đồng bộ được ở Bản 2: có định danh duy nhất toàn cục, thời điểm tạo và sửa, và xóa bằng cách đánh dấu (trừ khi người dùng xóa toàn bộ dữ liệu ở YC-6.5).

---

## 6. Yêu cầu phi chức năng

Các chỉ tiêu dưới đây là đề xuất, sẽ chốt sau ba thử nghiệm kỹ thuật.

| Mã | Yêu cầu | Chỉ tiêu (đề xuất) |
|---|---|---|
| NFR-1 | Tốc độ tra từ | Bảng tra hiện trong 200 ms sau khi chạm, trên máy tầm trung |
| NFR-2 | Phát âm | Bắt đầu phát trong 300 ms với từ có trong gói âm thanh |
| NFR-3 | Mở bài | Chế độ đọc hiện trong 3 giây với mạng 4G, bài dưới 5.000 từ |
| NFR-4 | Dịch câu | Có kết quả trong 1 giây khi mô hình dịch đã có trên máy |
| NFR-5 | Hoạt động khi mất mạng | Tra từ, phát âm, lưu, ôn tập, đọc lại phần chữ của bài đã mở, xuất sổ từ |
| NFR-6 | Dung lượng | Bản tải từ cửa hàng dưới 100 MB, gồm gói từ điển và gói âm thanh; mô hình dịch khoảng 30 MB tải riêng |
| NFR-7 | Bộ nhớ | Không bị hệ điều hành đóng khi dịch trên máy có 3 GB RAM; mô hình dịch có thể chiếm 30–150 MB khi nạp |
| NFR-8 | Ổn định | Ít nhất 99% phiên sử dụng không bị treo |
| NFR-9 **(0.4)** | Thiết bị hỗ trợ | **Android 8.0 trở lên, iOS 16 trở lên.** Lý do: thư viện ML Kit dịch trên máy yêu cầu tối thiểu iOS 15.5 và chỉ chạy trên kiến trúc 64-bit; mốc iOS 15 của bản 0.3 không dùng được |
| NFR-10 | Giao diện | Tiếng Việt; theo cỡ chữ của hệ thống; có nền tối (0.4: chuyển từ NÊN sang PHẢI cho màn đọc) |
| NFR-11 | Sẵn sàng đồng bộ | Theo quy tắc ở cuối mục 5.3 |
| NFR-12 | Bảo mật trên máy | Dữ liệu nằm trong vùng lưu trữ riêng của ứng dụng; nhật ký và báo cáo lỗi không chứa nội dung |
| NFR-13 | Tô từ khi mở bài | Thời gian hiện chế độ đọc tăng không quá 300 ms với bài 5.000 từ và sổ từ 5.000 mục |
| NFR-14 **(0.4)** | Định danh ứng dụng | Mã định danh ứng dụng (package name, bundle ID) PHẢI trung tính, không gắn với tên sản phẩm, vì không đổi được sau khi phát hành |
| NFR-15 **(0.8)** | Tương phản và vùng chạm | Mọi cặp chữ, nền đạt từ 4,5:1 (chữ từ 24 px, hoặc từ 18,66 px đậm: từ 3:1); thành phần đồ họa mang nghĩa đạt từ 3:1; đo trên cả ba nền sáng, tối, kem. Mọi thứ chạm được có vùng chạm từ 48 × 48, kể cả khi phần nhìn thấy nhỏ hơn |

---

## 7. Tiêu chí hoàn thành Bản 0

Bản 0 được coi là hoàn thành khi:

1. Mọi tiêu chí PHẢI ở mục 4 đạt trên máy thật Android và iOS.
2. Ba thử nghiệm kỹ thuật đã xong và các chỉ tiêu ở mục 6 đã được chốt.
3. **(0.4)** Luật sư đã xem lại, trước khi phát hành cho nhóm thử, bốn điểm: màn xin đồng ý và chính sách quyền riêng tư; việc gửi dữ liệu phân tích ra nước ngoài; giấy phép các nguồn từ điển (đặc biệt nguồn GPL); việc lưu tạm nội dung bài và câu trích.
4. Đo được đủ các chỉ số ở YC-9.4 từ ít nhất một tuần dùng thử nội bộ.
5. **(0.8)** Đã qua Cổng 1 (thử thủ công ở Giai đoạn 1) **trước khi viết code sản phẩm** (#77). Trước Cổng 1 chỉ làm ba thử nghiệm kỹ thuật (D2) và các bản thử bỏ đi, không dùng lại làm code sản phẩm.

**Liên kết với Cổng 2** (ngưỡng đã chốt ở mục 13 của Product Concept): tỷ lệ kích hoạt ≥ 50% (lưu từ 5 câu trở lên trong 7 ngày đầu), tỷ lệ ôn hôm sau ≥ 40%, giữ chân tuần 4 ≥ 25%, và người dùng hoạt động có từ 3 phiên ôn mỗi tuần trở lên.

---

## 8. Ngoài phạm vi Bản 0

| Nhóm | Nội dung | Khi nào |
|---|---|---|
| Bản 1 | F5 nhắc ôn và chuỗi ngày, F6 mục tiêu cá nhân, F10 tiến độ trên 2.809 từ cốt lõi, F18 dòng thời gian câu đã lưu, F20 tô từ đầy đủ (tô cả từ đã tra chưa lưu; hai kiểu tô cho từ tra trong bài này và tra ở bài khác; nút "Đã biết" để ngừng tô). **(0.4)** Tùy chọn chỉ tải ảnh qua Wi-Fi; cân nhắc chuyển thuật toán ôn sang FSRS; quyết định lại huy hiệu số thẻ cùng F5. **(0.7)** Cần quyết trước khi làm Bản 1: **B1** xem lại "chuỗi ngày" của F5 (chuỗi đứt làm người dùng bỏ đi; phương án thay là lịch các ngày đã đọc không đếm liên tiếp, hoặc mục tiêu theo tuần); **B2** thông báo nhắc dùng một câu từ bài của chính người dùng, không bao giờ nói số thẻ đang chờ; **B3** chạm từ được tô và tự xác nhận còn nhớ được tính là một lần ôn (quyết cùng FSRS); **B4** gợi ý độ vừa sức của bài dựa trên NGSL, cùng F10; **B5** gợi ý nguồn đọc theo sở thích dưới dạng link, đối chiếu với mục "Không làm: kho nội dung có sẵn"; **B6** nghe cả bài khi đọc, chưa ưu tiên vì bằng chứng chưa rõ | Sau Bản 0 |
| Bản 2 | Tiện ích trình duyệt Chrome và Edge; F7 tài khoản và đồng bộ; F16 đọc tiếp giữa máy tính và điện thoại; Azure làm dịch dự phòng | Sau Bản 1 |
| Bản 3 | F15 nhận diện thì và cấu trúc câu; **(0.4)** tô cụm từ bị tách (roll it out) | Sau Bản 2 |
| Could-have | F9 giải thích câu bằng AI, F12 gợi ý từ đáng học, F13 thử thách nhóm, F17 nguồn của tôi, F19 luyện ngữ pháp | Khi có tín hiệu từ dữ liệu |
| **(0.4)** Không làm ở Bản 0 | Phát âm cả câu; nhập lại sổ từ từ tệp; lưu tạm ảnh; sửa câu gốc trong bảng tra; chạm giữ để dịch câu | Xem lại sau Bản 0 |
| Không làm | PDF, EPUB và sách điện tử, video, ảnh minh họa, kho nội dung có sẵn, trình duyệt đầy đủ trong ứng dụng, máy chủ lưu dữ liệu người dùng, thanh toán | Ngoài 12 tháng đầu hoặc không làm |

---

## 9. Phụ thuộc, giả định và câu hỏi mở

### 9.1. Phụ thuộc

| Mã | Phụ thuộc | Ảnh hưởng |
|---|---|---|
| D1 | Danh sách nguồn dữ liệu từ điển và giấy phép; **(0.4)** nguồn phải tách được từng nghĩa để gắn mã định danh | Gói từ điển, gói âm thanh, YC-2, YC-4.2 |
| D2 | Kết quả ba thử nghiệm kỹ thuật: chế độ đọc trên link thật, chất lượng ML Kit trên câu thật, gói âm thanh mẫu | YC-1, YC-3, YC-2.7–2.8, mục 6 |
| D3 | Luật sư xem lại bốn điểm ở mục 7 | YC-6, mục 7 |
| D4 | Tài khoản Azure ở gói trả theo dùng để sinh gói âm thanh | Mục 5.2 |
| D5 | Nhật ký đọc ở Giai đoạn 0, để có link và câu thật cho thử nghiệm | D2 |
| D6 **(0.4)** | Tài khoản nhà phát triển cá nhân trên Google Play Console và Apple Developer; ít nhất 12 người thử Android liên tục 14 ngày | Phát hành thử |

### 9.2. Giả định cần kiểm chứng

- Người dùng thường mở bài từ trình duyệt hoặc mạng xã hội, nên nút Chia sẻ đủ làm điểm vào chính.
- Phần lớn trang báo, blog, truyện mà nhóm thử đọc tách được ở chế độ đọc.
- Chất lượng dịch câu của ML Kit đủ để người dùng hiểu câu.
- Gói âm thanh 10.000 từ nằm trong khoảng 20–40 MB.
- **(0.4)** Người dùng hiếm khi đổi nghĩa đã chọn sẵn; đo bằng thuộc tính của `item_saved`.
- **(0.4)** Người sáng lập chưa có pháp nhân, nên dùng tài khoản nhà phát triển cá nhân.

### 9.3. Câu hỏi mở cho giai đoạn thiết kế

| Mã | Câu hỏi | Trạng thái (0.4) |
|---|---|---|
| Q1 | Giọng phát âm Anh–Mỹ hay Anh–Anh? | **Đã trả lời:** Anh–Mỹ, một dòng IPA |
| Q2 | Phiên bản Android và iOS tối thiểu? | **Đã trả lời:** Android 8.0, iOS 16 (NFR-9) |
| Q3 | Thuật toán lặp lại ngắt quãng? | **Đã trả lời:** thang cố định (YC-5.7) |
| Q4 | Giữ nội dung bài lưu tạm bao lâu, hoặc bao nhiêu bài? | Mở; giữ đề xuất 50 bài, chốt sau thử nghiệm 1 |
| Q5 | Có đưa xuất sổ từ ra tệp vào Bản 0 không? | **Đã trả lời:** có, CSV (YC-6.10) |
| Q6 | Các nghĩa khác nhau của cùng một từ gốc gộp hay tách? | **Đã trả lời:** một mục mỗi từ gốc, mỗi câu gốc giữ nghĩa đã chọn (YC-4.10) |
| Q7 | Chọn dịch vụ phân tích nào? | **Đã trả lời:** PostHog cho phân tích, Sentry cho báo lỗi (YC-9.5); luật sư xem việc chuyển dữ liệu ra nước ngoài |
| Q8 | Ngưỡng "đã đọc xong" 90% có hợp lý với bài có bình luận dài? | Mở; YC-1.5 đã bỏ phần bình luận ở chế độ đọc, nên rủi ro thấp hơn; chốt sau thử nghiệm 1 |
| Q9 **(0.4)** | Tên sản phẩm và mã định danh ứng dụng | Mở; dùng tên tạm cho thiết kế bộ khung |

---

## 10. Truy vết

Số quyết định tham chiếu bảng "Những vấn đề đã giải quyết" trong tab Tổng kết của Product Concept (#1–#43) và mục 11 của tài liệu này (#44–#88).

| Yêu cầu | Tính năng | Quyết định liên quan |
|---|---|---|
| YC-1 | F14 | #9, #10, #27, #40, #44, #48 |
| YC-2 | F1 | #7, #12, #18, #26, #41, #43, #45, #46, #47, #51 |
| YC-3 | F2 | #5, #11, #32, #37, #45, #49 |
| YC-4 | F3 | #7, #31, #46, #47 |
| YC-5 | F4 | #33, #39, #44, #50, #52, #67, #68, #69, #70 |
| YC-6 | F8 | #22, #31, #34, #53, #56, #83, #87, #88 |
| YC-7 | Bắt đầu sử dụng | #30, #37, #40, #44, #45 |
| YC-8 | Điều hướng, màn hình chính | #31, #44, #60, #61, #62, #63, #65, #66, #67, #70, #73, #82 |
| YC-9 | Sự kiện sử dụng | #20, #34, #55, #74, #81, #85, #86, #87, #88 |
| YC-10 | F14 (mở rộng) | #9, #31, #42, #62, #71, #72, #84 |
| Mục 6 | Phi chức năng | #26, #30, #31, #54, #57, #78, #80; tiêu chí ban đầu "tra từ nhanh, hiệu năng tốt" |

---

## 11. Quyết định mới ở vòng 24 (14/10/2026)

Người sáng lập đồng ý toàn bộ đề xuất trong UX Phase 1, UX Phase 2 và báo cáo "Rà soát trước thiết kế UI/UX". Cần chép bảng này vào tab Tổng kết.

| # | Quyết định | Yêu cầu |
|---|---|---|
| 44 | Duyệt UX Phase 1 (Phương án A "Trang sách tĩnh", 8 nguyên tắc UX) và UX Phase 2 (thanh dưới 3 mục, 23 màn hình, 9 luồng, 8 đề xuất); ngoại lệ iOS cho Chia sẻ | YC-1.1, YC-7, YC-8 |
| 45 | Dịch câu chỉ qua nút trong bảng tra; mô hình dịch tải nền khi có Wi-Fi | YC-2.1a, YC-3.1, YC-3.3, YC-7.2 |
| 46 | Nghĩa đầu tiên được chọn sẵn, chạm để đổi; một mục mỗi từ gốc; mỗi câu gốc giữ nghĩa đã chọn (trả lời Q6) | YC-2.1, YC-2.3, YC-4.2, YC-4.10 |
| 47 | Lưu được cụm từ; tô cụm liền nhau, kể cả dạng chia của từ đầu cụm | YC-2.4, YC-2.10, YC-4.9 |
| 48 | Chế độ đọc hiện ảnh, không lưu tạm ảnh; quy tắc liên kết, khối mã, bảng | YC-1.5a, YC-1.10 |
| 49 | Bản dịch câu hiện trong bảng tra, không chèn vào bài | YC-3.1 |
| 50 | Thuật toán ôn: thang cố định 1, 3, 7, 14, 30 ngày, ghi đủ lịch sử chấm (trả lời Q3) | YC-5.7 |
| 51 | Không phát âm cả câu ở Bản 0; giọng Anh–Mỹ (trả lời Q1) | YC-2.1, mục 5.2, mục 8 |
| 52 | Phiên tối đa 20 thẻ, đếm số thẻ còn lại, cho ôn thêm phiên; Hoàn tác thẻ vừa chấm | YC-5.12–5.16 |
| 53 | Xuất sổ từ ra CSV ở Bản 0 (trả lời Q5) | YC-6.10 |
| 54 | Android 8.0 và iOS 16 trở lên (trả lời Q2) | NFR-9 |
| 55 | PostHog cho phân tích, Sentry cho báo lỗi, tắt tự thu thập (trả lời Q7) | YC-9.5 |
| 56 | Luật sư xem trước Bản 0, phạm vi bốn điểm | Mục 7 |
| 57 | Tài khoản nhà phát triển cá nhân (giả định chưa có pháp nhân); mã định danh ứng dụng trung tính | D6, NFR-14 |
| 58 | Màu nhấn đỏ son #BD4235 (nền tối #F08A7E) thay xanh lục mực; màu xóa và lỗi đổi sang đỏ sẫm #8E2A1F; mọi thao tác xóa phải có chữ, không chỉ biểu tượng (14/10/2026, sau vòng 24) | Giao diện; YC-8.5 |
| 59 | Hệ chữ: Be Vietnam Pro (giao diện, nghĩa tiếng Việt), Literata (bài đọc, câu gốc), Noto Sans (chỉ phần ký tự IPA), JetBrains Mono (khối mã); căn trái, không ngắt từ bằng gạch nối. Người sáng lập đồng ý sau khi xem prototype 0.2 | Giao diện; YC-1.11, YC-2.1 |
| 60 | Nút nổi "Mở bài" làm mặc định trên ba tab; người dùng chuyển được về ô dán link trên Hôm nay trong Cài đặt | YC-8.1, YC-8.6 |
| 61 | Nút nổi hiện chữ "+ Mở bài" cho tới khi người dùng tự mở bài đầu tiên, sau đó thu về dấu "+" | YC-8.1 |
| 62 | Không tạo cảm giác tồn đọng: không chữ "quá hạn", không số tồn, không nhãn đến hạn ở Sổ từ và Lịch sử; Lịch sử mặc định "Tất cả", bộ lọc không kèm số (sau nghiên cứu nhóm theo thời gian, 14/10/2026) | YC-8.4, YC-8.7, YC-10.5 |
| 63 | Sổ từ có hai cách sắp xếp: "Mới nhất" (mặc định, nhóm nhẹ theo thời điểm lưu) và "A–Z" | YC-8.3 |
| 64 | Tên làm việc tạm thời: Gaplai (thay "Gặp Lại"); chốt tên sau khi kiểm tra cửa hàng ứng dụng, tên miền và nhãn hiệu | Toàn bộ |
| 65 | Duyệt báo cáo "Đọc và ôn thú vị" và sáu nguyên tắc: một việc tiếp theo; gặp lại là phần thưởng; không phạt, không nhắc thất bại; ít đếm, nhiều nội dung; không cắt ngang lúc đọc; kết thúc bằng điều tốt. Hôm nay mở đầu bằng thẻ Đọc tiếp, Gặp lại đứng sau; bỏ danh sách 3 bài đang đọc (Đ1, Đ2) | YC-8.1, YC-8.2, YC-8.9 |
| 66 | Mở thẳng bài khi quay lại trong 30 phút (Đ3) | YC-8.8 |
| 67 | Ôn hiển thị là "Gặp lại", đếm bằng "từ"; khối Gặp lại hiện tối đa 3 từ không kèm nghĩa (Đ4) | YC-5.14, YC-8.1 |
| 68 | Mặt trước thẻ có tên bài, thời điểm lưu và lời nhắc "đoán sai cũng giúp nhớ" (Đ5) | YC-5.3 |
| 69 | Thẻ cuối lượt là mục nhớ chắc nhất; màn kết thúc "Bạn nhớ X trên Y từ", không điểm hay huy hiệu (Đ6) | YC-5.2, YC-5.12 |
| 70 | Đón người quay lại sau từ 3 ngày: lời chào trung tính, lượt đầu tối đa 10 thẻ (Đ7) | YC-5.9, YC-8.10 |
| 71 | Khối Xong bài ở cuối bài (Đ8) | YC-10.12 |
| 72 | Phần trăm chỉ ở Lịch sử và Chi tiết bài; không đếm chữ hay phút (Đ9) | YC-10.2 |
| 73 | Không cắt ngang khi đọc; lời văn không gây cảm giác có lỗi; mỗi màn nhiều nhất một con số tiến độ (Đ10) | YC-8.7 |
| 74 | Đo nơi bắt đầu phiên ôn; thêm sự kiện bỏ bài khỏi thẻ Đọc tiếp. Nếu nhóm thử ôn ít hơn kỳ vọng, đảo thứ tự Đọc tiếp và Gặp lại | YC-9 |
| 75 | Ghi B1–B6 vào kế hoạch Bản 1; B1 (chuỗi ngày của F5) phải quyết lại trước khi làm | Mục 8, Bản 1 |
| 76 | Nguồn chuẩn cho thiết kế: hệ thống thiết kế 0.2 (sinh từ tệp token duy nhất) và high-fidelity là chuẩn hình ảnh; prototype là chuẩn hành vi; requirements là chuẩn chức năng. Phase 3 0.1 hết hiệu lực. Lề màn hình 20 | Toàn bộ |
| 77 | Chỉ viết code sản phẩm sau Cổng 1; trước đó chỉ làm ba thử nghiệm kỹ thuật và bản thử bỏ đi (gỡ mâu thuẫn giữa mục 7 và Product Concept) | Mục 7 |
| 78 | Tương phản và vùng chạm theo NFR-15; màu chữ phụ cấp ba (`inkFaint`) không dùng cho chữ | NFR-15 |
| 79 | Vòng hoàn thiện thị giác: chuẩn hóa thang chữ, khoảng cách, bo góc, độ nổi; đặc tả chuyển động cho 16 tương tác, tôn trọng giảm chuyển động | Giao diện |
| 80 | Xác nhận sau vòng hoàn thiện: "Nhớ" và "Chưa nhớ" cùng độ nặng, "Nhớ" nền xanh nhạt kèm dấu tích (giữ nguyên YC-5.7); nút "Bắt đầu" của khối Gặp lại ở dạng gọn; màu nhấn riêng #AD3B2F cho nền kem; giữ nút 50, thanh dưới 58, nút nổi 58 dù lệch lưới 4 | Giao diện; YC-5.7, YC-8.1 |
| 81 | Bảng chữ là nguồn chuẩn cho câu chữ; `events.json` là nguồn chuẩn cho sự kiện (bổ sung #76). Khi high-fidelity, prototype và bảng chữ khác nhau về chữ, theo bảng chữ; script so khớp giữ ba nơi khớp nhau | Toàn bộ; YC-9 |
| 82 | Chi tiết mục từ chỉ có một con số học tập: lịch gặp lại. Bỏ "Nhớ N lần" | YC-8.4, YC-8.7 |
| 83 | Văn bản quyền riêng tư dùng "lịch Gặp lại", không ngoại lệ cho #67 | YC-6 |
| 84 | Xóa toàn bộ lịch sử ở menu ⋯ của Lịch sử, thực hiện ngay, có Hoàn tác | YC-10.8, YC-8.5 |
| 85 | Rút đồng ý không gửi sự kiện nào; `consent_changed` chỉ gửi khi đồng ý | YC-9, YC-6.4 |
| 86 | `article_opened` ghi lần mở thứ mấy (1, 2, từ 3) và thêm hai cách mở: Chi tiết mục từ, màn kết thúc Gặp lại | YC-9 |
| 87 | Báo lỗi (Sentry) chỉ gửi khi đã đồng ý, chung một công tắc với sự kiện sử dụng | YC-6.1, YC-9.1 |
| 88 | Cách tính chỉ số M1–M11 theo trang Bảng sự kiện: giờ Việt Nam, giữ chân bằng sự kiện bất kỳ, không đo mở bài thất bại ở Bản 0; tạo mã cài đặt mới khi xóa toàn bộ dữ liệu | YC-9.4, YC-6.5 |
