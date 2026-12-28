import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/online/person.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:material_ui/material_ui.dart';

// The question before the host removes a player. [message] says what happens to the seat.
Future<void> askToRemove(
  BuildContext context,
  WidgetRef widgetRef,
  String matchId,
  Person person, {
  required String message,
}) async {
  final isRemoving = await askToConfirm(
    context,
    title: 'Remove ${person.name}?',
    message: message,
    confirmLabel: 'Remove',
  );
  if (isRemoving && context.mounted) {
    widgetRef.read(roomProvider(matchId).notifier).removePlayer(person.id);
  }
}
