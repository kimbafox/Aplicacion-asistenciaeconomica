import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finanzas_data.dart';
import 'finanzas_widgets.dart';
import 'main.dart';

class Analisis extends ConsumerStatefulWidget {
  const Analisis({super.key});
  @override
  ConsumerState<Analisis> createState() => _AnalisisState();
}

class _AnalisisState extends ConsumerState<Analisis> {
  Period period = Period.month;

  @override
  Widget build(BuildContext context) => PageBody(title: 'Análisis', children: [
    PeriodSelector(value: period, onChanged: (value) => setState(() => period = value)),
    const SizedBox(height: 20),
    ref.watch(movementsProvider).when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => ErrorNotice(onRetry: () => ref.invalidate(movementsProvider)),
      data: (all) {
        final totals = expenseTotals(inPeriod(all, DateTime.now(), period));
        final total = totals.values.fold<int>(0, (a, b) => a + b);
        final max = totals.values.fold<int>(0, (a, b) => a > b ? a : b);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: double.infinity, child: Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(period == Period.week ? 'Gasto de esta semana' : 'Gasto de este mes'),
            const SizedBox(height: 8),
            Text(money(total), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: expenseColor)),
          ]))),
          sectionTitle('Gastos por categoría'),
          Surface(child: totals.isEmpty
            ? const Center(child: Text('No hay gastos en este período.'))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final entry in totals.entries) ...[
                Row(children: [
                  Expanded(child: Text(entry.key)),
                  Text(money(entry.value)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: entry.value / max, minHeight: 12, color: purple, backgroundColor: const Color(0xFFF0EAFB)),
                ),
                const SizedBox(height: 16),
              ],
            ])),
          if (totals.isNotEmpty) ...[
            sectionTitle('Detalle por categoría'),
            Surface(child: Column(children: [
              for (final entry in totals.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.key),
                  subtitle: Text('${(entry.value * 100 / total).toStringAsFixed(0)}% del gasto'),
                  trailing: Text(money(entry.value), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
            ])),
          ],
        ]);
      },
    ),
  ]);
}