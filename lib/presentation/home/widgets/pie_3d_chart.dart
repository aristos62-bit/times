/// SPoT widget: γενική πίτα με 3D-εφέ + legend δεξιά (§2.1 · Φάση 5 Βήμα 4).
///
/// Το `fl_chart` ΔΕΝ έχει 3D (evidence pub cache 25-09) → custom
/// `Pie3dPainter` (tilt + πάχος φέτας), 0 νέα packages. Labels ΠΑΝΤΑ δεξιά
/// (στήλη, όχι overlay — §1.4). Auto-size μέσω `LayoutBuilder`: στενό
/// container → `ChartFallbackTable` (όχι overflow/μικροσκοπική πίτα).
/// Χρώματα ΜΟΝΟ από `AppColors` (SPoT, dark-safe §1.5) — καμία raw τιμή.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/chart_totals.dart';
import '../../shared/currency_text_field.dart';
import '../../shared/percent_formatter.dart';
import 'chart_fallback_table.dart';

/// Ζωγραφίζει την πίτα: στοιβαγμένα τόξα (βάθος) + κεκλιμένοι τομείς.
///
/// Συντεταγμένες ελλειπτικές (γωνία 0 = +x, φορά ωρολογιακή όπως το canvas).
/// `fractions` (0..1, άθροισμα > 0) + `colors` (ίδιο μήκος).
class Pie3dPainter extends CustomPainter {
  Pie3dPainter({
    required this.fractions,
    required this.colors,
    required this.depthRatio,
    required this.tiltRatio,
  });

  final List<double> fractions;
  final List<Color> colors;
  final double depthRatio;
  final double tiltRatio;

  /// Σκοτεινιάζει το [color] κατά [amount] (0..1) — πλευρά/βάση 3D.
  static Color darken(Color color, [double amount = 0.15]) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Σημείο έλλειψης (κέντρο [center], ακτίνες [rx]/[ry]) στη [angle].
  static Offset ellipsePoint(
    Offset center,
    double rx,
    double ry,
    double angle,
  ) =>
      Offset(
        center.dx + rx * math.cos(angle),
        center.dy + ry * math.sin(angle),
      );

  /// Γεωμετρία πίτας για δοσμένο [size]: fit min(πλάτος, ύψος) + κεντράρισμα.
  ///
  /// Επιστρέφει `null` όταν οι διαστάσεις/κλίση δεν δίνουν θετικές ακτίνες
  /// (ασφαλής επιστροφή χωρίς σχεδίαση). Pure — ελέγξιμο σε unit tests.
  @visibleForTesting
  static ({double rx, double ry, Offset topCenter, Offset bottomCenter})?
      layoutOf(Size size, double depthRatio, double tiltRatio) {
    if (size.width <= 0 || size.height <= 0 || tiltRatio <= 0) return null;
    final depth = size.height * depthRatio;
    final rx = math.min(
      size.width * AppConstants.pieHorizontalFitRatio / 2,
      (size.height * AppConstants.pieVerticalFitRatio - depth) /
          (2 * tiltRatio),
    );
    final ry = rx * tiltRatio;
    if (rx <= 0 || ry <= 0) return null;
    final cx = size.width / 2;
    final cyTop = (size.height - depth) / 2;
    return (
      rx: rx,
      ry: ry,
      topCenter: Offset(cx, cyTop),
      bottomCenter: Offset(cx, cyTop + depth),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final total = fractions.fold<double>(0, (acc, f) => acc + f);
    if (fractions.isEmpty || total <= 0 || colors.isEmpty) return;
    final layout = layoutOf(size, depthRatio, tiltRatio);
    if (layout == null) return;
    final (:rx, :ry, :topCenter, :bottomCenter) = layout;

    // Ασφαλιστικό όριο έναντι στρογγυλοποίησης/άκρων — ποτέ εκτός canvas.
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Βάση: σκούρα έλλειψη στο κάτω επίπεδο (ορατό χείλος).
    canvas.drawOval(
      Rect.fromCenter(
        center: bottomCenter,
        width: rx * 2,
        height: ry * 2,
      ),
      Paint()..color = darken(colors.first, 0.25),
    );

    // Πλευρές ανά τομέα (κορυφή → κάτω επίπεδο).
    var start = -math.pi / 2;
    for (var i = 0; i < fractions.length; i++) {
      final sweep = fractions[i] / total * math.pi * 2;
      if (sweep > 0) {
        final color = colors[i % colors.length];
        final path = Path()
          ..moveTo(ellipsePoint(topCenter, rx, ry, start).dx,
              ellipsePoint(topCenter, rx, ry, start).dy)
          ..lineTo(ellipsePoint(bottomCenter, rx, ry, start).dx,
              ellipsePoint(bottomCenter, rx, ry, start).dy)
          ..arcTo(
            Rect.fromCenter(
              center: bottomCenter,
              width: rx * 2,
              height: ry * 2,
            ),
            start,
            sweep,
            false,
          )
          ..lineTo(ellipsePoint(topCenter, rx, ry, start + sweep).dx,
              ellipsePoint(topCenter, rx, ry, start + sweep).dy)
          ..close();
        canvas.drawPath(path, Paint()..color = darken(color));
      }
      start += sweep;
    }

    // Κορυφές (φωτεινές) — καλύπτουν τις πίσω πλευρές.
    start = -math.pi / 2;
    for (var i = 0; i < fractions.length; i++) {
      final sweep = fractions[i] / total * math.pi * 2;
      if (sweep > 0) {
        canvas.drawArc(
          Rect.fromCenter(
            center: topCenter,
            width: rx * 2,
            height: ry * 2,
          ),
          start,
          sweep,
          true,
          Paint()..color = colors[i % colors.length],
        );
      }
      start += sweep;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant Pie3dPainter oldDelegate) =>
      !listEquals(oldDelegate.fractions, fractions) ||
      !listEquals(oldDelegate.colors, colors) ||
      oldDelegate.depthRatio != depthRatio ||
      oldDelegate.tiltRatio != tiltRatio;
}

/// Γενική πίτα 3D-εφέ + legend δεξιά (§2.1).
class Pie3dChart extends StatelessWidget {
  const Pie3dChart({
    super.key,
    required this.slices,
    this.height = AppConstants.pieChartHeight,
    this.semanticsLabel,
  });

  /// Οι φέτες (top-N + «Λοιπά») — κενές → άδειο box (η κάρτα δείχνει empty).
  final List<ChartSlice> slices;

  /// Ύψος πίτας (SPoT §1.1 — πλάτος από τον γονέα).
  final double height;

  /// Προσβάσιμο label (η κάρτα περνά τον τίτλο, §1.6).
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) return const SizedBox.shrink();
    final total = slices.fold<int>(0, (acc, s) => acc + s.totalCents);
    if (total <= 0) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final brightness = theme.colorScheme.brightness;
    // Ένα χρώμα ανά φέτα από SPoT `AppColors` (dark-safe §1.5) — «Λοιπά»
    // μόνο όταν είναι τελευταία φέτα με το SPoT label.
    final colors = [
      for (var i = 0; i < slices.length; i++)
        AppColors.pieSliceColor(
          brightness,
          i,
          isOthers: i == slices.length - 1 &&
              slices[i].label == AppStrings.othersSliceLabel,
        ),
    ];
    final fractions = [
      for (final slice in slices) slice.totalCents / total,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // Fallback πίνακα (§1.4): στενό container Ή τεράστια κλίμακα
        // κειμένου (ο πίνακας πλήρους πλάτους διαβάζεται καλύτερα από
        // στριμωγμένη πίτα + legend σε 2x).
        final hugeText =
            MediaQuery.textScalerOf(context).scale(1.0) > 1.5;
        if (constraints.maxWidth < AppConstants.pieFallbackMaxWidth ||
            hugeText) {
          return ChartFallbackTable(slices: slices);
        }
        return Semantics(
          // container + explicitChildNodes: το label μένει στον δικό του
          // κόμβο (αλλιώς mergάρει προς τα πάνω και δεν βρίσκεται — ούτε
          // αυτό ούτε οι τίτλοι καρτών, §1.6).
          container: true,
          explicitChildNodes: true,
          label: semanticsLabel,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: SizedBox(
                  height: height,
                  child: CustomPaint(
                    painter: Pie3dPainter(
                      fractions: fractions,
                      colors: colors,
                      depthRatio: AppConstants.pieDepthRatio,
                      tiltRatio: AppConstants.pieTiltRatio,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spacingM),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < slices.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppConstants.spacingS / 2,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: AppConstants.spacingM,
                              height: AppConstants.spacingM,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors[i],
                              ),
                            ),
                            const SizedBox(width: AppConstants.spacingS),
                            Expanded(
                              child: Text(
                                slices[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            const SizedBox(width: AppConstants.spacingS),
                            Flexible(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${CurrencyTextField.formatCents(slices[i].totalCents)} '
                                    '${AppStrings.currencySymbol}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    PercentFormatter.formatShare(
                                      slices[i].totalCents,
                                      total,
                                    ),
                                    maxLines: 1,
                                    textAlign: TextAlign.end,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: AppConstants.spacingL),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.chartTotalLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingS),
                        Text(
                          '${CurrencyTextField.formatCents(total)} '
                          '${AppStrings.currencySymbol}',
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
