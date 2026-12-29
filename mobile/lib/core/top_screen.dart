import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// The address of the screen on top, null until the first one opens. The router writes it. Screens read it here, as the router imports every screen.
final topScreenProvider = Provider<ValueNotifier<String?>>((providerRef) {
  final address = ValueNotifier<String?>(null);
  providerRef.onDispose(address.dispose);
  return address;
});
