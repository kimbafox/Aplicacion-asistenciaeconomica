import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finanzas_data.dart';
import 'finanzas_widgets.dart';
import 'main.dart';

class PrediccionIA extends ConsumerStatefulWidget {
  const PrediccionIA({super.key});
  @override
  ConsumerState<PrediccionIA> createState() => _PrediccionIAState();
}

class _PrediccionIAState extends ConsumerState<PrediccionIA> {
  Period period = Period.month;

  @override
  Widget build(BuildContext context) => PageBody(title: 'Predicción IA', children: [
    PeriodSelector(value: period, onChanged: (value) => setState(() => period = value)),
    const SizedBox(height: 20),
    Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.auto_awesome, color: purple),
      const SizedBox(height: 12),
      Text(period == Period.week ? 'Gasto estimado semanal' : 'Gasto estimado mensual'),
      const SizedBox(height: 8),
      const Text('Predicción no disponible', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('El modelo de predicción aún no está conectado.'),
    ])),
    sectionTitle('Recomendación'),
    ref.watch(movementsProvider).when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => ErrorNotice(onRetry: () => ref.invalidate(movementsProvider)),
      data: (all) {
        final totals = expenseTotals(inPeriod(all, DateTime.now(), period));
        final text = totals.isEmpty
            ? 'Registra gastos en este período para recibir una recomendación.'
            : 'Tu mayor gasto de ${period == Period.week ? 'esta semana' : 'este mes'} es ${totals.keys.first} (${money(totals.values.first)}). Revisa esta categoría para identificar oportunidades de ahorro.';
        return Surface(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.lightbulb_outline, color: purple),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ]));
      },
    ),
  ]);
}