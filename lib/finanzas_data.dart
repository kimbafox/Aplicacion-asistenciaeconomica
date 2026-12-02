import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

const expenseCategories = [
  'Alimentación',
  'Transporte',
  'Vivienda',
  'Servicios',
  'Salud',
  'Entretenimiento',
  'Compras',
  'Otros',
];
const incomeCategories = [
  'Salario',
  'Negocio',
  'Freelance',
  'Inversiones',
  'Otros',
];

class Movement {
  const Movement({
    this.id,
    required this.isIncome,
    required this.cents,
    required this.category,
    required this.date,
    this.description = '',
  });

  final int? id;
  final bool isIncome;
  final int cents;
  final String category;
  final DateTime date;
  final String description;

  Map<String, Object?> toMap() => {
    'type': isIncome ? 'income' : 'expense',
    'cents': cents,
    'category': category,
    'date': dateKey(date),
    'description': description,
  };

  factory Movement.fromMap(Map<String, Object?> map) => Movement(
    id: map['id'] as int,
    isIncome: map['type'] == 'income',
    cents: map['cents'] as int,
    category: map['category'] as String,
    date: DateTime.parse(map['date'] as String),
    description: map['description'] as String,
  );
}

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String money(int cents) => 'Bs ${(cents / 100).toStringAsFixed(2)}';

int? parseCents(String input) {
  final value = input.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,10}([.]\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  final cents =
      int.parse(parts[0]) * 100 +
      (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
  return cents > 0 ? cents : null;
}

enum Period { week, month }

DateTime periodStart(DateTime now, Period period) {
  final day = DateTime(now.year, now.month, now.day);
  return period == Period.week
      ? DateTime(day.year, day.month, day.day - day.weekday + 1)
      : DateTime(day.year, day.month);
}

DateTime periodEnd(DateTime now, Period period) {
  final start = periodStart(now, period);
  return period == Period.week
      ? DateTime(start.year, start.month, start.day + 7)
      : DateTime(start.year, start.month + 1);
}

List<Movement> inPeriod(List<Movement> movements, DateTime now, Period period) {
  final start = periodStart(now, period);
  final end = periodEnd(now, period);
  return movements
      .where((m) => !m.date.isBefore(start) && m.date.isBefore(end))
      .toList();
}

Map<String, int> expenseTotals(List<Movement> movements) {
  final totals = <String, int>{};
  for (final m in movements.where((m) => !m.isIncome)) {
    totals.update(
      m.category,
      (value) => value + m.cents,
      ifAbsent: () => m.cents,
    );
  }
  return Map.fromEntries(
    totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
  );
}

class FinanceRepository {
  FinanceRepository(this.db);
  final Database db;

  static Future<FinanceRepository> open() async {
    final db = await openDatabase(
      path.join(await getDatabasesPath(), 'finanzas_ia.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE movements (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL, cents INTEGER NOT NULL, category TEXT NOT NULL, date TEXT NOT NULL, description TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE budgets (category TEXT PRIMARY KEY, cents INTEGER NOT NULL)',
        );
      },
    );
    return FinanceRepository(db);
  }

  Future<List<Movement>> movements() async => (await db.query(
    'movements',
    orderBy: 'date DESC, id DESC',
  )).map(Movement.fromMap).toList();

  Future<void> addMovement(Movement movement) async {
    await db.insert('movements', movement.toMap());
  }

  Future<Map<String, int>> budgets() async {
    final rows = await db.query('budgets');
    return {
      for (final row in rows) row['category'] as String: row['cents'] as int,
    };
  }

  Future<void> saveBudget(String category, int cents) async {
    await db.insert('budgets', {
      'category': category,
      'cents': cents,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

final repositoryProvider = FutureProvider<FinanceRepository>((ref) async {
  final repository = await FinanceRepository.open();
  ref.onDispose(() => repository.db.close());
  return repository;
});

final movementsProvider = FutureProvider<List<Movement>>((ref) async {
  final repository = await ref.watch(repositoryProvider.future);
  return repository.movements();
});

final budgetsProvider = FutureProvider<Map<String, int>>((ref) async {
  final repository = await ref.watch(repositoryProvider.future);
  return repository.budgets();
});
