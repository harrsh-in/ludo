import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:material_ui/material_ui.dart';

// Back in an online game. The seat stays, so the player can return.
Future<void> askToLeave(BuildContext context) async {
  final isLeaving = await askToConfirm(
    context,
    title: leaveQuestion,
    message: 'You can return from Home. Till then, a bot plays your turns.',
    confirmLabel: 'Leave',
  );
  if (isLeaving && context.mounted) context.goNamed(AppRoute.home.name);
}
