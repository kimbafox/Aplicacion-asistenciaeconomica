import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'finanzas_data.dart';
import 'main.dart';

class Bienvenido extends ConsumerStatefulWidget {
  const Bienvenido({super.key});

  @override
  ConsumerState<Bienvenido> createState() => _BienvenidoState();
}

class _BienvenidoState extends ConsumerState<Bienvenido> {
  bool loading = false;
  bool failed = false;

  Future<void> start() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      await ref.read(repositoryProvider.future);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MainNavigation()),
      );
    } catch (error, stack) {
      debugPrint('Error al inicializar la base de datos: $error\n$stack');
      ref.invalidate(repositoryProvider);
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(children: [
          Align(
            alignment: Alignment.topLeft,
            child: Image.asset('assets/logo.png', width: 80, height: 80, fit: BoxFit.contain),
          ),
          const Spacer(),
          Text('Finanzas IA', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Tus finanzas, más claras', style: TextStyle(color: Colors.black54)),
          const Spacer(),
          if (loading) ...[
            Image.asset('assets/cargar.gif', width: 80, height: 80),
            const Text('Preparando tus finanzas...'),
            const SizedBox(height: 20),
          ],
          if (failed) ...[
            const Text('No se pudo iniciar la base de datos. Inténtalo de nuevo.', textAlign: TextAlign.center, style: TextStyle(color: expenseColor)),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: loading ? null : start, child: Text(failed ? 'Reintentar' : 'Comenzar')),
          ),
        ]),
      ),
    ),
  );
}