import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:ludo/core/widgets/name_field.dart';
import 'package:material_ui/material_ui.dart';

// The name of the player and the button that saves it. A blank name cannot be saved.
class NameForm extends StatefulWidget {
  const NameForm({required this.onSave, this.initialName, super.key});

  final String? initialName;
  final ValueChanged<String> onSave;

  @override
  State<NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<NameForm> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void didUpdateWidget(NameForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A name that comes late fills the field only while nothing is typed.
    if (widget.initialName case final name?
        when name != oldWidget.initialName && _controller.text.isEmpty) {
      _controller.value = TextEditingValue(
        text: name,
        selection: TextSelection.collapsed(offset: name.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_controller.text.trim().isNotEmpty) widget.onSave(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: space12,
      children: [
        DecoratedBox(
          decoration: outlinedBox(colors),
          child: Padding(
            padding: const EdgeInsets.all(space14),
            child: NameField(
              controller: _controller,
              hint: 'Your name',
              autofocus: true,
              onSubmitted: (_) => _save(),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (_, value, _) => MainButton(
            'Save name',
            onPressed: value.text.trim().isEmpty ? null : _save,
          ),
        ),
      ],
    );
  }
}
