import 'package:ludo/core/layout.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

// The board and its tokens look the same in both themes, like a cardboard board (docs/LUDO_UI_SPEC.md section 2).
const boardSurface = Color(0xFFFFFFFF);
const boardBorder = Color(0xFF2B2B2B);
const starGrey = Color(0xFFD1D5DB);
const dieFace = Color(0xFFF8F3EA);
const dieShade = Color(0xFF8C7B68);
const dicePip = Color(0xFF1E1A1B);

extension SeatPaint on SeatColor {
  Color get paint => switch (this) {
    SeatColor.red => const Color(0xFFE93323),
    SeatColor.green => const Color(0xFF428A24),
    SeatColor.yellow => const Color(0xFFF8DF4B),
    SeatColor.blue => const Color(0xFF4A97E8),
  };

  // The soft background of what belongs to this seat's turn.
  Color tintOn(Color surface) =>
      Color.alphaBlend(paint.withValues(alpha: 0.14), surface);

  // A box on [surface], lit in the color of this seat: for its turn, and for its row.
  BoxDecoration litBoxOn(Color surface) => BoxDecoration(
    color: tintOn(surface),
    borderRadius: corners,
    border: Border.all(color: paint, width: boldOutlineWidth),
  );
}
