import 'package:material_ui/material_ui.dart';

import '../../features/settings/settings_providers.dart';

import '../layout/app_dialog_route.dart';
import '../theme/mornye_theme.dart';
import 'mornye_glass.dart';

/// Confirmation dialog with plain primary-coloured text buttons. Resolves to
/// `true` only when the user confirms (dismissing counts as cancel).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) => context.isMornye
        ? _MornyeAlert(
            title: title,
            body: body,
            confirmLabel: confirmLabel,
            cancelLabel: cancelLabel,
          )
        : AlertDialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(cancelLabel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
  );
  return confirmed ?? false;
}

/// iOS 26 style alert: a glass panel with a left-aligned title and message,
/// and full-width capsule buttons stacked under them, the confirming one first
/// and in the accent colour.
class _MornyeAlert extends StatelessWidget {
  const _MornyeAlert({
    required this.title,
    required this.body,
    required this.confirmLabel,
    required this.cancelLabel,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget button(String label, bool result, {required bool filled}) =>
        TextButton(
          onPressed: () => Navigator.pop(context, result),
          style: TextButton.styleFrom(
            shape: const StadiumBorder(),
            minimumSize: const Size.fromHeight(50),
            backgroundColor: filled
                ? scheme.primary
                : MornyeTheme.controlFill(context),
            foregroundColor: filled ? scheme.onPrimary : scheme.onSurface,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 17,
              fontWeight: filled ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        );
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: MornyeGlass.overlay(
          level: glassLevelOf(context),
          borderRadius: BorderRadius.circular(32),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            body,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 17,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  button(confirmLabel, true, filled: true),
                  const SizedBox(height: 8),
                  button(cancelLabel, false, filled: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
