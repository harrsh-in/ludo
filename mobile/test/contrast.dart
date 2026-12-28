import 'dart:math';

import 'package:material_ui/material_ui.dart';

// WCAG contrast ratio.
double contrast(Color first, Color second) {
  final lights = [first.computeLuminance(), second.computeLuminance()];
  return (lights.reduce(max) + 0.05) / (lights.reduce(min) + 0.05);
}
