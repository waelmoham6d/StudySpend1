import 'package:flutter/foundation.dart';

import '../data/transaction_repository.dart';
import '../models/finance_summary.dart';
import '../models/transaction_record.dart';
import '../utils/finance_calculator.dart';
import '../utils/transaction_amount.dart';

/// The write succeeded. Only the read can safely be repeated.
class CommittedRefreshException implements Exception {
  const CommittedRefreshException();
}

/// Loads transactions and local budget settings, notifying the UI on changes.
class FinanceController extends ChangeNotifier {
  FinanceController({required TransactionRepository repository})
      : _repository = repository;

  final TransactionRepository _repository;

  List<TransactionRecord> _transactions = const <TransactionRecord>[];
  int? _monthlyBudgetCents;
  bool _isLoading = true;
  bool _loadStarted = false;
  bool _hasLoaded = false;
  bool _writing = false;
  bool _disposed = false;
  String? _error;

  List<TransactionRecord> get transactions => _transactions;
  int? get monthlyBudgetCents => _monthlyBudgetCents;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isEmpty => _transactions.isEmpty;
  String? get error => _error;
  bool get isWriting => _writing;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  DashboardSummary dashboardSummary([DateTime? now]) =>
      FinanceCalculator.dashboard(_transactions, now ?? DateTime.now());

  InsightsSummary insightsSummary([DateTime? now]) =>
      FinanceCalculator.insights(_transactions, now ?? DateTime.now());

  BudgetStatus budgetStatus([DateTime? now]) => FinanceCalculator.budgetStatus(
        _transactions,
        now ?? DateTime.now(),
        monthlyLimitCents: _monthlyBudgetCents,
      );

  Future<void> load() async {
    if (_disposed || _writing || (_isLoading && _loadStarted)) return;
    _loadStarted = true;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _reload();
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      _hasLoaded = true;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> refresh() => load();

  Future<void> add(TransactionRecord record) => _write(() async {
        _checkAmount(record);
        await _repository.insert(record);
      });

  Future<void> addBatch(List<TransactionRecord> records) => _write(() async {
        for (final type in records.map((row) => row.type).toSet()) {
          if (!fitsTotal(_transactions.followedBy(records), type)) {
            throw RangeError('Transaction total out of range.');
          }
        }
        await _repository.insertBatch(records);
      });

  Future<void> update(TransactionRecord record) => _write(() async {
        _checkAmount(record, replacingId: record.id);
        await _repository.update(record);
      });

  Future<void> delete(int id) => _write(() => _repository.delete(id));

  void _checkAmount(TransactionRecord record, {int? replacingId}) {
    if (record.amountCents <= 0 ||
        !fitsTotal(_transactions, record.type,
            additional: record.amountCents, replacingId: replacingId)) {
      throw RangeError('Transaction total out of range.');
    }
  }

  Future<void> setMonthlyBudget(int? cents) async {
    await _repository.setMonthlyBudgetCents(cents);
    _monthlyBudgetCents = (cents != null && cents > 0) ? cents : null;
    if (!_disposed) notifyListeners();
  }

  Future<void> _write(Future<void> Function() persist) async {
    if (!_loadStarted) await load();
    if (_disposed || _writing || _isLoading || _error != null) {
      throw StateError('Wait for a successful refresh before writing.');
    }
    _writing = true;
    notifyListeners();
    try {
      await persist();
      // A failed read must never cause the insert to be replayed.
      try {
        await _reload();
      } catch (_) {
        try {
          await _reload();
        } catch (error) {
          _error = error.toString();
          throw const CommittedRefreshException();
        }
      }
    } finally {
      _writing = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _reload() async {
    final items = await _repository.getAll();
    final budget = await _repository.getMonthlyBudgetCents();
    _transactions = List<TransactionRecord>.unmodifiable(items);
    _monthlyBudgetCents = budget;
  }
}
