import 'package:flutter/widgets.dart';

// Whether every part of [address] can be decoded. A link can hold anything, and go_router throws on a part that cannot, such as "%FF".
bool isReadable(Uri address) {
  try {
    // Both decode what they give.
    address
      ..pathSegments
      ..queryParameters;
    return true;
  } on FormatException {
    return false;
  }
}

// Opens Home for a link that cannot be read and comes while the app is open. It has to be added before go_router adds its own observer, which would throw.
class BrokenLinkGuard with WidgetsBindingObserver {
  BrokenLinkGuard(this._openHome);

  final VoidCallback _openHome;

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    if (isReadable(routeInformation.uri)) return false;
    _openHome();
    return true;
  }
}
