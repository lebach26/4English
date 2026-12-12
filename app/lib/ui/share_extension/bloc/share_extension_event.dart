import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'share_extension_event.freezed.dart';

abstract class ShareExtensionEvent extends BaseBlocEvent {
  const ShareExtensionEvent();
}

@freezed
class ShareExtensionPageInitiated extends ShareExtensionEvent with _$ShareExtensionPageInitiated {
  const factory ShareExtensionPageInitiated() = _ShareExtensionPageInitiated;
}
