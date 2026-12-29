import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/seat_colors.dart';
import 'package:ludo/engine/seat_color.dart';
import 'package:material_ui/material_ui.dart';

import 'contrast.dart';

void main() {
  for (final brightness in Brightness.values) {
    test('every ${brightness.name} color can be read where it is used', () {
      final colors = AppColors.of(brightness);
      final AppColors(:background, :surface, :subtle) = colors;
      void expectRatio(double ratio, List<Color> inks, List<Color> fills) {
        for (final ink in inks) {
          for (final fill in fills) {
            expect(
              contrast(ink, fill),
              greaterThanOrEqualTo(ratio),
              reason: '$ink on $fill',
            );
          }
        }
      }

      // Text: 4.5:1.
      expectRatio(
        4.5,
        [colors.text, colors.muted, colors.faint],
        [background, surface, subtle],
      );
      expectRatio(4.5, [colors.onHighlight], [colors.highlight]);
      expectRatio(4.5, [colors.error], [background, surface]);
      // Names, notes and prompts on the tint of a seat.
      expectRatio(
        4.5,
        [colors.text, colors.muted],
        [for (final color in SeatColor.values) color.tintOn(surface)],
      );
      // Outlines and shapes: 3:1.
      expectRatio(3, [colors.highlight, colors.border], [background, surface]);
      // A token stands out by its dark stroke on light surfaces and by its white ring on dark ones.
      expectRatio(
        3,
        [brightness == Brightness.light ? boardBorder : boardSurface],
        [background, surface],
      );
    });
  }
}
