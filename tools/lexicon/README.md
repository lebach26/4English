# gaplai-lexicon — pipeline dữ liệu từ vựng Anh–Việt / Anh–Anh

Thu thập, chuẩn hóa, kiểm tra, chống trùng và xuất dữ liệu từ vựng từ **nguồn mở có giấy phép rõ ràng**. Không dùng API hay mô hình trả phí, và không dùng AI để sinh định nghĩa.

- Nguồn, giấy phép, bằng chứng: [docs/data_sources.md](docs/data_sources.md)
- Cấu hình nguồn: [config/sources.yaml](config/sources.yaml)

## Cài đặt

Yêu cầu Python **3.11 trở lên** (đã kiểm với 3.12.7).

**Windows (PowerShell)**

```powershell
cd tools\lexicon
py -3.12 -m venv .venv
.venv\Scripts\Activate.ps1
pip install -e ".[test]"
$env:PYTHONIOENCODING = "utf-8"   # in tiếng Việt đúng trên console
```

**macOS / Linux**

```bash
cd tools/lexicon
python3.12 -m venv .venv
source .venv/bin/activate
pip install -e ".[test]"
```

## Lệnh

```bash
lexicon sources                     # liệt kê và kiểm tra sổ nguồn (lỗi cấu hình → mã thoát 1)
lexicon fetch                       # tải mọi nguồn đã tích hợp vào data/raw/
lexicon fetch --sources oewn --dry-run
lexicon build                       # đọc → kiểm tra → chống trùng → data/lexicon.sqlite
lexicon build --sources fvdp --force   # nhập lại một nguồn dù dữ liệu thô không đổi
lexicon report                      # báo cáo độ phủ, chồng lấn, chất lượng (Markdown)
lexicon export --out data/export                 # chỉ nguồn được phép phân phối
lexicon export --out data/export_full --profile full   # mọi nguồn, chỉ dùng nội bộ
lexicon run --out data/export       # fetch + build + export
pytest                              # 18 test, dùng dữ liệu mẫu nhỏ, không cần mạng
```

Không cài gói thì chạy bằng `PYTHONPATH=src python -m lexicon …`.

## Tiếp tục sau khi bị ngắt

- **`fetch`**: tệp đang tải dở nằm ở `data/raw/<nguồn>/.partial/`. Chạy lại thì tải tiếp từ byte cuối (HTTP Range), có thử lại với giãn cách mũ và nhiễu. Tệp đã tải được lưu theo mã băm SHA-256, không bao giờ bị ghi đè. Mọi lần lấy được ghi vào `manifest.json`.
- **`build`**: mỗi nguồn được nhập trong một giao dịch. Bị ngắt thì giao dịch bị hủy, kho không có dữ liệu nửa vời. Nguồn đã nhập xong với cùng bộ mã băm thô sẽ được bỏ qua; dùng `--force` để nhập lại.

## Dữ liệu ra

Bản xuất (`data/export/`) gồm:
- `lexicon.sqlite`: lược đồ chuẩn, có chỉ mục `entries(language, normalized_lemma)`.
- `jsonl/*.jsonl`: một bảng mỗi tệp.
- `entries.csv`: mỗi mục từ một dòng, để xem nhanh.
- `LICENSES.json`, `ATTRIBUTION.md`: giấy phép và câu ghi nguồn.
- `rejected.csv`: bản ghi bị loại, kèm lý do.
- `quality_report.{json,md}`: báo cáo độ phủ và chất lượng.
- `build_manifest.json`: mã băm dữ liệu thô, số lượng, thời điểm dựng.

**Lược đồ**:
- `entries` (mục từ, dùng chung giữa các nguồn) → `senses` (**mỗi nguồn giữ nghĩa riêng, không bao giờ gộp**) → `translations`, `examples`, `relations`.
- `pronunciations` có cột giọng (`en-US`, `en-GB`).
- `sentence_pairs` là bảng riêng: một cặp câu song ngữ không phải định nghĩa.
- `issues` là hàng đợi xem xét; `rejected` chứa bản ghi bị loại; `imports` là điểm dừng và lịch sử nhập; `sources` chứa giấy phép.

**Nhãn chất lượng (`quality`)**:
- `source_editorial`: nguồn có biên tập (OEWN).
- `trusted_structured`: nhập từ nguồn có cấu trúc, chưa kiểm tay.
- `parallel_corpus_checked`: cặp câu đã qua kiểm tra căn câu.
- `review`: đáng ngờ, chờ người xem.

Không có nhãn nào nghĩa là "đã kiểm tay".

**Đưa vào ứng dụng Flutter**: dựng gói SQLCipher của ứng dụng từ `data/export/lexicon.sqlite` (bản phân phối), không dựng từ kho nội bộ.

## Tài nguyên (đo ngày 16/10/2026, Windows, Python 3.12)

| | |
|---|---|
| Tải về (`data/raw`) | 54 MB |
| Kho nội bộ `data/lexicon.sqlite` | 328 MB |
| Bản xuất phân phối | SQLite 203 MB, JSONL 216 MB, CSV 17 MB |
| Thời gian | `fetch` khoảng 1 phút; `build` toàn bộ 3–5 phút; `export` khoảng 1 phút |
| Bộ nhớ | Chưa đo. Bước lớn nhất là nạp toàn bộ synset của OEWN (khoảng 120 nghìn synset) vào bộ nhớ |
