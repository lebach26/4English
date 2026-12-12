import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

import '../../domain.dart';

part 'news_list_use_case.freezed.dart';

@Injectable()
class NewsListUseCase extends BaseFutureUseCase<NewsListInput, NewsListOutput> {
  const NewsListUseCase(this._repository);

  final Repository _repository;

  @protected
  @override
  Future<NewsListOutput> buildUseCase(NewsListInput input) async {
    // TODO: goi repository va tra ve Output
    return const NewsListOutput();
  }
}

@freezed
class NewsListInput extends BaseInput with _$NewsListInput {
  const factory NewsListInput() = _NewsListInput;
}

@freezed
class NewsListOutput extends BaseOutput with _$NewsListOutput {
  const factory NewsListOutput() = _NewsListOutput;
}
