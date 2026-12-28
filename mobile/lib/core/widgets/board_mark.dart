import 'dart:math';

import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/board_frame.dart';
import 'package:ludo/core/widgets/board_painter.dart';
import 'package:material_ui/material_ui.dart';

// How far the board leans back, in radians.
const _tilt = 0.7;

// The mark of the game: the board lying back on the table, with the [die] standing on it.
class BoardMark extends StatelessWidget {
  const BoardMark({required this.die, super.key});

  final Widget die;

  @override
  Widget build(BuildContext context) {
    final (smallest, biggest) = boardMarkSizes;
    final size = (MediaQuery.sizeOf(context).height * 0.18).clamp(
      smallest,
      biggest,
    );
    final dieEdge = size * 0.3;
    return SizedBox(
      width: size,
      // A board that leans back is less high than it is wide.
      height: size * 0.85,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          OverflowBox(
            minHeight: size,
            maxHeight: size,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateX(-_tilt),
              child: const BoardFrame(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: BoardPainter(),
                ),
              ),
            ),
          ),
          Transform.translate(
            // The die stands on the middle of the board, so its own middle is half its edge higher.
            offset: Offset(0, -sin(_tilt) * dieEdge / 2),
            child: SizedBox.square(
              dimension: dieEdge,
              child: FittedBox(child: die),
            ),
          ),
        ],
      ),
    );
  }
}
