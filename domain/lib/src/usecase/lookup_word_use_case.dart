import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'lookup_word_use_case.freezed.dart';

/// Tra một từ trong từ điển offline (dùng khi chạm vào từ trong bài đọc).
@Injectable()
class LookupWordUseCase extends BaseFutureUseCase<LookupWordInput, LookupWordOutput> {
  const LookupWordUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<LookupWordOutput> buildUseCase(LookupWordInput input) async {
    return LookupWordOutput(vocabulary: _repository.lookupWord(input.word));
  }
}

@freezed
class LookupWordInput extends BaseInput with _$LookupWordInput {
  const factory LookupWordInput({required String word}) = _LookupWordInput;
}

@freezed
class LookupWordOutput extends BaseOutput with _$LookupWordOutput {
  const factory LookupWordOutput({Vocabulary? vocabulary}) = _LookupWordOutput;
}
