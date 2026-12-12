import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'grammar_list_use_case.freezed.dart';

@Injectable()
class GrammarListUseCase extends BaseFutureUseCase<GrammarListInput, GrammarListOutput> {
  const GrammarListUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<GrammarListOutput> buildUseCase(GrammarListInput input) async {
    // TODO: goi repository va tra ve Output
    return const GrammarListOutput();
  }
}

@freezed
class GrammarListInput extends BaseInput with _$GrammarListInput {
  const factory GrammarListInput() = _GrammarListInput;
}

@freezed
class GrammarListOutput extends BaseOutput with _$GrammarListOutput {
  const factory GrammarListOutput() = _GrammarListOutput;
}
