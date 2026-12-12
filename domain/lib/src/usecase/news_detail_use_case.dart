import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'news_detail_use_case.freezed.dart';

@Injectable()
class NewsDetailUseCase extends BaseFutureUseCase<NewsDetailInput, NewsDetailOutput> {
  const NewsDetailUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<NewsDetailOutput> buildUseCase(NewsDetailInput input) async {
    // TODO: goi repository va tra ve Output
    return const NewsDetailOutput();
  }
}

@freezed
class NewsDetailInput extends BaseInput with _$NewsDetailInput {
  const factory NewsDetailInput() = _NewsDetailInput;
}

@freezed
class NewsDetailOutput extends BaseOutput with _$NewsDetailOutput {
  const factory NewsDetailOutput() = _NewsDetailOutput;
}
