import 'package:sqflite/sqflite.dart';

import '../models/transaction_record.dart';
import 'app_database.dart';

/// All SQLite access for transactions and local preferences lives here.
class TransactionRepository {
  TransactionRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  static const String _monthlyBudgetKey = 'monthly_budget_cents';

  final AppDatabase _database;

  Future<List<TransactionRecord>> getAll() async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.transactionsTable,
      orderBy: 'date DESC, created_at DESC, id DESC',
    );
    return rows.map(TransactionRecord.fromMap).toList();
  }

  Future<int> count() async {
    final db = await _database.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${AppDatabase.transactionsTable}',
    );
    return (result.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> insert(TransactionRecord record) async {
    final db = await _database.database;
    return db.insert(
      AppDatabase.transactionsTable,
      record.toMap(includeId: false),
    );
  }

  Future<void> insertBatch(List<TransactionRecord> records) async {
    if (records.isEmpty) return;
    final db = await _database.database;
    final batch = db.batch();
    for (final record in records) {
      batch.insert(
        AppDatabase.transactionsTable,
        record.toMap(includeId: false),
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> update(TransactionRecord record) async {
    final id = record.id;
    if (id == null) {
      throw ArgumentError('Cannot update a transaction without an id.');
    }
    final db = await _database.database;
    final changed = await db.update(
      AppDatabase.transactionsTable,
      record.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw StateError('Transaction no longer exists.');
  }

  Future<void> delete(int id) async {
    final db = await _database.database;
    final changed = await db.delete(
      AppDatabase.transactionsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw StateError('Transaction no longer exists.');
  }

  Future<int?> getMonthlyBudgetCents() async {
    final raw = await getPreference(_monthlyBudgetKey);
    if (raw == null) return null;
    final parsed = int.tryParse(raw);
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  Future<void> setMonthlyBudgetCents(int? cents) async {
    if (cents == null || cents <= 0) {
      await deletePreference(_monthlyBudgetKey);
      return;
    }
    await setPreference(_monthlyBudgetKey, cents.toString());
  }

  Future<String?> getPreference(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      AppDatabase.preferencesTable,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setPreference(String key, String value) async {
    final db = await _database.database;
    await db.insert(
      AppDatabase.preferencesTable,
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deletePreference(String key) async {
    final db = await _database.database;
    await db.delete(
      AppDatabase.preferencesTable,
      where: 'key = ?',
      whereArgs: [key],
    );
  }
}
