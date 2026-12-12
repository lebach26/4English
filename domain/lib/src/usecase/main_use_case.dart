
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

@Injectable()
class MainUseCase extends BaseFutureUseCase<MainInput, MainOutput> {
  const MainUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<MainOutput> buildUseCase(MainInput input) async {
    //TODO
    return const MainOutput();
  }
}

class MainInput extends BaseInput {
   const MainInput._();
}

class MainOutput extends BaseOutput {
  const MainOutput._();
  const MainOutput() : super();

}
