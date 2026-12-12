import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'grammar_detail_use_case.freezed.dart';

@Injectable()
class GrammarDetailUseCase extends BaseFutureUseCase<GrammarDetailInput, GrammarDetailOutput> {
  const GrammarDetailUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<GrammarDetailOutput> buildUseCase(GrammarDetailInput input) async {
    // TODO: goi repository va tra ve Output
    return const GrammarDetailOutput();
  }
}

@freezed
class GrammarDetailInput extends BaseInput with _$GrammarDetailInput {
  const factory GrammarDetailInput() = _GrammarDetailInput;
}

@freezed
class GrammarDetailOutput extends BaseOutput with _$GrammarDetailOutput {
  const factory GrammarDetailOutput() = _GrammarDetailOutput;
}
