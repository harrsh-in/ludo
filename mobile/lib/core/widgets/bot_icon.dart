import 'package:ludo/core/layout.dart';
import 'package:ludo/core/widgets/bot_painter.dart';
import 'package:material_ui/material_ui.dart';

// The one mark of a bot. It takes space as an Icon does, also where more is given.
class BotIcon extends StatelessWidget {
  const BotIcon({
    required this.color,
    this.size = largeIconSize,
    this.outline,
    super.key,
  });

  final double size;
  final Color color;
  final Color? outline;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Center(
      child: CustomPaint(
        size: Size.square(size),
        painter: BotPainter(color, outline: outline),
      ),
    ),
  );
}
