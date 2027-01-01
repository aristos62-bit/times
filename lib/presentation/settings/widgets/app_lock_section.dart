/// Dumb switch κλειδώματος (§2.3 · 30-09-2026).
///
/// Ακριβές σχήμα `SwitchListTile` (precedent `home_customization_section`
/// — `dense` + zero padding + title + subtitle, built-in semantics/
/// theme/responsive δωρεάν). Consumer (§2.0): support-status (`Q4` — κρυφό
/// όταν unsupported) + enabled state + callbacks στον controller· ΚΑΝΕΝΑ
/// business logic εδώ (auth/persist στον `AppLockController`).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_messages.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/logging/app_logger.dart';
import '../../../data/providers/app_lock_providers.dart';
import '../../shared/controller_op_runner.dart';

/// Switch «Κλείδωμα εφαρμογής» για την κάρτα «Ασφάλεια».
class AppLockSection extends ConsumerWidget {
  const AppLockSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final support = ref.watch(appLockSupportProvider);
    final lock = ref.watch(appLockProvider);
    // Q4: χωρίς υποστήριξη η κάρτα κρύβεται (όχι disabled — δεν υπάρχει
    // καν η δυνατότητα, pattern desktop-scan). Loading/error → επίσης
    // κρυφό (fail-safe UI· το σφάλμα πάει μόνο στο log).
    return support.when(
      data: (supported) {
        if (!supported) return const SizedBox.shrink();
        return SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(AppStrings.appLockEnableLabel),
          subtitle: const Text(AppStrings.appLockEnableSubtitle),
          value: lock.enabled,
          // Feedback μέσω `runControllerOp` (pattern editors §2.3): ok →
          // success snackbar· error (σφάλμα πλατφόρμας) → error snackbar·
          // ακύρωση χρήστη → σιωπή (fix 30-09: τίποτα αθόρυβο).
          onChanged: (value) => runControllerOp(
            context,
            () => value
                ? ref
                    .read(appLockProvider.notifier)
                    .requestEnable(AppStrings.appLockReason)
                : ref
                    .read(appLockProvider.notifier)
                    .requestDisable(AppStrings.appLockReason),
            value
                ? AppMessages.appLockEnabled
                : AppMessages.appLockDisabled,
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) {
        AppLogger.error(
          LogTag.ui,
          'Έλεγχος υποστήριξης κλειδώματος απέτυχε',
          e,
          s,
        );
        return const SizedBox.shrink();
      },
    );
  }
}
