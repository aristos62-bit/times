/// SPoT widget: γραμμή «Ετήσια πορεία αγορών ανά μήνα» (§2.1 · 31-10-2026,
/// ανασχεδιασμός 01-11-2026 — 7ο γράφημα Κεντρικής).
///
/// Custom painter (0 νέα packages — precedent `ItemTrendPainter`):
/// grid + **ομαλή καμπύλη** (Catmull-Rom → cubic Bézier, καμία γωνία) +
/// dots + 12 ετικέτες μηνών στον Χ + **οριζόντια** ετικέτα ποσού πάνω από
/// κάθε σημείο. Χρώματα ΜΟΝΟ από `ColorScheme` (§1.5).
///
/// **Οριζόντιο scroll** (01-11-2026): το περιεχόμενο έχει σταθερό ελάχιστο
/// διάστημα ανά μήνα (`annualPurchasesMonthSpacing`) — σε στενές οθόνες το
/// γράφημα ΔΕΝ συμπιέζεται, σκρολάρει μέσα στην κάρτα (pattern
/// `statistics_table`), με διακριτικό `Scrollbar`.
///
/// **3D εφέ** (01-11-2026): η καμπύλη αποκτά πάχος — απαλό gradient κάτω από
/// τη γραμμή + σκουρότερη «πλάκα» μετατοπισμένη κάτω κατά
/// `annualPurchases3dDepth` + 3D βάση κάτω από κάθε dot (reuse
/// `Pie3dPainter.darken` — ίδιο idiom με τις πίτες).
///
/// Ετικέτες ποσού ΠΑΝΤΑ οριζόντιες: το διάστημα των σημείων προσαρμόζεται
/// στο πλάτος της μεγαλύτερης ετικέτας, άρα δεν υπάρχει επικάλυψη ούτε
/// περιστροφή (η παλιά απόφαση «κάθετα» αποσύρθηκε).
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/chart_totals.dart';
import '../../shared/currency_text_field.dart';
import 'pie_3d_chart.dart';

/// Ζωγραφίζει grid + καμπύλη 3D + dots + ετικέτες (dumb — έτοιμα ορίσματα).
///
/// `values` σε λεπτά (double) · `hi` άνω όριο Υ (λο = 0, τα ποσά δεν είναι
/// ποτέ αρνητικά) · `spacing` σταθερό διάστημα σημείων (ορίζει το πλάτος του
/// scroll περιεχομένου) · `edgeInset` οριζόντιο περιθώριο ώστε οι ετικέτες
/// των ακραίων σημείων να μην κόβονται.
class AnnualPurchasesPainter extends CustomPainter {
  AnnualPurchasesPainter({
    required this.values,
    required this.hi,
    required this.spacing,
    required this.edgeInset,
    required this.lineColor,
    required this.dotColor,
    required this.gridColor,
    required this.labelStyle,
    required this.textScaler,
    required this.amountLabels,
    required this.monthLabels,
  });

  final List<double> values;
  final double hi;
  final double spacing;
  final double edgeInset;
  final Color lineColor;
  final Color dotColor;
  final Color gridColor;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final List<String> amountLabels;
  final List<String> monthLabels;

  /// Οριζόντια θέση σημείου [i] — σταθερό βήμα [spacing] (το πλάτος του
  /// canvas ορίζει πόσο «απλωτό» είναι το γράφημα, όχι η οθόνη).
  double _dx(int i) => edgeInset + spacing * i;

  /// Κατακόρυφη θέση τιμής [value] (λο = 0 → κάτω άκρη του plot).
  double _dy(double value, double top, double plotH) =>
      top + plotH - (value / hi) * plotH;

  /// Control points του cubic τμήματος [i] με Catmull-Rom (ομαλή καμπύλη —
  /// χωρίς γωνίες), κλειδωμένα στο `[minY, maxY]` ώστε η καμπύλη να μην
  /// «βουτάει» κάτω από τον άξονα 0 ή πάνω από το headroom.
  @visibleForTesting
  static (Offset, Offset) bezierControls(
    List<Offset> points,
    int i, {
    required double minY,
    required double maxY,
  }) {
    final p1 = points[i];
    final p2 = points[i + 1];
    final p0 = i == 0 ? points[0] : points[i - 1];
    final p3 = i + 2 < points.length ? points[i + 2] : points[i + 1];
    double clampY(double y) => y.clamp(minY, maxY).toDouble();
    return (
      Offset(p1.dx + (p2.dx - p0.dx) / 6, clampY(p1.dy + (p2.dy - p0.dy) / 6)),
      Offset(p2.dx - (p3.dx - p1.dx) / 6, clampY(p2.dy - (p3.dy - p1.dy) / 6)),
    );
  }

  /// Ομαλή καμπύλη πάνω από τα [points] (Catmull-Rom → cubic Bézier).
  /// 0 σημεία → κενό path · 1 σημείο → μόνο `moveTo` (καμία γραμμή).
  @visibleForTesting
  static Path smoothPath(
    List<Offset> points, {
    required double minY,
    required double maxY,
  }) {
    final path = Path();
    if (points.isEmpty) return path;
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final (c1, c2) = bezierControls(points, i, minY: minY, maxY: maxY);
      final end = points[i + 1];
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
    }
    return path;
  }

  /// Μετρά/ζωγραφίζει μία ετικέτα (maxLines 1, ellipsis) — επιστρέφει τον
  /// painter για να χρησιμοποιηθεί το πλάτος/ύψος του.
  TextPainter _label(String text, {required double maxWidth}) {
    return TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0 || hi <= 0 || spacing <= 0) return;

    // Ύψος κειμένου → δυναμικά περιθώρια (textScaler-safe· κανένα σταθερό
    // gutter που θα έκοβε ετικέτες σε μεγάλη κλίμακα).
    final amountHeight =
        _label(amountLabels.first, maxWidth: spacing * 2).height;
    final monthHeight = _label(monthLabels.first, maxWidth: spacing).height;
    final top = amountHeight + AppConstants.spacingS;
    // Το +spacingS αφήνει χώρο και για το thumb του Scrollbar (κάτω άκρη).
    final bottomGutter =
        monthHeight + AppConstants.spacingM + AppConstants.spacingS;
    final bottom = size.height - bottomGutter;
    final plotH = bottom - top;
    if (plotH <= 0) return;

    // Σημεία: Χ ανά μήνα (σταθερό βήμα), Υ από την τιμή.
    final points = [
      for (var i = 0; i < n; i++)
        Offset(_dx(i), _dy(values[i], top, plotH)),
    ];

    // Grid: 3 οριζόντιες γραμμές (0 / μέσο / μέγιστο ύψος plot).
    final gridPaint = Paint()..color = gridColor;
    for (var g = 0; g < 3; g++) {
      final y = top + plotH * g / 2;
      canvas.drawLine(
        Offset(edgeInset, y),
        Offset(size.width - edgeInset, y),
        gridPaint,
      );
    }

    final curve = smoothPath(points, minY: top, maxY: bottom);

    // 1) «Σώμα» 3D: απαλό gradient κάτω από την καμπύλη (ColorScheme only).
    final area = Path.from(curve)
      ..lineTo(points.last.dx, bottom)
      ..lineTo(points.first.dx, bottom)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: AppConstants.annualPurchasesAreaOpacity),
            lineColor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTRB(0, top, size.width, bottom)),
    );

    // 2) Πλάκα/σκιά βάθους: η ίδια καμπύλη μετατοπισμένη κάτω κατά
    //    `annualPurchases3dDepth` (ποτέ κάτω από τον άξονα → δεν πατάει
    //    τις ετικέτες μηνών).
    final plateColor = Pie3dPainter.darken(
      lineColor,
      AppConstants.annualPurchases3dDarkenAmount,
    );
    final platePoints = [
      for (final point in points)
        Offset(
          point.dx,
          math.min(point.dy + AppConstants.annualPurchases3dDepth, bottom),
        ),
    ];
    canvas.drawPath(
      smoothPath(platePoints, minY: top, maxY: bottom),
      Paint()
        ..color = plateColor
        ..strokeWidth = AppConstants.trendLineWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 3) Κυρίως γραμμή (φωτεινή ακμή πάνω από την πλάκα).
    canvas.drawPath(
      curve,
      Paint()
        ..color = lineColor
        ..strokeWidth = AppConstants.trendLineWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 4) Dots με 3D βάση (σκούρος κύκλος +depth, μετά ο φωτεινός).
    for (final point in platePoints) {
      canvas.drawCircle(
        point,
        AppConstants.trendDotRadius,
        Paint()..color = plateColor,
      );
    }
    for (final point in points) {
      canvas.drawCircle(
        point,
        AppConstants.trendDotRadius,
        Paint()..color = dotColor,
      );
    }

    // 5) Ποσό ΠΑΝΩ από κάθε dot — ΠΑΝΤΑ οριζόντιο, κεντραρισμένο. Χωρίς
    //    clamp: το `edgeInset` (≥ πλάτος/2 + κενό) εγγυάται ότι δεν κόβεται.
    for (var i = 0; i < n; i++) {
      final painter = _label(amountLabels[i], maxWidth: spacing * 2);
      painter.paint(
        canvas,
        Offset(
          points[i].dx - painter.width / 2,
          points[i].dy - AppConstants.spacingS - painter.height,
        ),
      );
    }

    // 6) Μήνες κάτω από τον άξονα Χ (κέντρο κάθε σημείου).
    final baseline = bottom + AppConstants.spacingM;
    for (var i = 0; i < n; i++) {
      final painter = _label(monthLabels[i], maxWidth: spacing);
      painter.paint(
        canvas,
        Offset(points[i].dx - painter.width / 2, baseline),
      );
    }
  }

  @override
  bool shouldRepaint(covariant AnnualPurchasesPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.hi != hi ||
      oldDelegate.spacing != spacing ||
      oldDelegate.edgeInset != edgeInset ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.amountLabels != amountLabels ||
      oldDelegate.monthLabels != monthLabels;
}

/// Γραμμή ετήσιας πορείας με 3D εφέ + οριζόντιο scroll μέσα στην κάρτα.
///
/// Stateful ΜΟΝΟ για τον `ScrollController` του `Scrollbar` (κανένα state
/// δεδομένων — το widget παραμένει dumb ως προς providers, §2.0).
class AnnualPurchasesChart extends StatefulWidget {
  const AnnualPurchasesChart({
    super.key,
    required this.series,
    this.height = AppConstants.annualPurchasesChartHeight,
    this.semanticsLabel,
  });

  /// Τα 12 σημεία (συμπληρωμένα από `toMonthlySeries` — κενά → άδειο box).
  final List<MonthlyPurchaseTotal> series;

  /// Ύψος γραφήματος (SPoT §1.1 — πλάτος από τον γονέα).
  final double height;

  /// Προσβάσιμο label (η κάρτα περνά τον τίτλο, §1.6).
  final String? semanticsLabel;

  @override
  State<AnnualPurchasesChart> createState() => _AnnualPurchasesChartState();
}

class _AnnualPurchasesChartState extends State<AnnualPurchasesChart> {
  /// Controller του οριζόντιου scroll — μοιράζεται με το `Scrollbar` ώστε το
  /// thumb να δείχνει τη θέση/ύπαρξη overflow.
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Πλάτος κειμένου με το [textScaler] της συσκευής (ορίζει το διάστημα).
  static double _labelWidth(
    String text,
    TextStyle style,
    TextScaler textScaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    if (series.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textScaler = MediaQuery.textScalerOf(context);
    final labelStyle = (theme.textTheme.bodySmall ?? const TextStyle())
        .copyWith(color: scheme.onSurfaceVariant);
    final amountLabels = [
      for (final point in series)
        '${CurrencyTextField.formatCents(point.totalCents)} '
            '${AppStrings.currencySymbol}',
    ];
    final monthLabels = [
      for (var i = 0; i < series.length; i++)
        i < AppStrings.monthShortLabels.length
            ? AppStrings.monthShortLabels[i]
            : '',
    ];
    var maxLabelWidth = 0.0;
    for (final label in amountLabels) {
      maxLabelWidth = math.max(
        maxLabelWidth,
        _labelWidth(label, labelStyle, textScaler),
      );
    }
    final maxValue = series.map((point) => point.totalCents).reduce(math.max);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Διάστημα: τουλάχιστον `annualPurchasesMonthSpacing`, αλλιώς τόσο
        // ώστε η μεγαλύτερη ετικέτα ποσού + κενό να χωράει (οριζόντια ΠΑΝΤΑ).
        final monthSpacing = math.max(
          AppConstants.annualPurchasesMonthSpacing,
          maxLabelWidth + AppConstants.annualPurchasesLabelMinGap,
        );
        // Ακραίο περιθώριο: μισή ετικέτα + κενό → δεν κόβεται Ιαν/Δεκ.
        final edgeInset = math.max(
          AppConstants.annualPurchasesPlotInset,
          maxLabelWidth / 2 + AppConstants.spacingS,
        );
        final minWidth =
            edgeInset * 2 + monthSpacing * math.max(series.length - 1, 0);
        // Σε πλατύ container απλώνει ώστε να γεμίσει· σε στενό σκρολάρει.
        final contentWidth = math.max(constraints.maxWidth, minWidth);
        final spacing = series.length > 1
            ? (contentWidth - edgeInset * 2) / (series.length - 1)
            : monthSpacing;
        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.semanticsLabel,
          child: SizedBox(
            height: widget.height,
            child: Scrollbar(
              controller: _scrollController,
              child: SingleChildScrollView(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: contentWidth,
                  height: widget.height,
                  child: CustomPaint(
                    painter: AnnualPurchasesPainter(
                      values: [
                        for (final point in series)
                          point.totalCents.toDouble(),
                      ],
                      // 15% «αέρας» πάνω από το μέγιστο (η κορυφή δεν αγγίζει
                      // το επάνω grid)· όλοι στο 0 → επίπεδη γραμμή κάτω
                      // (η κάρτα δείχνει empty, αμυντικό εδώ).
                      hi: maxValue <= 0 ? 1.0 : maxValue * 1.15,
                      spacing: spacing,
                      edgeInset: edgeInset,
                      lineColor: scheme.primary,
                      dotColor: scheme.primary,
                      gridColor: scheme.surfaceContainerHighest,
                      labelStyle: labelStyle,
                      textScaler: textScaler,
                      amountLabels: amountLabels,
                      monthLabels: monthLabels,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
