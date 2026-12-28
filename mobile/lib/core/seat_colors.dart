import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The board and its tokens look the same in both themes, like a cardboard board (docs/LUDO_UI_SPEC.md section 2).
const boardSurface = Color(0xFFFFFFFF);
const boardBorder = Color(0xFF2B2B2B);

extension SeatPaint on SeatColor {
  Color get paint => switch (this) {
    SeatColor.red => const Color(0xFFDC2626),
    SeatColor.green => const Color(0xFF16A34A),
    SeatColor.yellow => const Color(0xFFEAB308),
    SeatColor.blue => const Color(0xFF2563EB),
  };
}
