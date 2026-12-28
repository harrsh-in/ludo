import 'package:material_ui/material_ui.dart';

// Light and shade of the board. The light comes from above. Kept soft: no glass shine and no blurred shadows, except the die's (user choice).
extension Shade on Color {
  Color lit(double amount) =>
      Color.alphaBlend(Colors.white.withValues(alpha: amount), this);

  Color shaded(double amount) =>
      Color.alphaBlend(Colors.black.withValues(alpha: amount), this);

  // The thin solid side below a board or a tile on it. A pale one takes a softer side, or it reads as a grey bar.
  Color get lip => shaded(computeLuminance() > 0.5 ? 0.15 : 0.3);
}
