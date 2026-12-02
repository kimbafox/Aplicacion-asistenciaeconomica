import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finanzas_data.dart';
import 'finanzas_widgets.dart';
import 'main.dart';

class Presupuestos extends ConsumerWidget {
  const Presupuestos({super.key});

  Future<void> editBudget(BuildContext context, Map<String, int> budgets, {String? initialCategory}) async {
    final form = GlobalKey<FormState>();
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    var category = initialCategory ?? expenseCategories.first;
    var amount = initialCategory == null ? '' : (budgets[initialCategory]! / 100).toStringAsFixed(2);
    bool saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(initialCategory == null ? 'Nuevo presupuesto' : 'Editar presupuesto'),
        content: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: expenseCategories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: initialCategory != null || saving ? null : (value) => setDialogState(() => category = value!),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: amount,
            onChanged: (value) => amount = value,
            enabled: !saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            decoration: const InputDecoration(labelText: 'Límite mensual', prefixText: 'Bs '),
            validator: (value) => parseCents(value ?? '') == null ? 'Ingresa un monto mayor a cero con hasta 2 decimales.' : null,
          ),
          if (initialCategory == null && budgets.containsKey(category))
            const Padding(padding: EdgeInsets.only(top: 8), child: Text('Esta categoría ya tiene un límite; se actualizará.')),
        ]))),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            final cents = parseCents(amount)!;
            final selectedCategory = category;
            setDialogState(() => saving = true);
            try {
              final repository = await container.read(repositoryProvider.future);
              await repository.saveBudget(selectedCategory, cents);
              container.invalidate(budgetsProvider);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            } catch (error, stack) {
              debugPrint('Error al guardar el presupuesto: $error\n$stack');
              if (messenger.mounted) messenger.showSnackBar(const SnackBar(content: Text('No se pudo guardar el presupuesto. Inténtalo de nuevo.')));
              if (dialogContext.mounted) {
                setDialogState(() => saving = false);
              }
            }
          }, child: Text(saving ? 'Guardando...' : 'Guardar')),
        ],
      )),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider);
    final movements = ref.watch(movementsProvider);
    return PageBody(
      title: 'Presupuestos',
      action: budgets.maybeWhen(
        data: (data) => IconButton(onPressed: () => editBudget(context, data), tooltip: 'Nuevo presupuesto', icon: const Icon(Icons.add_circle_outline, color: purple)),
        orElse: () => null,
      ),
      children: [
        const Text('Controla tus límites mensuales y tus gastos por categoría.'),
        const SizedBox(height: 20),
        budgets.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => ErrorNotice(onRetry: () => ref.invalidate(budgetsProvider)),
          data: (limits) => movements.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => ErrorNotice(onRetry: () => ref.invalidate(movementsProvider)),
            data: (all) {
              final spent = expenseTotals(inPeriod(all, DateTime.now(), Period.month));
              if (limits.isEmpty) {
                return Surface(child: Column(children: [
                  const Text('Aún no tienes presupuestos.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => editBudget(context, limits), child: const Text('Crear presupuesto')),
                ]));
              }
              final categories = limits.keys.toList()..sort();
              return Column(children: [
                for (final category in categories) ...[
                  _BudgetCard(category: category, limit: limits[category]!, spent: spent[category] ?? 0, onEdit: () => editBudget(context, limits, initialCategory: category)),
                  const SizedBox(height: 12),
                ],
              ]);
            },
          ),
        ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.category, required this.limit, required this.spent, required this.onEdit});
  final String category;
  final int limit;
  final int spent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final exceeded = spent > limit;
    return Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(category, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
        IconButton(onPressed: onEdit, tooltip: 'Editar $category', icon: const Icon(Icons.edit_outlined, color: purple)),
      ]),
      Text('${money(spent)} de ${money(limit)}'),
      const SizedBox(height: 12),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(value: (spent / limit).clamp(0.0, 1.0), minHeight: 10, color: exceeded ? expenseColor : purple, backgroundColor: const Color(0xFFF0EAFB)),
      ),
      const SizedBox(height: 8),
      Text(exceeded ? 'Excedido por ${money(spent - limit)}' : 'Disponible: ${money(limit - spent)}', style: TextStyle(color: exceeded ? expenseColor : incomeColor, fontWeight: FontWeight.w600)),
    ]));
  }
}