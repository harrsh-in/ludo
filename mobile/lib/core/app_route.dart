import 'package:ludo/core/online/game_code.dart';

// Every address of the app. Screens open one by its name (`pushNamed`), so go_router builds and checks the address.
enum AppRoute {
  home('/'),
  welcome('/welcome'),
  newGame('/new-game'),
  game('/game'),
  settings('/settings'),
  online('/online'),
  // Also the path of a link to a game (api/nginx/ludo.conf and AndroidManifest.xml).
  join('/join/:$codeParameter'),
  onlineMatch('/online/:matchId');

  const AppRoute(this.path);

  final String path;
}
