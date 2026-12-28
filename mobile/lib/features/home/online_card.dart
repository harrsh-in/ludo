import 'package:go_router/go_router.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/app_route.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:material_ui/material_ui.dart';

// The way back to the open online game. It is as tall as the button whose place it takes.
class OnlineCard extends StatelessWidget {
  const OnlineCard(this.matchId, {super.key});

  final String matchId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tappable(
      onTap: () => context.pushNamed(
        AppRoute.onlineMatch.name,
        pathParameters: {'matchId': matchId},
      ),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: buttonHeight),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: space8),
        decoration: outlinedBox(colors),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your online game',
              style: captionStyle.copyWith(color: colors.muted),
              textAlign: TextAlign.center,
            ),
            const Text('Return', style: headingStyle),
          ],
        ),
      ),
    );
  }
}
