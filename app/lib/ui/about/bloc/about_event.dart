import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../base/bloc/base_bloc_event.dart';

part 'about_event.freezed.dart';

abstract class AboutEvent extends BaseBlocEvent {
  const AboutEvent();
}

@freezed
class AboutPageInitiated extends AboutEvent with _$AboutPageInitiated {
  const factory AboutPageInitiated() = _AboutPageInitiated;
}
