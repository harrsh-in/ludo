import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/features/game/game_provider.dart';
import 'package:ludo/features/game/turn_text.dart';
import 'package:material_ui/material_ui.dart';

// A short word over the board about what just happened. It never takes a tap.
class StatusPill extends ConsumerStatefulWidget {
  const StatusPill({super.key});

  @override
  ConsumerState<StatusPill> createState() => _StatusPillState();
}

class _StatusPillState extends ConsumerState<StatusPill> {
  ({String text, bool isQuiet})? _message;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _show(({String text, bool isQuiet}) message) {
    _timer?.cancel();
    setState(() => _message = message);
    _timer = Timer(pillDuration, () => setState(() => _message = null));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(gameProvider, (before, now) {
      if (before == null) return;
      if (pillOf(before, now) case final message?
          when !message.isQuiet || _message == null) {
        _show(message);
      }
    });
    final colors = context.colors;
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: fadeDuration,
        child: switch (_message) {
          (:final text, :final isQuiet) => Container(
            key: ValueKey(text),
            margin: const EdgeInsets.symmetric(horizontal: space8),
            padding: const EdgeInsets.symmetric(
              horizontal: space16,
              vertical: space8,
            ),
            decoration: outlinedBox(colors),
            child: Semantics(
              liveRegion: true,
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: isQuiet
                    ? hintStyle.copyWith(color: colors.muted)
                    : headingStyle.copyWith(color: colors.text),
              ),
            ),
          ),
          null => const SizedBox.shrink(),
        },
      ),
    );
  }
}
