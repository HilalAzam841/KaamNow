import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import 'admin_common.dart';

const _metrics = [
  ('bookings', 'Bookings'),
  ('jobs_posted', 'Jobs posted'),
  ('completed_jobs', 'Completed jobs'),
  ('commission', 'Commission'),
  ('new_customers', 'New customers'),
  ('new_workers', 'New workers'),
];
const _periods = [('7d', '7 days'), ('30d', '30 days'), ('12m', '12 months')];

/// "+25% vs the period before", or null when there is nothing to compare with.
String? changeLabel(double now, double before) {
  if (before == 0) return now == 0 ? null : 'none in the period before';
  final percent = ((now - before) / before * 100).round();
  return '${percent > 0 ? '+' : ''}$percent% vs the period before';
}

/// A round axis maximum (1, 2 or 5 times a power of ten, times 4) that is at least [value].
double niceMax(double value) {
  if (value <= 4) return 4;
  final step = value / 4;
  final power = math.pow(10, (math.log(step) / math.ln10).floor()).toDouble();
  for (final m in const [1, 2, 5, 10]) {
    if (m * power * 4 >= value) return m * power * 4;
  }
  return power * 40;
}

/// How the platform is growing: one measure at a time as a line, by day or by month.
class ProgressCard extends StatefulWidget {
  const ProgressCard({super.key});
  @override
  State<ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<ProgressCard> {
  String _metric = 'bookings';
  String _period = '30d';

  String _format(double v) => _metric == 'commission' ? rs('$v') : NumberFormat.decimalPattern('en').format(v.round());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('progress-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (code, label) in _periods)
              ChoiceChip(
                key: Key('progress-$code'),
                label: Text(label),
                selected: _period == code,
                onSelected: (_) => setState(() => _period = code),
              ),
            const SizedBox(width: 8),
            for (final (code, label) in _metrics)
              ChoiceChip(
                key: Key('progress-$code'),
                label: Text(label),
                selected: _metric == code,
                onSelected: (_) => setState(() => _metric = code),
              ),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            height: 300,
            child: Loader<Map<String, dynamic>>(
              key: ValueKey(_period),
              load: () => adminApi(context).progress(_period),
              builder: (context, data, _) {
                final monthly = data['unit'] == 'month';
                final date = DateFormat(monthly ? 'MMM yyyy' : 'd MMM', 'en');
                final points = [
                  for (final p in parseList(data['points'], (j) => j))
                    (date.format(DateTime.parse(str(p['start']))), parseDouble(p[_metric]) ?? 0),
                ];
                final total = parseDouble(asMap(data['totals'])[_metric]) ?? 0;
                final change = changeLabel(total, parseDouble(asMap(data['previous'])[_metric]) ?? 0);
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.end, children: [
                    Text(_format(total), key: const Key('progress-total'), style: theme.textTheme.headlineMedium),
                    if (change != null) Text(change, key: const Key('progress-change'), style: theme.textTheme.bodyMedium),
                  ]),
                  const SizedBox(height: 12),
                  Expanded(child: LineGraph(points: points, format: _format)),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// A single line over time. Hover (or tap and drag) to read a day's value.
class LineGraph extends StatefulWidget {
  const LineGraph({super.key, required this.points, required this.format});
  final List<(String, double)> points;
  final String Function(double) format;
  @override
  State<LineGraph> createState() => _LineGraphState();
}

class _LineGraphState extends State<LineGraph> {
  static const _left = 64.0;
  static const _right = 16.0;
  int? _active;

  void _pick(double x, double width) {
    final n = widget.points.length;
    if (n == 0) return;
    final step = n == 1 ? 1.0 : (width - _left - _right) / (n - 1);
    final i = ((x - _left) / step).round().clamp(0, n - 1);
    if (i != _active) setState(() => _active = i);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = widget.points;
    if (points.isEmpty) return const Center(child: Text('No data yet'));
    return LayoutBuilder(builder: (context, c) {
      return Semantics(
        label: 'Graph from ${points.first.$1} to ${points.last.$1}. Latest: ${widget.format(points.last.$2)}.',
        child: MouseRegion(
          onHover: (e) => _pick(e.localPosition.dx, c.maxWidth),
          onExit: (_) => setState(() => _active = null),
          child: GestureDetector(
            onTapDown: (d) => _pick(d.localPosition.dx, c.maxWidth),
            onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, c.maxWidth),
            child: CustomPaint(
              size: Size(c.maxWidth, c.maxHeight),
              painter: _LinePainter(
                points: points,
                active: _active != null && _active! < points.length ? _active : null,
                format: widget.format,
                left: _left,
                right: _right,
                line: theme.colorScheme.primary,
                grid: theme.colorScheme.outlineVariant,
                surface: theme.colorScheme.surfaceContainerLow,
                label: theme.textTheme.labelSmall!.copyWith(color: theme.colorScheme.onSurfaceVariant),
                tipBackground: theme.colorScheme.inverseSurface,
                tip: theme.textTheme.labelMedium!.copyWith(color: theme.colorScheme.onInverseSurface),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({required this.points, required this.active, required this.format, required this.left,
      required this.right, required this.line, required this.grid, required this.surface, required this.label,
      required this.tipBackground, required this.tip});
  final List<(String, double)> points;
  final int? active;
  final String Function(double) format;
  final double left;
  final double right;
  final Color line;
  final Color grid;
  final Color surface;
  final TextStyle label;
  final Color tipBackground;
  final TextStyle tip;

  TextPainter _text(String s, TextStyle style) =>
      TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas canvas, Size size) {
    const top = 10.0;
    final bottom = size.height - 24;
    final width = size.width - left - right;
    final maxY = niceMax(points.map((p) => p.$2).fold<double>(0, math.max));
    double x(int i) => points.length == 1 ? left + width / 2 : left + width * i / (points.length - 1);
    double y(double v) => bottom - (bottom - top) * v / maxY;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final v = maxY * i / 4;
      canvas.drawLine(Offset(left, y(v)), Offset(size.width - right, y(v)), gridPaint);
      final t = _text(format(v), label);
      t.paint(canvas, Offset(left - 8 - t.width, y(v) - t.height / 2));
    }

    // As many dates as fit without touching, always ending on the latest.
    final widest = points.map((p) => _text(p.$1, label).width).fold<double>(1, math.max) + 16;
    final every = math.max(1, (points.length * widest / math.max(width, 1)).ceil());
    for (var i = points.length - 1; i >= 0; i -= every) {
      final t = _text(points[i].$1, label);
      final at = (x(i) - t.width / 2).clamp(0.0, math.max(0.0, size.width - t.width)).toDouble();
      t.paint(canvas, Offset(at, bottom + 8));
    }

    final path = Path()..moveTo(x(0), y(points[0].$2));
    for (var i = 1; i < points.length; i++) {
      path.lineTo(x(i), y(points[i].$2));
    }
    final area = Path.from(path)
      ..lineTo(x(points.length - 1), bottom)
      ..lineTo(x(0), bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = line.withValues(alpha: 0.10));
    canvas.drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round);

    final i = active ?? points.length - 1;
    final dot = Offset(x(i), y(points[i].$2));
    if (active != null) canvas.drawLine(Offset(dot.dx, top), Offset(dot.dx, bottom), gridPaint);
    canvas.drawCircle(dot, 6, Paint()..color = surface);
    canvas.drawCircle(dot, 4, Paint()..color = line);
    if (active == null) return;
    final t = _text('${points[i].$1}: ${format(points[i].$2)}', tip);
    final w = t.width + 16, h = t.height + 10;
    final tipX = (dot.dx - w / 2).clamp(0.0, math.max(0.0, size.width - w)).toDouble();
    final tipY = dot.dy - h - 10 < 0 ? dot.dy + 10 : dot.dy - h - 10;
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(tipX, tipY, w, h), const Radius.circular(6)), Paint()..color = tipBackground);
    t.paint(canvas, Offset(tipX + 8, tipY + 5));
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.points != points || old.active != active || old.line != line || old.grid != grid;
}
