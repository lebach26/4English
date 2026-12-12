import 'package:domain/domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'vocab_book_event.freezed.dart';

abstract class VocabBookEvent extends BaseBlocEvent {
  const VocabBookEvent();
}

@freezed
class VocabBookPageInitiated extends VocabBookEvent
    with _$VocabBookPageInitiated {
  const factory VocabBookPageInitiated() = _VocabBookPageInitiated;
}

class VocabQueryChanged extends VocabBookEvent {
  const VocabQueryChanged(this.query);

  final String query;
}

/// Ứng dụng nhớ lựa chọn sắp xếp gần nhất (YC-8.3).
class VocabSortChanged extends VocabBookEvent {
  const VocabSortChanged(this.sort);

  final VocabSort sort;
}
