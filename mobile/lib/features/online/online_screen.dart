import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/features/online/join_form.dart';
import 'package:ludo/features/online/my_match_provider.dart';
import 'package:material_ui/material_ui.dart';

// Play Online: make a game, or join one by its code (docs/LUDO_UI_SPEC.md section 8).
class OnlineScreen extends ConsumerStatefulWidget {
  const OnlineScreen({this.code, super.key});

  // The code of the link that opened this screen.
  final String? code;

  @override
  ConsumerState<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends ConsumerState<OnlineScreen> {
  var _isBusy = false;

  @override
  void initState() {
    super.initState();
    // After the first frame, as _open looks up the widgets around this one.
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(_signIn));
  }

  // Signs in with Play Games, so a new phone gets back its name and its running game.
  Future<String?> _signIn(String name) async {
    final notifier = ref.read(playerNameProvider.notifier);
    final found = await signInWithPlayGames(name);
    if (found == null) return null;
    if (found != name) await notifier.save(found);
    return currentMatch();
  }

  // [request] gives the game to open, if there is one. Back from there goes Home.
  Future<void> _open(Future<String?> Function(String name) request) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    setState(() => _isBusy = true);
    try {
      final matchId = await request(ref.read(playerNameProvider) ?? '');
      // Back was pressed meanwhile. The game is made all the same, and Home asked too early to know.
      if (!mounted) return providers.invalidate(myMatchProvider);
      if (matchId == null) return setState(() => _isBusy = false);
      context.pushReplacementNamed(
        AppRoute.onlineMatch.name,
        pathParameters: {'matchId': matchId},
      );
    } on Exception catch (error) {
      tell(messenger, failureWords(error));
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppScreen(
    appBar: const BackBar(Text(playOnlineTitle)),
    children: [
      MainButton(
        'Create Game',
        onPressed: _isBusy ? null : () => _open(createMatch),
      ),
      JoinForm(
        // A second link fills the field anew.
        key: ValueKey(widget.code),
        code: widget.code,
        onJoin: _isBusy
            ? null
            : (code) => _open((name) => joinMatch(name, code)),
      ),
    ],
  );
}
