import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/play_games.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/settings/setting_row.dart';
import 'package:material_ui/material_ui.dart';

const signedInMessage = 'Signed in to Play Games.';
const signInFailedMessage = 'Could not sign in to Play Games.';
// The game controller of Google Play, which its branding rules ask for on what signs in: https://developer.android.com/games/pgs/branding
const _controller = 'assets/images/play_games.png';

final isPlayGamesSignedInProvider = FutureProvider.autoDispose<bool>(
  (_) => isPlayGamesSignedIn(),
);

// Signs in to Play Games, for a person who closed Google's screen (user choice). Shown only while signed out.
class PlayGamesSetting extends StatelessWidget {
  const PlayGamesSetting({super.key});

  Future<void> _signIn(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    final isSignedIn = await askPlayGamesName() != null;
    providers.invalidate(isPlayGamesSignedInProvider);
    tell(messenger, isSignedIn ? signedInMessage : signInFailedMessage);
  }

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: () => _signIn(context),
    child: SettingRow(
      'Sign in with Play Games',
      trailing: Image.asset(
        _controller,
        width: mediumIconSize,
        height: mediumIconSize,
        color: context.colors.text,
        excludeFromSemantics: true,
      ),
    ),
  );
}
