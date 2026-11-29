import 'package:flutter/material.dart';

import '../gestures/trackpad_gestures.dart';

String padOrientationLabel(PadOrientation o) => switch (o) {
      PadOrientation.portrait => 'Dikey',
      PadOrientation.landscapePortRight => 'Yatay · şarj girişi sağda',
      PadOrientation.landscapePortLeft => 'Yatay · şarj girişi solda',
    };

IconData padOrientationIcon(PadOrientation o) => switch (o) {
      PadOrientation.portrait => Icons.stay_current_portrait_rounded,
      PadOrientation.landscapePortRight => Icons.rotate_left_rounded,
      PadOrientation.landscapePortLeft => Icons.rotate_right_rounded,
    };
