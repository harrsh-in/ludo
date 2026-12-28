import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// A spinner with a few words, shown while the server is waited for. It fades in, so an answer at once shows no flash of it. It stands still when the phone asks for no animations.
class WaitingNote extends StatelessWidget {
  const WaitingNote(this.words, {this.isLine = false, super.key});

  final String words;
  // Small and on one line, beside what stays on screen.
  final bool isLine;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.muted;
    final size = isLine ? space12 : largeIconSize;
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: 0, end: 1),
      duration: slideDuration,
      builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
      child: Flex(
        direction: isLine ? Axis.horizontal : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: isLine ? space8 : space12,
        children: [
          SizedBox.square(
            dimension: size,
            child: CircularProgressIndicator(
              value: MediaQuery.disableAnimationsOf(context) ? 0.75 : null,
              strokeWidth: isLine ? activeOutlineWidth : space4,
            ),
          ),
          Text(
            words,
            style: (isLine ? captionStyle : headingStyle).copyWith(
              color: muted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
