import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/widgets/color_row.dart';
import 'package:ludo/core/widgets/show_app_sheet.dart';
import 'package:material_ui/material_ui.dart';

const pickColorWords = 'Pick a color';

// The sheet where a player picks a color. [row] is built again as what it watches changes, so colors taken meanwhile show.
Future<void> showColorSheet(
  BuildContext context,
  ColorRow Function(WidgetRef widgetRef) row,
) => showAppSheet(
  context,
  title: pickColorWords,
  builder: (_) => Consumer(builder: (_, widgetRef, _) => row(widgetRef)),
);
