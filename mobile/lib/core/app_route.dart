// Every address of the app. Screens open one by its name (`pushNamed`), so go_router builds and checks the address.
enum AppRoute {
  home('/');

  const AppRoute(this.path);

  final String path;
}
