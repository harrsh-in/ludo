import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/board_mark_painter.dart';
import 'package:material_ui/material_ui.dart';

// The small classic icon of the game.
class BoardMark extends StatelessWidget {
  const BoardMark({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(
    size: Size.square(boardMarkSize),
    painter: BoardMarkPainter(),
  );
}
