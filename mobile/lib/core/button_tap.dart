import 'package:flutter/widgets.dart';
import 'package:ludo/core/haptics.dart';

var _isTapTaken = false;

// [tap] of a button or a tap area: it vibrates, and no other tap counts until the screen shows what it did. Else two quick taps, or two fingers, open a screen twice. Null stays null, so a disabled button stays disabled. Our own tap areas use `Tappable`.
VoidCallback? buttonTap(VoidCallback? tap) => tap == null
    ? null
    : () {
        if (_isTapTaken) return;
        _isTapTaken = true;
        WidgetsBinding.instance
          ..addPostFrameCallback((_) => _isTapTaken = false)
          ..ensureVisualUpdate();
        haptic();
        tap();
      };
