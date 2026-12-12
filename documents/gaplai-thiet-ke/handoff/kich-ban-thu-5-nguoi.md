# Kịch bản thử 5 người với prototype 0.6

Oct 14, 2026 · @Charles

Bản sao của tài liệu "Kịch bản thử 5 người với prototype 0.6". Bản đang dùng: https://claude.ai/artifact/VQCtKDEEm8hbbLhoZqJThc

Năm người đọc tiếng Anh thật, điện thoại thật, mỗi buổi 45 phút, làm 7 nhiệm vụ (5 nhiệm vụ lõi) trên prototype 0.6 ở chế độ thử. Đạt khi mỗi nhiệm vụ lõi có ít nhất 4/5 người tự làm xong, và mọi vấn đề nghiêm trọng đã có cách sửa được duyệt (P1-9). Kết quả quyết định thiết kế lên mức "đã kiểm chứng" hay phải sửa và thử lại.

## Mục tiêu và giả định cần kiểm

Buổi thử trả lời một câu: người mới có tự đi hết vòng lặp mở bài, tra, lưu, Gặp lại, tìm lại mà không cần ai chỉ không. Tám giả định dưới đây đang là suy đoán của thiết kế; mỗi giả định gắn với nhiệm vụ đo nó và ngưỡng đạt.

| Mã | Giả định | Đo ở | Đạt khi |
| --- | --- | --- | --- |
| G1 | Màn xin đồng ý được hiểu đúng: hai nút ngang nhau, không thấy bị dồn; biết thứ gì được gửi, thứ gì không (YC-6.1) | NV1 + câu hỏi sau NV1 | ≥ 4/5 nói lại đúng "không gửi nội dung bài, câu, từ, link" |
| G2 | Người mới hiểu nút nổi "+ Mở bài" là chỗ mở bài bằng link (#61) | NV2 | ≥ 4/5 bấm nút nổi trong 30 giây, không gợi ý |
| G3 | Bảng tra hai từ gốc đọc được; người dùng nhận ra có thể chạm nghĩa khác trước khi lưu (giả định §9.2) | NV3 | ≥ 4/5 lưu dưới "see"; ghi riêng số người đổi sang nghĩa "nhận thấy" |
| G4 | Đóng bảng tra thì bài ở đúng chỗ cũ, không phải tìm lại | NV4 | ≥ 4/5 đọc tiếp ngay, không cuộn tìm |
| G5 | Nhìn Hôm nay 5 giây, người dùng thấy việc chính là đọc tiếp; nút Đọc tiếp và nút nổi cùng đỏ không gây phân vân (#65) | Thử 5 giây trước NV3 | ≥ 4/5 nói đúng việc chính của màn |
| G6 | Nút "Bắt đầu" dạng gọn trên khối Gặp lại vẫn được thấy khi cần ôn (#80) | NV5 | ≥ 4/5 bấm trong 15 giây |
| G7 | Người dùng chấm thật: Nhớ và Chưa nhớ cùng độ nặng, lời nhắc "đoán sai cũng giúp nhớ" (YC-5.7, #68) | NV5, nói to khi chấm | Không ai chấm Nhớ cho từ vừa nói là không nhớ; ≥ 4/5 hiểu Chưa nhớ thì từ quay lại cuối lượt |
| G8 | Sổ từ là nơi tra lại: tìm được câu gốc và mở lại bài (YC-8.3, 8.4) | NV6 | ≥ 4/5 tự làm xong |

Không kiểm ở đây: Chia sẻ có đủ làm điểm vào chính (đo bằng nhật ký đọc Giai đoạn 0), chất lượng tách bài và dịch câu (P1-10).

## Tuyển người thử

Mời 6 người để chắc có 5 buổi. Ưu tiên người đã tham gia nhật ký đọc Giai đoạn 0, sau đó đến bài mời trên VOZ.

**Tiêu chí bắt buộc**

- Tự đọc tiếng Anh từ 3 ngày mỗi tuần, vì công việc hay sở thích (cùng tiêu chí Cổng 0).
- Đọc trên điện thoại ít nhất vài lần mỗi tuần.
- Chưa xem thiết kế, không phải người nhà hay bạn thân, không làm thiết kế giao diện.

**Cơ cấu 5 người**

| Nhóm | Số người | Vì sao |
| --- | --- | --- |
| Dùng Android | 3 | Nhóm thử Bản 0 chủ yếu là Android (12 người 14 ngày, D6) |
| Dùng iPhone | 2 | Kiểm cử chỉ và cỡ chữ quen tay người dùng iOS |
| Đang hoặc từng dùng ứng dụng học từ (4English, Anki, Quizlet) | 2 | So với thói quen cũ; hỏi "khác 4English ở đâu" |
| Chưa dùng ứng dụng học từ | 3 | Người mới thật với vòng lặp lưu và Gặp lại |
| Trên 35 tuổi hoặc để cỡ chữ lớn | ≥ 1 | Kiểm chữ nhỏ và vùng chạm |

Hai dòng cuối có thể trùng với ba dòng đầu; một người có thể thuộc nhiều nhóm.

**Bốn câu sàng lọc** (hỏi qua tin nhắn, trước khi hẹn)

1. Tuần vừa rồi bạn đọc tiếng Anh mấy ngày, đọc gì?
2. Bạn thường đọc trên máy nào: điện thoại Android, iPhone hay máy tính?
3. Gặp từ lạ, lần gần nhất bạn làm gì?
4. Bạn có đang dùng ứng dụng nào để học hoặc ôn từ không? Ứng dụng nào?

Quà cảm ơn: dùng cùng mức với Giai đoạn 0 nếu bạn đã quyết (câu 10 trong Kế hoạch triển khai); chưa quyết thì cần quyết trước khi gửi lời mời.

## Chuẩn bị

Gặp trực tiếp và dùng điện thoại của chính người thử cho kết quả gần thật nhất. Chạy một buổi nháp với một người quen trước, không tính vào 5, để canh giờ và sửa lời giao việc.

**Thiết bị, chọn một cách**

| Cách | Cần làm | Đánh đổi |
| --- | --- | --- |
| Máy của người thử (nên dùng) | Bạn mở trang Prototype Bản 0, bấm Chia sẻ để ai có link cũng mở được, gửi link cho người thử lúc bắt đầu buổi | Cỡ chữ, nền tối, cử chỉ đúng thói quen họ; trang chưa chia sẻ thì họ không mở được |
| Máy của người điều phối | Không cần chia sẻ; chuẩn bị một Android và một iPhone | Người thử dùng máy lạ; ghi chú điều này khi tổng hợp |

**Mở prototype ở chế độ thử:** mở trang trên điện thoại, bấm nút ở đầu trang "Thử trên điện thoại: người mới" (NV1, NV2) hoặc "Thử trên điện thoại: đã dùng 1 tuần" (NV3 đến NV7). Ứng dụng chiếm cả màn hình, ẩn ghi chú và bảng điều khiển, theo sáng hay tối của máy. Tải lại trang là về đầu, dữ liệu vừa làm mất hết.

**Kiểm trước mỗi buổi**

- [ ] Phiếu đồng ý tham gia nghiên cứu đã ký, có dòng đồng ý ghi hình màn hình và giọng nói
- [ ] Prototype mở được trên máy sẽ dùng; bấm nút "người mới" thấy màn "Đọc bài bạn thích. Nhớ từ bạn gặp."
- [ ] Loa bật: nút phát âm dùng giọng đọc của trình duyệt
- [ ] Ghi hình màn hình kèm âm thanh đã thử 10 giây
- [ ] Phiếu quan sát in sẵn, đồng hồ bấm giờ, mã người thử N1–N5
- [ ] Người ghi chép (nếu có) ngồi phía sau, không nói trong buổi

**Dữ liệu của buổi thử:** mọi ghi chép chỉ dùng mã N1–N5; bản ghi hình lưu riêng, xóa sau khi tổng hợp xong (đề xuất 30 ngày, ghi đúng con số này vào phiếu đồng ý). Prototype không gửi gì đi đâu.

## Lịch một buổi 45 phút

| Phút | Phần | Việc |
| --- | --- | --- |
| 0–5 | Mở đầu | Chào, ký phiếu đồng ý, đọc lời mở đầu, bật ghi hình |
| 5–10 | Khởi động | Ba câu về lần đọc tiếng Anh gần nhất |
| 10–18 | NV1, NV2 | Dữ liệu "người mới" |
| 18–20 | Đổi dữ liệu, thử 5 giây | Người điều phối tải lại trang, bấm "đã dùng 1 tuần", rồi hỏi G5 |
| 20–36 | NV3 đến NV6 | Dữ liệu "đã dùng 1 tuần" |
| 36–39 | NV7 (phụ) | Chỉ làm khi còn giờ |
| 39–44 | Câu hỏi cuối buổi | Sáu câu ở phần Câu hỏi |
| 44–45 | Kết thúc | Cảm ơn, quà, dừng ghi hình |

Một nhiệm vụ quá gấp đôi thời gian dự kiến thì dừng lại, ghi "Không xong" và sang nhiệm vụ sau; còn giờ thì hỏi cuối buổi họ đã mong đợi điều gì.

## Lời của người điều phối

**Lời mở đầu, đọc nguyên văn**

> Cảm ơn bạn đã dành 45 phút. Hôm nay mình thử một ứng dụng đọc tiếng Anh đang được thiết kế, chưa phải bản thật. Mình thử ứng dụng, không thử bạn: chỗ nào bạn lúng túng là chỗ ứng dụng cần sửa.
>
> Trong lúc làm, bạn cứ nói to điều bạn đang nghĩ, đang tìm gì, thấy gì lạ. Mình sẽ ít trả lời câu hỏi, vì muốn xem khi không có ai bên cạnh thì bạn làm thế nào; hết buổi mình trả lời hết.
>
> Vài nút chỉ hiện dòng chữ bắt đầu bằng "Mô phỏng": đó là phần chưa làm, bạn cứ nói bạn mong nó làm gì. Bạn dừng lúc nào cũng được. Mình xin phép ghi lại màn hình và giọng nói để xem lại; bản ghi chỉ dùng để sửa thiết kế và xóa sau 30 ngày. Bạn đồng ý chứ?

**Ba câu khởi động** (hỏi việc đã xảy ra, không hỏi ý thích)

1. Lần gần nhất bạn đọc một bài tiếng Anh là khi nào, đọc gì, trên máy nào?
2. Lần đó gặp từ lạ, bạn làm gì?
3. Bạn có từng lưu từ để ôn lại không? Lần cuối bạn ôn là khi nào?

**Gợi ý theo bậc, khi người thử bị kẹt**

| Bậc | Nói gì | Ghi kết quả |
| --- | --- | --- |
| 0 | Im lặng, chờ 10 giây | Vẫn là Tự làm nếu họ tự ra |
| 1 | "Bạn đang tìm gì?" hoặc "Bạn nghĩ nên làm gì tiếp?" | Vẫn là Tự làm nếu họ tự ra |
| 2 | "Bạn thử nhìn khắp màn này xem." | Cần gợi ý |
| 3 | Chỉ vào vùng cần bấm | Cần gợi ý, ghi lý do họ kẹt |

Khi được hỏi, hỏi lại: "Bạn nghĩ nút đó làm gì?" Không nói tên nút trong lời giao việc, không khen "đúng rồi"; sau mỗi nhiệm vụ chỉ nói "Cảm ơn, mình sang việc tiếp nhé."

## Nhiệm vụ

Năm nhiệm vụ lõi (NV1, NV2, NV3, NV5, NV6) quyết định đạt hay không; NV4 đo giả định G4; NV7 chỉ làm khi còn giờ. Đọc lời giao việc nguyên văn, đưa người thử một mảnh giấy ghi sẵn lời đó để họ đọc lại khi cần.

### NV1. Bắt đầu và lưu từ đầu tiên (lõi, 5 phút)

- **Dữ liệu:** người mới, bắt đầu ở màn đầu tiên.
- **Giao việc:** "Bạn vừa cài ứng dụng này. Hãy bắt đầu dùng như bình thường, và lưu lại một từ bạn thấy đáng nhớ trong bài đầu tiên bạn đọc."
- **Đường đi mong đợi:** chọn ở màn xin đồng ý, qua hướng dẫn mở bài, "Thử với bài mẫu" (hoặc Bỏ qua rồi "Bắt đầu đọc"), chạm một từ, Lưu.
- **Đạt khi:** một từ được lưu, nút đổi thành "Đã lưu".
- **Quan sát:** đọc hay lướt màn xin đồng ý, chọn gì, nói gì khi chọn (G1); có đọc hướng dẫn Chia sẻ không; gợi ý tại chỗ "Chạm vào một từ" có giúp không.
- **Hỏi ngay sau:** "Ở màn đầu, theo bạn ứng dụng sẽ gửi đi những gì, và không gửi gì?" (G1)

### NV2. Mở một bài từ link vừa sao chép (lõi, 3 phút)

- **Dữ liệu:** tiếp ngay sau NV1, không tải lại trang.
- **Giao việc:** "Giả sử bạn vừa sao chép link một bài hướng dẫn lập trình trên trình duyệt. Hãy đọc bài đó trong ứng dụng này."
- **Đường đi mong đợi:** về Hôm nay, bấm nút nổi "Mở bài", bấm Mở ở dòng "Link vừa sao chép" (hoặc Dán).
- **Đạt khi:** bài "Getting started with the Fetch API" hiện ở chế độ đọc.
- **Quan sát:** thời gian từ lúc nghe việc đến lúc bấm nút nổi (G2); có tìm trong Cài đặt hay Sổ từ trước không; có thấy dòng "Link vừa sao chép" không.

**Giữa NV2 và NV3:** tải lại trang, bấm "Thử trên điện thoại: đã dùng 1 tuần". Nói: "Giờ giả sử bạn đã dùng ứng dụng một tuần." Cho xem màn Hôm nay 5 giây, úp màn hình xuống và hỏi: "Màn đó cho bạn làm gì trước tiên? Bạn còn nhớ gì trên đó?" (G5)

### NV3. Tra một từ nhiều nghĩa và lưu đúng nghĩa (lõi, 5 phút)

- **Dữ liệu:** đã dùng 1 tuần, bắt đầu ở Hôm nay.
- **Giao việc:** "Bạn đang đọc dở một bài về làm việc từ xa. Đọc tiếp bài đó. Trong đoạn có chữ 'survey', xem từ 'saw' ở câu đó nghĩa là gì, rồi lưu lại để ôn sau."
- **Đường đi mong đợi:** bấm Đọc tiếp, chạm "saw", đọc hai khối từ gốc, chạm nghĩa "nhận thấy, trải qua" của "see", bấm Lưu của khối "see".
- **Đạt khi:** mục được lưu dưới "see". Ghi riêng: có đổi sang "nhận thấy, trải qua" không (G3).
- **Quan sát:** vào bài bằng thẻ Đọc tiếp hay đường khác (G5); dòng "'saw' có hai từ gốc" có được đọc không; có nhận ra các từ được tô là từ đã lưu không (hỏi nếu họ không nói).

### NV4. Hiểu một câu khó rồi đọc tiếp (4 phút)

- **Dữ liệu:** tiếp ngay sau NV3, đang ở trong bài.
- **Giao việc:** "Ở đoạn sau có câu bắt đầu bằng 'Hybridity'. Hãy làm sao để hiểu cả câu đó, rồi đọc tiếp đoạn kế."
- **Đường đi mong đợi:** chạm một từ trong câu ("Hybridity" sẽ báo chưa có trong từ điển), bấm Dịch câu, đọc bản dịch, vuốt xuống hoặc chạm ra ngoài để đóng, đọc tiếp.
- **Đạt khi:** thấy bản dịch tiếng Việt của câu và đọc tiếp đúng chỗ.
- **Quan sát:** sau khi đóng bảng tra, họ đọc tiếp ngay hay phải cuộn tìm (G4); có hiểu vì sao không có nút Lưu với "Hybridity" không.

### NV5. Gặp lại các từ đến lượt (lõi, 5 phút)

- **Dữ liệu:** tiếp tục; người thử tự quay về Hôm nay.
- **Giao việc:** "Ứng dụng có vài từ bạn lưu tuần này cần gặp lại. Hãy làm cho xong lượt hôm nay. Mỗi thẻ, bạn nói to là bạn có nhớ hay không trước khi chạm."
- **Đường đi mong đợi:** về Hôm nay, bấm Bắt đầu ở khối "Gặp lại 5 từ", mỗi thẻ nghĩ rồi Lật thẻ, chấm Nhớ hoặc Chưa nhớ, tới màn "Bạn nhớ X trên Y từ".
- **Đạt khi:** tới màn kết thúc lượt.
- **Quan sát:** mất bao lâu để bấm Bắt đầu, có bấm nhầm Đọc tiếp không (G6); có chấm Nhớ cho từ vừa nói không nhớ không (G7); có dùng Hoàn tác không; phản ứng với màn kết thúc.
- **Hỏi ngay sau:** "Khi bạn chạm Chưa nhớ, từ đó sẽ ra sao?" (G7)

### NV6. Tìm lại một từ đã lưu và mở bài gốc (lõi, 3 phút)

- **Dữ liệu:** tiếp tục, bắt đầu từ màn đang đứng.
- **Giao việc:** "Tuần trước bạn đã lưu từ 'negotiate'. Tìm xem bạn đã gặp nó trong câu nào, rồi mở lại bài có câu đó."
- **Đường đi mong đợi:** tab Sổ từ, chạm "negotiate", đọc câu gốc, bấm Mở bài.
- **Đạt khi:** bài "Remote work, five years on" mở ra (G8).
- **Quan sát:** tìm ở Sổ từ hay Lịch sử trước; dùng ô tìm hay lướt danh sách.

### NV7. Tắt gửi sự kiện sử dụng (phụ, 3 phút)

- **Giao việc:** "Bạn đổi ý, không muốn ứng dụng gửi dữ liệu sử dụng nữa. Hãy tắt việc đó."
- **Đường đi mong đợi:** Hôm nay, bánh răng, Quyền riêng tư, tắt công tắc.
- **Đạt khi:** công tắc tắt, hiện thông báo "Đã dừng gửi".
- **Hỏi ngay sau:** "Những gì đã ghi mà chưa gửi thì sao?" và "Nếu muốn xóa hết dữ liệu trên máy, bạn sẽ tìm ở đâu?" (chỉ hỏi, không bấm xóa).

## Câu hỏi

**Sau mỗi nhiệm vụ** (thang SEQ, ghi vào phiếu): "Nhìn chung việc vừa rồi dễ hay khó? Chấm từ 1 là rất khó đến 7 là rất dễ." Rồi hỏi: "Vì sao bạn chấm số đó?"

**Cuối buổi**

1. Nếu kể cho một người bạn, bạn sẽ nói ứng dụng này dùng để làm gì?
2. Lúc nào trong buổi bạn thấy không chắc hoặc khó chịu nhất?
3. Những từ đã lưu được tô vàng trong bài: bạn có để ý không? Nó giúp hay làm phiền?
4. So với cách bạn đang làm khi gặp từ lạ (4English, Anki, tra Google), cái này khác ở đâu?
5. Nếu tuần sau ứng dụng này có trên điện thoại bạn, bạn sẽ mở nó vào lúc nào?
6. Còn điều gì bạn muốn nói không?

Câu 5 là lời nói về tương lai, kém tin cậy: chỉ ghi lại, không dùng để đánh giá Cổng 1. Không hỏi "Bạn có thích không?".

## Phiếu quan sát

In 5 bản, mỗi người một bản. Đầu phiếu ghi: mã người thử (N1–N5), máy (Android hay iPhone, máy của ai), ngày, người điều phối. Kết quả ghi một trong ba: **Tự làm**, **Cần gợi ý**, **Không xong**.

| Việc | Kết quả | Thời gian (giây) | SEQ (1–7) | Khựng ở đâu, đi đường nào | Trích lời |
| --- | --- | --- | --- | --- | --- |
| NV1 Bắt đầu, lưu từ đầu tiên |  |  |  |  |  |
| NV2 Mở bài từ link |  |  |  |  |  |
| G5 Nhìn Hôm nay 5 giây | (ghi câu trả lời) |  |  |  |  |
| NV3 Tra "saw", lưu đúng nghĩa |  |  |  |  |  |
| NV4 Dịch câu, đọc tiếp |  |  |  |  |  |
| NV5 Gặp lại |  |  |  |  |  |
| NV6 Tìm lại "negotiate" |  |  |  |  |  |
| NV7 Tắt gửi sự kiện |  |  |  |  |  |

**Bảng kết quả 5 người** (điền sau mỗi buổi: T = Tự làm, G = Cần gợi ý, K = Không xong)

| Nhiệm vụ | N1 | N2 | N3 | N4 | N5 | Số T | Đạt (≥ 4 T) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NV1 (lõi) |  |  |  |  |  |  |  |
| NV2 (lõi) |  |  |  |  |  |  |  |
| NV3 (lõi) |  |  |  |  |  |  |  |
| NV4 |  |  |  |  |  |  |  |
| NV5 (lõi) |  |  |  |  |  |  |  |
| NV6 (lõi) |  |  |  |  |  |  |  |
| NV7 |  |  |  |  |  |  |  |

## Thang mức độ

| Mức | Nghĩa là | Ví dụ trong buổi này | Xử lý |
| --- | --- | --- | --- |
| 4 Nghiêm trọng | Không làm xong nhiệm vụ lõi; hiểu sai về dữ liệu gửi đi; mất dữ liệu ngoài ý muốn | Không tìm ra chỗ mở bài; nghĩ ứng dụng gửi từ đã lưu đi | Có cách sửa đã duyệt trước khi bàn giao; thử lại với 2–3 người mới |
| 3 Lớn | Làm xong nhưng cần gợi ý, hoặc mất hơn gấp đôi thời gian | Chấm Nhớ cho từ không nhớ vì hiểu sai nút | Sửa trước khi bàn giao nếu từ 2/5 người gặp |
| 2 Nhỏ | Khựng ngắn, tự gỡ được | Thử vuốt rồi mới chạm ra ngoài để đóng bảng tra | Đưa vào danh sách sửa trong lúc phát triển |
| 1 Góp ý | Ý thích, không cản việc | Muốn chữ to hơn, màu khác | Ghi lại; chỉ cân nhắc khi từ 3/5 người nói |

Một vấn đề lấy mức cao nhất mà bất kỳ người thử nào gặp.

## Tổng hợp và quyết định

Trong 24 giờ sau mỗi buổi, chép phiếu vào Bảng kết quả và ghi mỗi vấn đề thành một dòng dưới đây. Sau 5 buổi, gộp các dòng trùng và đếm số người.

**Bảng vấn đề**

| Mã | Màn | Nhiệm vụ | Vấn đề | Số người | Mức | Bằng chứng (phút trong video, trích lời) | Cách sửa đề xuất | Quyết định |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| V1 |  |  |  | /5 |  |  |  |  |

**Kết luận từng giả định**

| Mã | Kết quả (Đúng, Sai, Chưa rõ) | Bằng chứng |
| --- | --- | --- |
| G1 Đồng ý được hiểu đúng |  |  |
| G2 Nút nổi Mở bài |  |  |
| G3 Hai từ gốc, đổi nghĩa |  |  |
| G4 Đóng bảng tra về đúng chỗ |  |  |
| G5 Hôm nay nhìn 5 giây |  |  |
| G6 Nút Bắt đầu dạng gọn |  |  |
| G7 Chấm thật |  |  |
| G8 Tìm lại trong Sổ từ |  |  |

**Quy tắc quyết định**

1. Mọi nhiệm vụ lõi đạt từ 4/5 Tự làm và không còn vấn đề mức 4 chưa có cách sửa: thiết kế đạt mức "đã kiểm chứng" (P1-9 xong).
2. Một nhiệm vụ lõi dưới 4/5, hoặc có vấn đề mức 4: sửa màn liên quan ở high-fidelity và prototype, rồi thử riêng nhiệm vụ đó với 2–3 người mới.
3. Một giả định sai: ghi thành quyết định mới (từ #89) trong requirements trước khi sửa thiết kế đã chốt.
4. Ghi kết quả vào Project; gửi Bảng kết quả, Bảng vấn đề (hoặc ghi chép thô) cho Claude để lập báo cáo và đề xuất cách sửa.

## Giới hạn của prototype

Người điều phối cần biết để không ghi nhầm thành lỗi thiết kế. Bảy nhiệm vụ đã được chạy thử trọn vẹn ở cỡ màn 390 × 780, chế độ chạm, không lỗi.

- Chạy trong trình duyệt: không có nút Chia sẻ thật, không có mục "Tra bằng Gaplai" trên Android. Chia sẻ chỉ kiểm qua màn hướng dẫn ở NV1.
- Chưa có vuốt xuống để đóng bảng tra: chạm ra ngoài bảng để đóng. Người thử vuốt trước là bằng chứng tốt cho ứng dụng thật (ứng dụng thật có vuốt); ghi lại, không tính là lỗi.
- Phát âm dùng giọng đọc của trình duyệt; máy không có giọng tiếng Anh thì nút chỉ đổi trạng thái.
- Kính lúp ở Lịch sử, Chính sách, Sửa câu gốc chỉ hiện dòng "Mô phỏng".
- Chỉ một số từ trong các bài mẫu có nghĩa thật; từ khác hiện "Nghĩa mẫu" nhưng vẫn lưu được.
- Cỡ chữ hệ thống của máy có thể không áp dụng như ứng dụng thật.
- Tải lại trang là mất hết dữ liệu vừa làm; prototype không gửi gì đi đâu.
