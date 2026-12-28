import 'package:flutter/services.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/outlined_box.dart';
import 'package:ludo/core/text_styles.dart';
import 'package:ludo/core/widgets/main_button.dart';
import 'package:material_ui/material_ui.dart';

const _codeLength = 6;

// The code of a game someone else made, and the button that joins it.
class JoinForm extends StatefulWidget {
  const JoinForm({required this.onJoin, super.key});

  // Null while another request runs.
  final ValueChanged<String>? onJoin;

  @override
  State<JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<JoinForm> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  VoidCallback? get _join => switch (widget.onJoin) {
    final onJoin? when _controller.text.length == _codeLength => () => onJoin(
      _controller.text,
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) => Column(
    spacing: space12,
    children: [
      DecoratedBox(
        decoration: outlinedBox(context.colors),
        child: Padding(
          padding: const EdgeInsets.all(space14),
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: _codeLength,
            textAlign: TextAlign.center,
            style: titleStyle,
            decoration: const InputDecoration(
              hintText: 'Game code',
              counterText: '',
            ),
            onSubmitted: (_) => _join?.call(),
          ),
        ),
      ),
      ValueListenableBuilder(
        valueListenable: _controller,
        builder: (_, _, _) => MainButton('Join', onPressed: _join),
      ),
    ],
  );
}
