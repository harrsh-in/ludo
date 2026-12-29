import 'package:ludo/core/online/game_code.dart';

// The name of an online game in its address.
const matchParameter = 'matchId';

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
  onlineMatch('/online/:$matchParameter');

  const AppRoute(this.path);

  final String path;
}
