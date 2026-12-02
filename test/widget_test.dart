import 'dart:io';

import 'package:finalproyecto/finanzas_data.dart';
import 'package:finalproyecto/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeFinanceRepository implements FinanceRepository {
  final List<Movement> saved = [];
  final Map<String, int> limits = {'Alimentación': 1000};

  @override
  Database get db =>
      throw StateError('No se usa SQLite en esta prueba de interfaz');

  @override
  Future<void> addMovement(Movement movement) async => saved.add(movement);

  @override
  Future<List<Movement>> movements() async => List.of(saved.reversed);

  @override
  Future<Map<String, int>> budgets() async => Map.of(limits);

  @override
  Future<void> saveBudget(String category, int cents) async {
    limits[category] = cents;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;

  test('valida montos en centavos sin redondear', () {
    expect(parseCents('12,3'), 1230);
    expect(parseCents('0.01'), 1);
    expect(parseCents('0'), isNull);
    expect(parseCents('1.234'), isNull);
    expect(parseCents('-2'), isNull);
  });

  test(
    'filtra semanas de lunes a domingo y meses sin incluir el siguiente',
    () {
      final movements = [
        Movement(
          isIncome: false,
          cents: 100,
          category: 'Otros',
          date: DateTime(2026, 11, 30),
        ),
        Movement(
          isIncome: false,
          cents: 200,
          category: 'Otros',
          date: DateTime(2026, 12, 1),
        ),
        Movement(
          isIncome: false,
          cents: 400,
          category: 'Otros',
          date: DateTime(2026, 12, 7),
        ),
        Movement(
          isIncome: true,
          cents: 800,
          category: 'Otros',
          date: DateTime(2026, 12, 2),
        ),
      ];
      expect(
        expenseTotals(
          inPeriod(movements, DateTime(2026, 12, 2), Period.week),
        )['Otros'],
        300,
      );
      expect(
        expenseTotals(
          inPeriod(movements, DateTime(2026, 12, 2), Period.month),
        )['Otros'],
        600,
      );
    },
  );

  test('persiste movimientos y límites al reabrir SQLite', () async {
    final directory = await Directory.systemTemp.createTemp(
      'finanzas_ia_test_',
    );
    await databaseFactory.setDatabasesPath(directory.path);
    try {
      var repository = await FinanceRepository.open();
      await repository.addMovement(
        Movement(
          isIncome: false,
          cents: 1250,
          category: 'Alimentación',
          date: DateTime(2026, 12, 2),
          description: 'Almuerzo',
        ),
      );
      await repository.saveBudget('Alimentación', 1000);
      await repository.saveBudget('Alimentación', 2000);
      await repository.db.close();
      repository = await FinanceRepository.open();
      final saved = await repository.movements();
      expect(saved.single.cents, 1250);
      expect(saved.single.description, 'Almuerzo');
      expect(saved.single.date, DateTime(2026, 12, 2));
      expect(await repository.budgets(), {'Alimentación': 2000});
      await repository.db.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  testWidgets(
    'registra gasto, actualiza inicio y muestra presupuesto excedido',
    (tester) async {
      final repository = FakeFinanceRepository();
      await tester.binding.setSurfaceSize(const Size(430, 900));
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              repositoryProvider.overrideWith((ref) async => repository),
            ],
            child: const MyApp(),
          ),
        );
        expect(find.text('Comenzar'), findsOneWidget);
        final welcomeLogo = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == 'assets/logo.png',
        );
        expect(welcomeLogo, findsOneWidget);
        expect(tester.getTopLeft(welcomeLogo).dx, lessThan(40));
        expect(tester.getTopLeft(welcomeLogo).dy, lessThan(40));
        final theme = Theme.of(tester.element(find.text('Comenzar')));
        expect(
          theme.filledButtonTheme.style!.shape!.resolve({}),
          const RoundedRectangleBorder(),
        );
        expect(
          theme.segmentedButtonTheme.style!.shape!.resolve({}),
          const RoundedRectangleBorder(),
        );
        await tester.tap(find.text('Comenzar'));
        await tester.pumpAndSettle();
        expect(find.text('Todavía no tienes movimientos.'), findsOneWidget);

        final now = DateTime.now();
        final firstDay = DateTime(now.year, now.month);
        final otherDay = firstDay.isBefore(periodStart(now, Period.week))
            ? firstDay
            : DateTime(now.year, now.month + 1, 0);
        repository.saved.add(
          Movement(
            isIncome: false,
            cents: 4000,
            category: 'Transporte',
            date: otherDay,
          ),
        );
        await tester.tap(find.text('Registrar'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Guardar movimiento'));
        await tester.tap(find.text('Guardar movimiento'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Ingresa un monto mayor a cero'),
          findsOneWidget,
        );
        await tester.enterText(find.byType(TextFormField).first, '15');
        await tester.ensureVisible(find.text('Guardar movimiento'));
        await tester.tap(find.text('Guardar movimiento'));
        await tester.pumpAndSettle();
        expect(find.text('Últimos movimientos'), findsOneWidget);
        expect(find.text('-Bs 15.00'), findsOneWidget);

        await tester.tap(find.text('Presupuestos'));
        await tester.pumpAndSettle();
        expect(find.text('Excedido por Bs 5.00'), findsOneWidget);
        expect(
          tester
              .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator),
              )
              .color,
          expenseColor,
        );
        await tester.tap(find.byTooltip('Editar Alimentación'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).last, '20');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();
        expect(find.text('Disponible: Bs 5.00'), findsOneWidget);

        await tester.tap(find.text('Análisis'));
        await tester.pumpAndSettle();
        expect(find.text('Bs 55.00'), findsOneWidget);
        await tester.tap(find.text('Semana'));
        await tester.pumpAndSettle();
        expect(find.text('Bs 15.00'), findsWidgets);
        await tester.tap(find.text('Predicción'));
        await tester.pumpAndSettle();
        expect(find.text('Predicción no disponible'), findsOneWidget);
        await tester.tap(find.text('Semana'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Alimentación (Bs 15.00)'), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.binding.setSurfaceSize(null);
      }
    },
  );
}
