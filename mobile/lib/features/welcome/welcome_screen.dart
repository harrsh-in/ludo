import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/board_mark.dart';
import 'package:ludo/core/widgets/name_form.dart';
import 'package:ludo/features/game/die_view.dart';
import 'package:material_ui/material_ui.dart';

// The first start: asks to link Play Games, then for the name of the profile.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  String? _playGamesName;

  @override
  void initState() {
    super.initState();
    _askPlayGames();
  }

  Future<void> _askPlayGames() async {
    final name = await askPlayGamesName();
    if (name == null || !mounted) return;
    // As long as a name can be.
    setState(
      () =>
          _playGamesName = name.characters.take(playerNameMaxLength).toString(),
    );
  }

  Future<void> _save(String name) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final notifier = ref.read(playerNameProvider.notifier);
    if (await saveOrTell(messenger, () => notifier.save(name))) {
      // The router leaves this screen, for Home or for the link that opened the app.
      router.refresh();
    }
  }

  @override
  Widget build(BuildContext context) => AppScreen(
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
      NameForm(initialName: _playGamesName, onSave: _save),
    ],
  );
}
