import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'finanzas_data.dart';
import 'main.dart';

const chartColors = [
  purple,
  Color(0xFFB084F5),
  Color(0xFFEEA260),
  Color(0xFF57B89A),
  Color(0xFF789AE5),
  Color(0xFFE87999),
  Color(0xFFDFC15F),
  Color(0xFF8A81A5),
];

class Surface extends StatelessWidget {
  const Surface({super.key, required this.child, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.title,
    required this.children,
    this.action,
  });
  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: CustomScrollView(
      slivers: [
        SliverAppBar(
          leading: Padding(
            padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
            child: Image.asset('assets/logo.png', fit: BoxFit.contain),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: action == null ? null : [action!],
          floating: true,
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          sliver: SliverList.list(children: children),
        ),
      ],
    ),
  );
}

Widget sectionTitle(String text) => Padding(
  padding: const EdgeInsets.only(top: 24, bottom: 12),
  child: Text(
    text,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
  ),
);

class ErrorNotice extends StatelessWidget {
  const ErrorNotice({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: expenseColor, size: 36),
          const SizedBox(height: 8),
          const Text('No se pudieron cargar los datos.'),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    ),
  );
}

class PeriodSelector extends StatelessWidget {
  const PeriodSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final Period value;
  final ValueChanged<Period> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: SegmentedButton<Period>(
      segments: const [
        ButtonSegment(value: Period.week, label: Text('Semana')),
        ButtonSegment(value: Period.month, label: Text('Mes')),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    ),
  );
}

class CategoryChart extends StatelessWidget {
  const CategoryChart({super.key, required this.totals});
  final Map<String, int> totals;

  @override
  Widget build(BuildContext context) {
    final entries = totals.entries.toList();
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: Center(
            child: SizedBox(
              width: 160,
              height: 160,
              child: CustomPaint(
                painter: _PiePainter(entries.map((e) => e.value).toList()),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < entries.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 5,
                  backgroundColor: chartColors[i % chartColors.length],
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(entries[i].key)),
                Text(
                  money(entries[i].value),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PiePainter extends CustomPainter {
  _PiePainter(this.values);
  final List<int> values;
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    var angle = -math.pi / 2;
    final rect = Offset.zero & size;
    for (var i = 0; i < values.length; i++) {
      final sweep = 2 * math.pi * values[i] / total;
      canvas.drawArc(
        rect.deflate(12),
        angle,
        sweep,
        false,
        Paint()
          ..color = chartColors[i % chartColors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24,
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) =>
      oldDelegate.values != values;
}
