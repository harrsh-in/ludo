import 'package:ludo/core/player_name.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:material_ui/material_ui.dart';

// Where the name of a person is typed. It has no box of its own, and a tap selects the name, so typing replaces it.
class NameField extends StatelessWidget {
  const NameField({
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    selectAllOnFocus: true,
    maxLength: playerNameMaxLength,
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.done,
    style: headingStyle,
    decoration: InputDecoration(hintText: hint, counterText: ''),
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
}
