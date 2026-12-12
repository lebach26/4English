import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'get_due_vocabularies_use_case.freezed.dart';

/// Lấy danh sách từ đã đến hạn ôn (dùng cho phiên flashcard).
@Injectable()
class GetDueVocabulariesUseCase
    extends BaseFutureUseCase<GetDueVocabulariesInput, GetDueVocabulariesOutput> {
  const GetDueVocabulariesUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<GetDueVocabulariesOutput> buildUseCase(GetDueVocabulariesInput input) async {
    await _repository.seedVocabulariesIfEmpty();

    final due = _repository.getDueVocabularies();
    final limited = input.limit != null && input.limit! < due.length
        ? due.sublist(0, input.limit!)
        : due;

    return GetDueVocabulariesOutput(vocabularies: limited);
  }
}

@freezed
class GetDueVocabulariesInput extends BaseInput with _$GetDueVocabulariesInput {
  const factory GetDueVocabulariesInput({
    int? limit,
  }) = _GetDueVocabulariesInput;
}

@freezed
class GetDueVocabulariesOutput extends BaseOutput with _$GetDueVocabulariesOutput {
  const factory GetDueVocabulariesOutput({
    @Default(<Vocabulary>[]) List<Vocabulary> vocabularies,
  }) = _GetDueVocabulariesOutput;
}
