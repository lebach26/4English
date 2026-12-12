import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'vocabulary_list_use_case.freezed.dart';

/// Nạp dữ liệu (nếu DB rỗng) rồi trả về MỘT TRANG từ vựng (phân trang vì bộ từ
/// rất lớn — hàng chục nghìn từ). Hỗ trợ lọc chủ đề + tìm kiếm tiền tố.
@Injectable()
class VocabularyListUseCase extends BaseFutureUseCase<VocabularyListInput, VocabularyListOutput> {
  const VocabularyListUseCase(this._repository);

  final Repository _repository;

  /// Danh sách chủ đề cố định (khớp pipeline). Không quét DB để tránh chậm.
  static const List<String> topics = [
    'General', 'Business', 'Education', 'Entertainment', 'Family',
    'Food', 'Health', 'Nature', 'Sport', 'Technology', 'Travel',
  ];

  @protected
  @override
  Future<VocabularyListOutput> buildUseCase(VocabularyListInput input) async {
    if (input.seedIfEmpty) {
      await _repository.seedVocabulariesIfEmpty();
    }

    final page = _repository.getVocabulariesPaged(
      offset: input.offset,
      limit: input.limit,
      topic: input.topic,
      search: input.search,
    );

    return VocabularyListOutput(vocabularies: page, topics: topics);
  }
}

@freezed
class VocabularyListInput extends BaseInput with _$VocabularyListInput {
  const factory VocabularyListInput({
    @Default(true) bool seedIfEmpty,
    @Default(0) int offset,
    @Default(30) int limit,
    String? topic,
    String? search,
  }) = _VocabularyListInput;
}

@freezed
class VocabularyListOutput extends BaseOutput with _$VocabularyListOutput {
  const factory VocabularyListOutput({
    @Default(<Vocabulary>[]) List<Vocabulary> vocabularies,
    @Default(<String>[]) List<String> topics,
  }) = _VocabularyListOutput;
}
