import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'article_opening_event.freezed.dart';

abstract class ArticleOpeningEvent extends BaseBlocEvent {
  const ArticleOpeningEvent();
}

@freezed
class ArticleOpeningPageInitiated extends ArticleOpeningEvent
    with _$ArticleOpeningPageInitiated {
  const factory ArticleOpeningPageInitiated({
    required String url,
    required String articleId,
    required String domain,
    String? via,
  }) = _ArticleOpeningPageInitiated;
}

class ArticleOpeningRetried extends ArticleOpeningEvent {
  const ArticleOpeningRetried();
}

/// "Mở trang gốc" ở lời báo quá 8 giây: vào RD-02 ngay, trang tải tiếp.
class ArticleOpeningSkipped extends ArticleOpeningEvent {
  const ArticleOpeningSkipped();
}
