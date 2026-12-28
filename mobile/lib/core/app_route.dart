// Every address of the app. Screens open one by its name (`pushNamed`), so go_router builds and checks the address.
enum AppRoute {
  home('/'),
  welcome('/welcome'),
  newGame('/new-game'),
  game('/game'),
  settings('/settings'),
  online('/online'),
  onlineMatch('/online/:matchId');

  const AppRoute(this.path);

  final String path;
}
