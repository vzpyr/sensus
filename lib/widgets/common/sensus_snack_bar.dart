import 'package:flutter/material.dart';

import '../../services/snack_bar_settings.dart';

class SensusSnackBar extends SnackBar {
  SensusSnackBar({
    super.key,
    required super.content,
    super.backgroundColor,
    super.elevation,
    super.margin,
    super.padding,
    super.width,
    super.shape,
    super.hitTestBehavior,
    super.behavior,
    SnackBarAction? action,
    super.actionOverflowThreshold,
    super.showCloseIcon,
    super.closeIconColor,
    Duration? duration,
    super.animation,
    super.onVisible,
    super.dismissDirection,
    super.clipBehavior,
    bool? persist,
  }) : super(
         action: action,
         duration: SnackBarSettings.autoDismiss.value
             ? Duration(seconds: SnackBarSettings.durationSeconds.value)
             : (duration ?? const Duration(seconds: 4)),
         persist: SnackBarSettings.autoDismiss.value
             ? false
             : (persist ?? action != null),
       );
}
