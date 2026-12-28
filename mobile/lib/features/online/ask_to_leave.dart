import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/features/online/room_provider.dart';
import 'package:material_ui/material_ui.dart';

// Back in an online game: go for now, or give the seat up. [message] says what each does.
Future<void> askToLeave(
  BuildContext context,
  WidgetRef widgetRef,
  String matchId, {
  required String message,
}) async {
  final choice = await askToChoose(
    context,
    title: leaveQuestion,
    message: message,
    actions: ['Leave', 'Leave for good'],
  );
  if (choice == null || !context.mounted) return;
  if (choice == 0) return context.goNamed(AppRoute.home.name);
  // The screen closes when the server has let go of the seat.
  if (!widgetRef.read(roomProvider(matchId).notifier).leaveForGood()) {
    tell(ScaffoldMessenger.of(context), onlineWords(ApiError.noNetwork));
  }
}
