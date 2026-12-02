import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finanzas_data.dart';
import 'finanzas_widgets.dart';
import 'main.dart';

class Home extends ConsumerWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(movementsProvider);
    return PageBody(title: 'Inicio', children: [
      movements.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => ErrorNotice(onRetry: () => ref.invalidate(movementsProvider)),
        data: (all) {
          final month = inPeriod(all, DateTime.now(), Period.month);
          final income = month.where((m) => m.isIncome).fold<int>(0, (sum, m) => sum + m.cents);
          final expenses = month.where((m) => !m.isIncome).fold<int>(0, (sum, m) => sum + m.cents);
          final totals = expenseTotals(month);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: double.infinity, child: Surface(color: purple, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Saldo del mes', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 10),
              Text(money(income - expenses), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Ingresos menos gastos', style: TextStyle(color: Colors.white70)),
            ]))),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _SummaryCard(label: 'Ingresos', value: income, color: incomeColor, icon: Icons.south_west)),
              const SizedBox(width: 12),
              Expanded(child: _SummaryCard(label: 'Gastos', value: expenses, color: expenseColor, icon: Icons.north_east)),
            ]),
            sectionTitle('Gastos por categoría'),
            Surface(child: totals.isEmpty
              ? const Center(child: Text('Aún no hay gastos este mes.'))
              : CategoryChart(totals: totals)),
            sectionTitle('Últimos movimientos'),
            if (all.isEmpty)
              const Surface(child: Center(child: Text('Todavía no tienes movimientos.')))
            else
              Surface(child: Column(children: [
                for (final m in all.take(5))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: (m.isIncome ? incomeColor : expenseColor).withValues(alpha: .12), child: Icon(m.isIncome ? Icons.south_west : Icons.north_east, color: m.isIncome ? incomeColor : expenseColor)),
                    title: Text(m.category),
                    subtitle: Text('${dateKey(m.date)}${m.description.isEmpty ? '' : ' · ${m.description}'}', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Text('${m.isIncome ? '+' : '-'}${money(m.cents)}', style: TextStyle(color: m.isIncome ? incomeColor : expenseColor, fontWeight: FontWeight.bold)),
                  ),
              ])),
          ]);
        },
      ),
    ]);
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.color, required this.icon});
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, color: color),
    const SizedBox(height: 10),
    Text(label),
    const SizedBox(height: 4),
    FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(money(value), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 17))),
  ]));
}