import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'home_dashboard_use_case.freezed.dart';

@Injectable()
class HomeDashboardUseCase extends BaseFutureUseCase<HomeDashboardInput, HomeDashboardOutput> {
  const HomeDashboardUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<HomeDashboardOutput> buildUseCase(HomeDashboardInput input) async {
    // TODO: goi repository va tra ve Output
    return const HomeDashboardOutput();
  }
}

@freezed
class HomeDashboardInput extends BaseInput with _$HomeDashboardInput {
  const factory HomeDashboardInput() = _HomeDashboardInput;
}

@freezed
class HomeDashboardOutput extends BaseOutput with _$HomeDashboardOutput {
  const factory HomeDashboardOutput() = _HomeDashboardOutput;
}
