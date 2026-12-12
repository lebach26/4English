# Tra từ và dịch câu — đánh giá, quyết định, cải tiến · Gaplai Bản 0

| | |
|---|---|
| Ngày | 16/10/2026 |
| Căn cứ | requirements YC-2 (tra từ), YC-3 (dịch câu), YC-1.10, YC-6.7, NFR-1 (bảng tra ≤ 200 ms) |
| Phạm vi | Chỉ chạm từ để tra, dịch câu, và trải nghiệm tra/dịch liên tục khi đọc |

## 1. Hiện trạng (đọc từ mã)

### 1.1 Tra từ

```
chạm từ (TapGestureRecognizer.onTap — lúc nhấc tay)
 └─ RD-01 _onWordTap → setState → LookupPanel mới (AnimatedSwitcher 120 ms)
     └─ initState → DictionaryRepository.lookup(text)
         └─ với mỗi dạng gốc (ran → ran, run …) LẦN LƯỢT: findRow → SQLCipher qua kênh plugin
     └─ khung xương cho tới khi có kết quả → nghĩa
```

Các vấn đề:

| # | Vấn đề | Ảnh hưởng |
|---|---|---|
| W1 | Mỗi dạng gốc một lượt truy vấn, chạy tuần tự ("negotiated": 3 lượt) | Độ trễ nhân lên theo số lượt đi về qua kênh plugin |
| W2 | Không có cache: chạm lại cùng một từ là tra lại, và luôn hiện khung xương trước | Nhấp nháy, chờ không cần thiết khi đọc bài có từ lặp lại |
| W3 | Lần mở DB đầu tiên nằm ngay trên lần chạm đầu (nạp cả asset DB để so kích thước, rồi mở SQLCipher). Hai lần chạm sát nhau có thể mở DB hai lần | Lần tra đầu chậm rõ |
| W4 | Chỉ bắt đầu tra khi nhấc tay | Bỏ phí 50–150 ms ngón tay đang chạm màn hình |
| W5 | Lớp phủ mờ chặn mọi lần chạm khi bảng tra mở: chạm từ khác chỉ đóng bảng (bài cuộn về) rồi phải chạm lại | Mỗi từ tốn 2 lần chạm, bài nhảy qua lại: trái mục tiêu tra liên tục |
| W6 | Tra lỗi (DB không mở được) thì khung xương hiện mãi, không có lối thử lại | Bảng tra treo |
| W7 | Bộ tách câu cắt sai ở "Mr. Smith", "U.S.", tên viết tắt, câu kết thúc bằng ngoặc kép | Câu gốc lưu vào sổ từ và câu đem đi dịch bị cắt sai |

Kết quả cũ không bị ghi đè khi chạm liên tiếp: mỗi từ có một `LookupPanel` riêng (khóa theo vị trí từ), và kết quả về muộn bị bỏ qua nhờ kiểm tra `mounted`. Điểm này **đã đúng**; tôi giữ nguyên và thêm test để khóa lại hành vi.

### 1.2 Dịch câu

- `TranslationRepository` → `PendingTranslationRepository`: **luôn trả lỗi**. Chưa có bộ dịch nào được tích hợp.
- Câu đem đi dịch là câu chứa từ đang tra, lấy từ `ReaderBlockModel` (xem W7). Khi người dùng kéo chọn một cụm không có trong từ điển, app dịch đúng cụm đó.
- Yêu cầu sản phẩm đang có hiệu lực:
  - **YC-3.1**: dịch bằng ML Kit trên máy, hiển thị trong bảng tra.
  - **YC-3.6**: Bản 0 không gửi câu ra khỏi máy.
  - **YC-3.3**: tự tải mô hình khi có Wi-Fi; hỏi trước khi tải bằng dữ liệu di động.
  - **YC-3.7**: ghi nguồn ML Kit.
  - **YC-3.8**: giải phóng mô hình khi rời màn đọc.

## 2. Tối ưu tra từ — đã làm

| Vấn đề | Cách sửa | Vì sao chọn cách này |
|---|---|---|
| W1 | `DictionaryRowSource.findRows`: mọi dạng gốc trong **một** truy vấn `word IN (…)`, vẫn dùng chỉ mục; chọn theo thứ tự ưu tiên của bộ tìm từ gốc | Một lượt đi về thay vì n lượt; kết quả không đổi |
| W2 | Cache LRU 500 mục trong bộ nhớ, giữ cả Future đang chạy (khử trùng) và kết quả xong (`peek` đọc đồng bộ). Lỗi không được cache. Khóa là chữ đã bỏ dấu câu ở hai đầu, giữ hoa thường | Gói từ điển nằm trên máy nên **không cần cache lâu dài** và không có gì để hết hạn trong một phiên; cache bộ nhớ nhỏ là đủ. Kết quả từ điển chỉ phụ thuộc vào chữ, không phụ thuộc ngữ cảnh; việc chọn nghĩa nằm ở bảng tra, nên cache theo chữ không thể làm hiện sai nghĩa |
| W2 | `LookupPanel` gọi `peek` trước: có sẵn thì hiện nghĩa ngay ở khung đầu tiên, không khung xương | Bỏ nhấp nháy khi tra lại hoặc đã tra sẵn |
| W3 | Mở DB một lần duy nhất (dùng chung Future đang mở); `warmUp()` gọi khi vào màn đọc | Lần chạm đầu không còn phải chờ mở DB |
| W4 | `Listener.onPointerDown` trên đoạn văn: tìm từ dưới ngón tay và tra sẵn **ngay khi chạm xuống**. Không dùng `onTapDown` của recognizer vì nó cố ý chờ 100 ms (`kPressTimeout`) | Khi nhấc tay, kết quả thường đã có. Chạm để cuộn thì phí một lượt tra cục bộ, rất rẻ và vào cache. `Listener` không tham gia đấu chạm |
| W5 | Lớp phủ chỉ còn là hình (`IgnorePointer`). Chạm một từ khi bảng đang mở: đổi thẳng sang từ đó (giữ vị trí cuộn gốc). Chạm chỗ trống: đóng bảng | Tra nhiều từ liên tiếp, mỗi từ một lần chạm, bài không nhảy |
| W6 | Tra lỗi: hiện lời báo `lookupError` kèm Thử lại | Không treo |
| W7 | Bộ tách câu nhận ra danh xưng và viết tắt (Mr., Dr., e.g., Jan.…), chữ cái viết tắt (U.S., J. K.), ngoặc kép đóng sau dấu câu, chữ thường sau dấu chấm; vẫn tách "…in the U.S. The rest…" | Câu dịch và câu gốc lưu đúng phạm vi |

**Không làm**:
- Không gọi AI cho mỗi lần tra từ: thêm độ trễ mạng, chi phí và mất khả năng dùng ngoại tuyến (YC-2.6), trong khi lợi ích chưa được chứng minh.
- Không chọn nghĩa theo ngữ cảnh: gói từ điển hiện tại mỗi từ chỉ có **một** dòng, một từ loại, và các nghĩa tiếng Việt không kèm định nghĩa tiếng Anh theo từng nghĩa. Không có dữ liệu nào để chọn nghĩa theo câu một cách đáng tin. Việc này phụ thuộc gói từ điển có tách nghĩa (D1, P0-3), xem mục 7.

### 2.1 Số đo

| Phép đo | Trước | Sau | Cách đo |
|---|---|---|---|
| Lượt truy vấn cho "negotiated" | 3 | 1 | Test đơn vị, đếm lượt gọi |
| Tra lại cùng từ | 1 lượt truy vấn, khung xương | 0 lượt; ~0,09 ms; hiện ở khung đầu | Test đơn vị (Stopwatch) và test widget |
| Lần đầu với 15 ms mỗi lượt (giả lập) | ~45 ms (3 lượt) | ~20 ms (1 lượt) | Test đơn vị |
| Chạm xuống giữ 100 ms rồi nhấc tay, tra mất 80 ms | Khung xương rồi nghĩa | Nghĩa ở khung đầu tiên | Test widget |
| Đổi sang từ khác khi bảng đang mở | 2 lần chạm | 1 lần chạm | Test widget |

Thời gian thật của SQLCipher trên thiết bị **chưa đo được**: không có thiết bị, và plugin không chạy trong `flutter test`. Cần đo trên máy Android và iOS (NFR-1: ≤ 200 ms).

## 3. Dịch câu — so sánh phương án

| Tiêu chí | A. Dịch máy trên đám mây (Google Cloud Translation…) | B. A kèm ngữ cảnh | C. Mô hình ngôn ngữ (LLM) theo ngữ cảnh | D. ML Kit mặc định + LLM khi người dùng yêu cầu | **ML Kit trên máy** (YC-3.1) |
|---|---|---|---|---|---|
| Chất lượng Anh–Việt | Tốt với câu báo thông thường | Như A; phần lớn API dịch máy không nhận "ngữ cảnh" riêng, phải ghép vào chuỗi rồi tách kết quả, dễ lệch | Tốt nhất với thành ngữ, cụm động từ, đại từ, câu dài; có rủi ro thêm ý hoặc lược ý | Mặc định như ML Kit; tốt khi người dùng bấm "dịch kỹ" | Khá với câu đơn giản; yếu hơn với thành ngữ, cụm động từ, câu rất dài (mô hình nhỏ, chạy trên máy) |
| Hiểu ngữ cảnh | Không | Hạn chế | Có (câu trước, tiêu đề bài) | Có, khi dùng | Không (chỉ nhìn một câu) |
| Tốc độ | Một lượt mạng, thường dưới 1 giây (phụ thuộc mạng) | Như A | Chậm hơn A rõ rệt, nhất là câu dài; cần hiện chữ dần | Mặc định nhanh | Nhanh khi mô hình đã nạp, không có độ trễ mạng; **cần đo trên thiết bị (D2)** |
| Chi phí mỗi câu | Tính theo ký tự | Cao hơn A (gửi thêm ngữ cảnh) | Cao nhất (token vào + ra) | Chỉ trả khi người dùng yêu cầu | 0 |
| Cache | Theo câu | Theo câu + ngữ cảnh | Theo câu + ngữ cảnh | Hai tầng | Theo câu (đã làm) |
| Mất mạng | Không dùng được | Không | Không | Mặc định vẫn dùng được | **Dùng được** khi đã tải mô hình (~30 MB) |
| Bảo mật, quyền riêng tư | Câu rời máy (trái **YC-3.6**); cần máy chủ trung gian giữ khóa | Như A, gửi nhiều chữ hơn | Như A; phải giữ khóa ở máy chủ, không đặt trong app | Như C khi dùng | Câu không rời máy |
| Độ phức tạp | Trung bình (cần máy chủ trung gian) | Cao hơn A | Cao (máy chủ, giới hạn lượt, giám sát chất lượng) | Cao nhất | Thấp–trung bình (plugin native, quản lý mô hình) |
| Khi người dùng tăng | Chi phí tăng tuyến tính | Như A | Chi phí tăng nhanh nhất; cần giới hạn lượt | Kiểm soát được (chỉ khi bấm) | Không tốn thêm |

**Về phương án D**: không thể tự chọn tầng dịch một cách đáng tin. Trên máy, không có tín hiệu nào cho biết bản dịch ML Kit "chưa đạt", và độ dài hay độ phức tạp của câu chỉ là tín hiệu yếu. Vì vậy, nếu làm D thì người dùng phải là người chọn ("Dịch theo ngữ cảnh"), không để app tự định tuyến.

## 4. Quyết định

**Bản 0: ML Kit trên máy, không kèm ngữ cảnh.** Đây là yêu cầu đang có hiệu lực (YC-3.1, YC-3.6), và cũng là lựa chọn hợp lý nhất cho trải nghiệm hiện tại:
- Không tốn tiền.
- Dùng được khi mất mạng.
- Không có độ trễ mạng nên dịch liền nhiều câu không phải chờ.
- Không cần máy chủ hay khóa API.
- Câu của người dùng không rời máy.

Đánh đổi là chất lượng với thành ngữ, cụm động từ và câu dài thấp hơn LLM. Phần "dịch từng từ" của bảng tra bù được một phần: người dùng chạm cụm động từ để tra nghĩa cụm (YC-2.4).

**Bản 1 (cần quyết định sản phẩm và pháp lý):** phương án D với nút **"Dịch theo ngữ cảnh"** do người dùng bấm.
- **Gọi tới đâu**: LLM qua máy chủ trung gian của Gaplai (giữ khóa, giới hạn lượt).
- **Ngữ cảnh gửi kèm**: tiêu đề bài, câu đứng trước và câu đang dịch. Không gửi cả bài; câu đứng sau chỉ thêm khi câu hiện tại mở đầu bằng từ nối hay đại từ trỏ tới phía sau.
- **Điều kiện**: phải đổi YC-3.6, cập nhật chính sách quyền riêng tư, xin đồng ý (D3).
- **Câu lệnh cho mô hình**: dịch sát nghĩa, không thêm hay bớt ý, giữ tên riêng và số; trả về chỉ bản dịch.

Quyết định Bản 1 nên dựa vào **thử nghiệm ở mục 6**, không dựa vào cảm nhận.

## 5. Dịch câu — đã làm (không phụ thuộc động cơ)

`TranslationRepositoryImpl` (tầng data) bọc quanh `SentenceTranslationEngine`:

| Việc | Chi tiết |
|---|---|
| Chuẩn hóa | Gom khoảng trắng; chuỗi rỗng → lỗi, không gọi động cơ |
| Đầu vào quá dài | Trên 4.000 ký tự (kéo chọn cả đoạn) → lỗi rõ ràng |
| Câu dài | Chia theo câu, rồi mệnh đề, rồi từ thành các phần ≤ 600 ký tự; dịch lần lượt rồi ghép, không mất chữ. Một phần lỗi thì cả câu báo lỗi, không ghép nửa vời |
| Cache | LRU 200 bản dịch **thành công** trong bộ nhớ, khóa theo câu đã chuẩn hóa. Không lưu lâu dài (YC-1.10). Động cơ có ngữ cảnh sau này phải đưa ngữ cảnh vào khóa |
| Khử trùng | Bấm Dịch câu nhiều lần khi lần đầu chưa xong chỉ gọi động cơ một lần |
| Hết giờ | 12 giây → lỗi `failed`; bảng tra không treo (YC-3.5) |
| Kết quả rỗng | Coi là lỗi, không hiện khung trống |

Trong bảng tra:
- **Bản dịch giữ nguyên khi chạm sang từ khác cùng câu.** App lấy bản dịch từ cache và không gọi dịch lại; sang câu khác thì bản dịch không hiện.
- **Người dùng đã ẩn bản dịch** thì các từ sau trong câu không tự hiện lại.
- **Câu đang dịch được tô nền** ngay trong bài (đã có).
- **Bản dịch nằm trong bảng tra, dưới phần nghĩa**, đúng YC-3.1. Không chèn vào bài, không mở thêm cửa sổ.
- **Kết quả cũ không hiện nhầm**: mỗi từ có bảng riêng, kết quả về muộn của bảng đã đóng bị bỏ.

Động cơ hiện tại vẫn là `PendingTranslationEngine` (luôn trả lỗi). **Việc còn lại để có dịch câu thật** là thay đúng lớp này bằng động cơ ML Kit.

### 5.1 Tích hợp ML Kit (cần máy có Android SDK và Xcode)

1. **Thêm gói** `google_mlkit_translation`:
   - Ghim phiên bản tương thích Flutter 3.27, AGP 7.4.2, Kotlin 1.9.22 (xem `DEPENDENCIES.md`).
   - Kiểm `minSdkVersion` và iOS deployment target.
2. **Viết động cơ**, đăng ký `@LazySingleton(as: SentenceTranslationEngine)` thay cho `PendingTranslationEngine`:

```dart
class MlKitTranslationEngine implements SentenceTranslationEngine {
  final _models = OnDeviceTranslatorModelManager();
  OnDeviceTranslator? _translator;

  @override
  Future<TranslationResult> translate(String text) async {
    final ready = await _models.isModelDownloaded(TranslateLanguage.vietnamese.bcpCode);
    if (!ready) {
      // YC-3.3/3.4: chưa có mô hình + mất mạng → offlineNoModel; còn mạng thì
      // LK-03 hỏi trước khi tải bằng dữ liệu di động.
      return const TranslationResult.failure(TranslationFailure.offlineNoModel);
    }
    _translator ??= OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.english,
      targetLanguage: TranslateLanguage.vietnamese,
    );
    return TranslationResult.success(await _translator!.translateText(text));
  }

  /// YC-3.8: gọi khi rời màn đọc.
  Future<void> release() async { await _translator?.close(); _translator = null; }
}
```

3. **Tải mô hình nền khi có Wi-Fi** (YC-3.3): dùng `downloadModel(…, isWifiRequired: true)` lúc vào màn đọc.
4. **Ghi nguồn** "Dịch trên máy bằng ML Kit" (đã có, `lookupMlKitCredit`).
5. **Đo trên thiết bị** cùng bộ câu ở mục 6: độ trễ p50, p95 khi mô hình đã nạp và khi nạp lần đầu.

## 6. Thử nghiệm để chốt Bản 1

Bộ câu: [translation-eval-set.md](translation-eval-set.md). Gồm 24 câu thuộc 8 nhóm khó:
- câu đơn;
- câu dài nhiều mệnh đề;
- thành ngữ;
- cụm động từ;
- đại từ cần câu trước;
- từ đa nghĩa;
- trích dẫn;
- thuật ngữ, tên riêng và số.

Cách làm:
- Dịch mỗi câu bằng ML Kit, bằng một dịch vụ dịch máy đám mây, và bằng LLM có ngữ cảnh (tiêu đề và câu trước).
- Hai người đọc song ngữ chấm **mù** từng bản dịch, thang 1–5 cho: đúng nghĩa, tự nhiên, không thêm hay bớt ý.
- Đo độ trễ trên một máy Android tầm trung và chi phí ước tính mỗi câu.
- Đề xuất ngưỡng chốt: LLM chỉ đáng thêm nếu tốt hơn ML Kit ≥ 1 điểm ở các nhóm thành ngữ, cụm động từ, đại từ, đồng thời p95 dưới 3 giây và chi phí chấp nhận được.

Chưa chạy được ở đây: thử nghiệm cần ML Kit trên thiết bị, khóa API, và người chấm.

## 7. Hạn chế còn lại

- **Dịch câu chưa dùng được** cho tới khi tích hợp ML Kit (mục 5.1).
- **Chưa chọn nghĩa theo ngữ cảnh khi tra từ**: cần gói từ điển có tách nghĩa và có định nghĩa tiếng Anh từng nghĩa (D1, P0-3). Khi có, cách rẻ và chạy ngoại tuyến là xếp hạng nghĩa theo từ loại suy ra từ câu (từ đứng trước: "to", "the", động từ khuyết thiếu…), rồi hiện nghĩa hợp nhất lên đầu. Vẫn giữ đủ các nghĩa khác.
- **Chưa đo trên thiết bị**: tra từ (SQLCipher thật), ML Kit.
- Câu chữ mới `lookupError` chờ Bảng chữ duyệt.
