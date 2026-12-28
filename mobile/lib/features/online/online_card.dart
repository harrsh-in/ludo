import 'package:ludo/core/layout.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/app_card.dart';
import 'package:material_ui/material_ui.dart';

// One of the two things to do on Play Online, under its title.
class OnlineCard extends StatelessWidget {
  const OnlineCard(this.title, {required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: space8),
      child: Column(
        spacing: space12,
        children: [
          Text(title, style: headingStyle, textAlign: TextAlign.center),
          ...children,
        ],
      ),
    ),
  );
}
