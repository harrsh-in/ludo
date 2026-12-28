import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/board_mark.dart';
import 'package:ludo/core/widgets/name_form.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:material_ui/material_ui.dart';

// The first start: asks for the name of the profile.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef widgetRef,
    String name,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final notifier = widgetRef.read(playerNameProvider.notifier);
    if (await saveOrTell(messenger, () => notifier.save(name))) {
      // The router leaves this screen, for Home or for the link that opened the app.
      router.refresh();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef widgetRef) => AppScreen(
    children: [
      const BoardMark(
        die: DieView(value: 5, rollTime: null, size: dieSize, angled: true),
      ),
      const Text(
        'What is your name?',
        style: titleStyle,
        textAlign: TextAlign.center,
      ),
      Text(
        'Other players see it on the board.',
        style: labelStyle.copyWith(color: context.colors.muted),
        textAlign: TextAlign.center,
      ),
      NameForm(onSave: (name) => _save(context, widgetRef, name)),
    ],
  );
}
