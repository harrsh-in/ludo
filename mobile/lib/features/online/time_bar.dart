import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// What is left of the time for a tap, running down. It stands still when the phone asks for no animations.
class TimeBar extends StatefulWidget {
  const TimeBar(this.timeLeft, {super.key});

  // As it was when this bar appeared.
  final Duration timeLeft;

  @override
  State<TimeBar> createState() => _TimeBarState();
}

class _TimeBarState extends State<TimeBar> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: tapTime,
    value: widget.timeLeft.inMilliseconds / tapTime.inMilliseconds,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.stop();
    } else {
      _time.reverse();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _time,
      builder: (context, _) => Row(
        spacing: space8,
        children: [
          Expanded(
            child: LinearProgressIndicator(
              value: _time.value,
              minHeight: space6,
              color: colors.highlight,
              backgroundColor: colors.subtle,
              borderRadius: corners,
            ),
          ),
          Text(
            '${(_time.value * tapTime.inSeconds).ceil()}s',
            style: captionStyle.copyWith(color: colors.muted),
          ),
        ],
      ),
    );
  }
}
