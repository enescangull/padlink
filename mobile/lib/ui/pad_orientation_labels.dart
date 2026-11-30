import 'package:flutter/material.dart';

import '../gestures/trackpad_gestures.dart';
import '../l10n/app_localizations.dart';

String padOrientationLabel(AppLocalizations l, PadOrientation o) => switch (o) {
      PadOrientation.portrait => l.orientationPortrait,
      PadOrientation.landscapePortRight => l.orientationPortRight,
      PadOrientation.landscapePortLeft => l.orientationPortLeft,
    };

IconData padOrientationIcon(PadOrientation o) => switch (o) {
      PadOrientation.portrait => Icons.stay_current_portrait_rounded,
      PadOrientation.landscapePortRight => Icons.rotate_left_rounded,
      PadOrientation.landscapePortLeft => Icons.rotate_right_rounded,
    };
