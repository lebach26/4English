# Sổ nguồn dữ liệu từ vựng — Gaplai

Kiểm tra ngày **16/10/2026**, trên mạng công ty (một số trang bị chặn hoặc chập chờn). Bản máy đọc được: [`config/sources.yaml`](../config/sources.yaml).

**Bậc nguồn**:
- **Bậc 1**: có cấu trúc, chất lượng cao, quyền dùng rõ ràng.
- **Bậc 2**: hữu ích nhưng cần chuẩn hóa hoặc kiểm tra nhiều hơn, hoặc giấy phép cần xem xét.
- **Bậc 3**: nhiễu hoặc chưa chắc; chỉ dùng để đánh giá, không tự động gộp vào bộ dữ liệu tin cậy.

**Cột "Phân phối"**:
- `yes`: được đưa vào bản xuất dùng trong ứng dụng (`--profile distributable`).
- `unresolved`: giấy phép chưa rõ. Nguồn vẫn được nhập vào kho nội bộ để đánh giá, nhưng **bị loại khỏi bản xuất phân phối**.
- `no`: không dùng.

## 1. Đã tích hợp

| Nguồn | Loại | Bậc | Cách lấy | Giấy phép (bằng chứng) | Thương mại | Phân phối lại | Chia sẻ tương tự | Phân phối | Đóng góp thật (lần chạy 16/10) |
|---|---|---|---|---|---|---|---|---|---|
| [Open English WordNet 2025](https://github.com/globalwordnet/english-wordnet) | Anh–Anh | 1 | Bản phát hành JSON (10 MB) | CC BY 4.0 + WordNet License; tệp [`LICENSE.md`](https://raw.githubusercontent.com/globalwordnet/english-wordnet/main/LICENSE.md) ghi "share and adapt providing attribution" | Có | Có | Không | **yes** | 127.311 mục từ, 185.081 nghĩa có định nghĩa tiếng Anh, 104.075 ví dụ, 285 nghìn quan hệ đồng nghĩa, 7.967 trái nghĩa, 60.621 phái sinh, IPA cho 36.889 mục |
| [Tatoeba](https://tatoeba.org) eng–vie | Kho song ngữ | 2 | Tệp xuất chính thức theo ngôn ngữ (`eng-vie_links`, `vie_sentences`, `eng_sentences`) | [Điều khoản §6.2](https://tatoeba.org/en/terms_of_use): mặc định CC BY 2.0 FR cho câu chữ | Có | Có | Không | **yes** | 23.180 liên kết → 23.094 cặp câu nhận; 2 bị loại; 76 trùng gần bị bỏ; 29 chờ xem xét |
| [ipa-dict](https://github.com/open-dict-data/ipa-dict) en_US | Phát âm | 1 | Tệp thô trên GitHub | MIT (repo). README ghi en_US dựa trên cmudict-ipa (MIT), gốc là CMUdict (BSD) | Có | Có | Không | **yes** | IPA giọng Mỹ cho 125.927 mục từ |
| ipa-dict en_UK | Phát âm | 2 | Như trên | README ghi **lấy từ ipacards (GPL-3.0)**, khác giấy phép MIT của repo | Có | Có (GPL) | **Có (copyleft)** | **unresolved** | IPA giọng Anh cho 65.119 mục từ |
| [FVDP](https://www.informatik.uni-leipzig.de/~duc/Dict/) Anh–Việt (`anhviet109K.txt`) | Anh–Việt | 2 | Tệp cục bộ có sẵn trong repo | **Chưa xác minh được**: tệp không kèm văn bản giấy phép; trang dự án không mở được từ mạng hiện tại; `fvdp_parser.py` trong repo ghi "GPL" | Chưa rõ | Chưa rõ | Chưa rõ | **unresolved** | 103.824 mục từ, 179.222 nghĩa, 179.227 nghĩa tiếng Việt, 32.418 ví dụ Anh–Việt, 10.138 nghĩa thuộc thành ngữ hoặc cụm từ, 6.165 tham chiếu chéo "xem X" |

## 2. Đã xem, chưa hoặc không dùng

| Nguồn | Lý do |
|---|---|
| English Wiktionary (dump, hoặc JSON đã tách của kaikki.org) | **Giá trị cao**: có bảng dịch tiếng Việt theo từng nghĩa. Giấy phép CC BY-SA 4.0 cộng GFDL, **có chia sẻ tương tự**. Dump khoảng 1 GB nén, cần phân tích wikitext; kaikki.org không truy cập được từ mạng hiện tại. Hoãn |
| Wiktionary tiếng Việt (các mục "Tiếng Anh") | Ứng viên thay FVDP nếu GPL bị từ chối. Giấy phép CC BY-SA. Cần bộ phân tích wikitext. Hoãn |
| OPUS (OpenSubtitles, CCMatrix…) | Giấy phép khác nhau theo từng tiểu kho, nhiều kho chỉ cho nghiên cứu; câu được căn tự động nên nhiễu cao. Loại, chỉ nên đánh giá từng tiểu kho riêng |
| EVBCorpus | Chưa xác minh được quyền dùng thương mại hoặc phân phối lại. Loại |
| Oxford 3000/5000 (`tools/vocab_pipeline/oxford*.{csv,txt}`) | Danh sách của Oxford University Press, không có giấy phép phân phối lại. **Không nhập**; vì vậy chưa có cấp độ CEFR |
| CMU Pronouncing Dictionary | BSD, nhưng dùng ARPAbet; ipa-dict en_US đã có dạng IPA từ chính nguồn này |

## 3. Rủi ro pháp lý cần quyết định

1. **FVDP là nguồn Anh–Việt có cấu trúc duy nhất.** Khi chưa rõ giấy phép, bản xuất phân phối **không có bản dịch từ Anh–Việt nào** (chỉ có định nghĩa tiếng Anh và 23.094 cặp câu Tatoeba). Gói từ điển hiện tại của ứng dụng cũng được dựng từ FVDP: cùng một rủi ro (P0-3).
2. **Nếu FVDP đúng là GPL**: GPL với *dữ liệu* nhúng trong ứng dụng đóng mã là vùng xám. Cần luật sư xem.
3. **Phương án thay thế khi bỏ FVDP**: Wiktionary (CC BY-SA). Khi đó **dữ liệu dẫn xuất phải theo CC BY-SA**, tức là phải công bố bộ dữ liệu từ điển theo cùng giấy phép (mã ứng dụng không bị ảnh hưởng).
4. **Ghép các giấy phép**: CC BY 4.0, CC BY 2.0 FR và MIT/BSD ghép được với nhau, chỉ cần ghi nguồn đầy đủ. `ATTRIBUTION.md` được sinh kèm mỗi lần xuất.
