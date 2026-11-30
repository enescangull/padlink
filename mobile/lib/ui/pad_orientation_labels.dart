import 'package:flutter/material.dart';

import '../gestures/trackpad_gestures.dart';
import '../l10n/app_localizations.dart';

String padOrientationLabel(AppLocalizations l, PadOrientation o) => switch (o) {
      PadOrientation.portrait => l.orientationPortrait,
      PadOrientation.landscapePortRight => l.orientationPortRight,
      PadOrientation.landscapePortLeft => l.orientationPortLeft,
    };

/// Mac ekranının üst kenarına denk gelen pad kenarı ([PadOrientation.rotate] ile tutarlı).
Alignment padUpEdge(PadOrientation o) => switch (o) {
      PadOrientation.portrait => Alignment.topCenter,
      PadOrientation.landscapePortRight => Alignment.centerRight,
      PadOrientation.landscapePortLeft => Alignment.centerLeft,
    };

/// Yukarı bakan oku [padUpEdge] kenarına çeviren dönüş (tur cinsinden).
double padUpTurns(PadOrientation o) => switch (o) {
      PadOrientation.portrait => 0,
      PadOrientation.landscapePortRight => 0.25,
      PadOrientation.landscapePortLeft => -0.25,
    };

IconData padOrientationIcon(PadOrientation o) => switch (o) {
      PadOrientation.portrait => Icons.stay_current_portrait_rounded,
      PadOrientation.landscapePortRight => Icons.rotate_left_rounded,
      PadOrientation.landscapePortLeft => Icons.rotate_right_rounded,
    };
