import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finanzas_data.dart';
import 'finanzas_widgets.dart';
import 'main.dart';

class RegistroDeIngresos extends ConsumerStatefulWidget {
  const RegistroDeIngresos({super.key, required this.onSaved});
  final VoidCallback onSaved;

  @override
  ConsumerState<RegistroDeIngresos> createState() => _RegistroDeIngresosState();
}

class _RegistroDeIngresosState extends ConsumerState<RegistroDeIngresos> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final description = TextEditingController();
  bool income = false;
  bool saving = false;
  String category = expenseCategories.first;
  DateTime date = DateTime.now();

  @override
  void dispose() {
    amount.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final movement = Movement(
      isIncome: income,
      cents: parseCents(amount.text)!,
      category: category,
      date: date,
      description: description.text.trim(),
    );
    setState(() => saving = true);
    try {
      final repository = await container.read(repositoryProvider.future);
      await repository.addMovement(movement);
      container.invalidate(movementsProvider);
      if (mounted) widget.onSaved();
    } catch (error, stack) {
      debugPrint('Error al guardar el movimiento: $error\n$stack');
      if (messenger.mounted) messenger.showSnackBar(const SnackBar(content: Text('No se pudo guardar el movimiento. Inténtalo de nuevo.')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(title: 'Registrar movimiento', children: [
    Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Gasto'), icon: Icon(Icons.north_east)),
          ButtonSegment(value: true, label: Text('Ingreso'), icon: Icon(Icons.south_west)),
        ],
        selected: {income},
        onSelectionChanged: saving ? null : (selection) => setState(() {
          income = selection.first;
          category = (income ? incomeCategories : expenseCategories).first;
        }),
      ),
      const SizedBox(height: 24),
      const Text('Monto', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      TextFormField(
        controller: amount,
        enabled: !saving,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
        decoration: const InputDecoration(prefixText: 'Bs ', hintText: '0.00'),
        validator: (value) => parseCents(value ?? '') == null ? 'Ingresa un monto mayor a cero con hasta 2 decimales.' : null,
      ),
      const SizedBox(height: 20),
      DropdownButtonFormField<String>(
        key: ValueKey(income),
        initialValue: category,
        decoration: const InputDecoration(labelText: 'Categoría'),
        items: (income ? incomeCategories : expenseCategories).map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
        onChanged: saving ? null : (value) => setState(() => category = value!),
      ),
      const SizedBox(height: 16),
      ListTile(
        shape: const RoundedRectangleBorder(),
        tileColor: Colors.white,
        title: const Text('Fecha'),
        subtitle: Text(dateKey(date)),
        trailing: const Icon(Icons.calendar_today_outlined, color: purple),
        onTap: saving ? null : () async {
          final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2000), lastDate: DateTime(2100));
          if (picked != null && mounted) setState(() => date = picked);
        },
      ),
      const SizedBox(height: 16),
      TextFormField(controller: description, enabled: !saving, maxLength: 200, decoration: const InputDecoration(labelText: 'Descripción (opcional)')),
      const SizedBox(height: 24),
      FilledButton(onPressed: saving ? null : save, child: Text(saving ? 'Guardando...' : 'Guardar movimiento')),
    ])),
  ]);
}