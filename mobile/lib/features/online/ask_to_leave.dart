import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:material_ui/material_ui.dart';

// Back in an online game under way. The seat stays, so the player can return.
Future<void> askToLeave(BuildContext context) async {
  final isLeaving = await askToLeaveGame(
    context,
    'A bot plays for you till you return.',
  );
  if (isLeaving && context.mounted) context.goNamed(AppRoute.home.name);
}
