import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ludo/core/app_colors.dart';
import 'package:ludo/core/layout.dart';
import 'package:ludo/core/online/online_api.dart';
import 'package:ludo/core/online/online_words.dart';
import 'package:ludo/core/online/session.dart';
import 'package:ludo/core/save_or_tell.dart';
import 'package:ludo/core/widgets/confirm_dialog.dart';
import 'package:ludo/core/widgets/tappable.dart';
import 'package:ludo/features/settings/setting_row.dart';
import 'package:material_ui/material_ui.dart';

// Whether this phone has an online profile, which is when there is one to delete.
final hasProfileProvider = FutureProvider.autoDispose<bool>(
  (_) async => await readSession() != null,
);

// Deletes the online profile, after a question. Google Play asks for a way to it from inside the app.
class DeleteProfileSetting extends StatelessWidget {
  const DeleteProfileSetting({super.key});

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context);
    final isSure = await askToConfirm(
      context,
      title: 'Delete online profile?',
      message: 'Your online name and games are removed. The game on this phone stays.',
      confirmLabel: 'Delete',
    );
    if (!isSure) return;
    try {
      await deleteProfile();
      providers.invalidate(hasProfileProvider);
    } on Exception catch (error) {
      tell(messenger, failureWords(error));
    }
  }

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: () => _delete(context),
    child: SettingRow(
      'Delete online profile',
      trailing: Icon(
        Icons.delete_outline,
        size: smallIconSize,
        color: context.colors.error,
      ),
    ),
  );
}
