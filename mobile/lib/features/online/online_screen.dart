import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/online/play_integrity.dart';
import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/app_screen.dart';
import 'package:ludo/core/widgets/back_bar.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/panel.dart';
import 'package:ludo/core/widgets/waiting_note.dart';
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
  // What is being waited for, while the server is asked.
  String? _waitingFor;

  @override
  void initState() {
    super.initState();
    // For a sign in or a sign up from here.
    prepareIntegrity();
    // After the first frame, as _open looks up the widgets around this one.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _open('Signing in...', _signIn),
    );
  }

  // Signs in with Play Games, so a new phone gets back its name and its running game.
  Future<String?> _signIn(String name) async {
    final notifier = ref.read(playerNameProvider.notifier);
    final found = await signInWithPlayGames(name);
    if (found == null) return null;
    if (found != name) await notifier.save(found);
    return (await currentMatch())?.matchId;
  }

  // The server keeps one open game for each person. With a yes, that one is quit and [request] is made again.
  Future<String?> Function(String name) _inPlaceOfOpen(
    Future<String> Function(String name) request,
  ) => (name) async {
    try {
      return await request(name);
    } on ApiError catch (error) {
      if (error.code != ApiError.inAMatch) rethrow;
      final open = await currentMatch();
      if (open != null) {
        if (!mounted) return null;
        final isSure = await askToStartNew(
          context,
          onlineQuitWords(isStarted: open.isStarted, isHost: open.isHost),
        );
        if (!isSure) return null;
        await leaveMatch();
      }
      return request(name);
    }
  };

  // [request] gives the game to open, if there is one. Back from there goes Home. [words] say what it is doing.
  Future<void> _open(
    String words,
    Future<String?> Function(String name) request,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _waitingFor = words);
    try {
      final matchId = await request(ref.read(playerNameProvider) ?? '');
      // Back was pressed meanwhile. The game is made all the same, and Home asked too early to know.
      if (!mounted) return providers.invalidate(myMatchProvider);
      if (matchId == null) return setState(() => _waitingFor = null);
      context.pushReplacementNamed(
        AppRoute.onlineMatch.name,
        pathParameters: {matchParameter: matchId},
      );
    } on Exception catch (error) {
      tell(messenger, failureWords(error));
      if (mounted) setState(() => _waitingFor = null);
    }
  }

  @override
  Widget build(BuildContext context) => AppScreen(
    appBar: const BackBar(Text(playOnlineTitle)),
    children: [
      if (_waitingFor case final words?) WaitingNote(words),
      // Kept while out of sight, so a typed code is still there after a failure.
      Visibility(
        visible: _waitingFor == null,
        maintainState: true,
        child: Column(
          spacing: space24,
          children: [
            Panel(
              title: 'Create a new game',
              children: [
                MainButton(
                  'Create Game',
                  onPressed: () =>
                      _open('Making your game...', _inPlaceOfOpen(createMatch)),
                ),
              ],
            ),
            JoinForm(
              // A second link fills the field anew.
              key: ValueKey(widget.code),
              code: widget.code,
              onJoin: (code) => _open(
                'Joining the game...',
                _inPlaceOfOpen((name) => joinMatch(name, code)),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
