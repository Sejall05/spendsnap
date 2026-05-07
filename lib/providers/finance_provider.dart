import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../models/budget.dart';
import '../models/financial_goal.dart';
import '../utils/helpers.dart';

class FinanceProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _userId;
  List<Transaction> _transactions = [];
  List<Budget> _budgets = [];
  List<FinancialGoal> _goals = [];
  bool _isLoading = false;
  String? _error;

  // Cached offline fallback value
  double _cachedBalance = 0;

  StreamSubscription? _txSub;
  StreamSubscription? _budgetSub;
  StreamSubscription? _goalSub;

  // Getters
  List<Transaction> get transactions => _transactions;
  List<Budget> get budgets => _budgets;
  List<FinancialGoal> get goals => _goals;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Current month transactions
  List<Transaction> get currentMonthTransactions {
    final now = DateTime.now();
    return _transactions
        .where((t) => t.date.month == now.month && t.date.year == now.year)
        .toList();
  }

  double get totalIncome {
    return currentMonthTransactions
        .where((t) => t.type == TransactionType.income)
        .fold(0, (acc, t) => acc + t.amount);
  }

  double get totalExpense {
    return currentMonthTransactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (acc, t) => acc + t.amount);
  }

  double get netBalance => totalIncome - totalExpense;

  // All-time balance
  double get allTimeBalance {
    final income = _transactions
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0, (acc, t) => acc + t.amount);
    final expense = _transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (acc, t) => acc + t.amount);
    return income - expense;
  }

  // Category spend map for current month
  Map<String, double> get categorySpend {
    final map = <String, double>{};
    for (final t in currentMonthTransactions) {
      if (t.type == TransactionType.expense) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
    }
    return map;
  }

  // Category budget map
  Map<String, double> get categoryBudgets {
    final now = DateTime.now();
    final map = <String, double>{};
    for (final b in _budgets) {
      if (b.month == now.month && b.year == now.year) {
        map[b.category] = b.limit;
      }
    }
    return map;
  }

  // SpendingScore
  SpendingScore get spendingScore => SpendingScoreEngine.calculate(
        totalIncome: totalIncome,
        totalExpense: totalExpense,
        categorySpend: categorySpend,
        categoryBudgets: categoryBudgets,
      );

  double get recommendedMonthlyGoalSaving {
    if (_goals.isEmpty) return 0;
    return _goals.fold<double>(0, (sum, goal) => sum + goal.monthlyRequired);
  }

  String get goalInsight {
    if (_goals.isEmpty) {
      return 'Create a goal to turn monthly savings into a plan.';
    }
    final atRisk = _goals.where((goal) => goal.isAtRisk).toList();
    if (atRisk.isNotEmpty) {
      return '${atRisk.first.title} needs attention. Add ${formatCurrencyCompact(atRisk.first.monthlyRequired)} per month to stay on track.';
    }
    final completed = _goals.where((goal) => goal.progress >= 1).length;
    if (completed > 0) {
      return '$completed goal${completed == 1 ? '' : 's'} funded. Nice work.';
    }
    return 'Set aside ${formatCurrencyCompact(recommendedMonthlyGoalSaving)} per month across active goals.';
  }

  // Recent transactions (last 10)
  List<Transaction> get recentTransactions {
    final sorted = [..._transactions]..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(10).toList();
  }

  // Last 6 months data for chart
  List<MonthlyData> get last6MonthsData {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final month = DateTime(now.year, now.month - (5 - i), 1);
      final txs = _transactions.where(
          (t) => t.date.month == month.month && t.date.year == month.year);
      final income = txs
          .where((t) => t.type == TransactionType.income)
          .fold<double>(0, (acc, t) => acc + t.amount);
      final expense = txs
          .where((t) => t.type == TransactionType.expense)
          .fold<double>(0, (acc, t) => acc + t.amount);
      return MonthlyData(month: month, income: income, expense: expense);
    });
  }

  // Offline cached balance
  double get cachedBalance => _cachedBalance;

  // Init / load
  void init(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _loadCachedBalance();
    _subscribeTransactions();
    _subscribeBudgets();
    _subscribeGoals();
  }

  @override
  void dispose() {
    _txSub?.cancel();
    _budgetSub?.cancel();
    _goalSub?.cancel();
    super.dispose();
  }

  void _subscribeTransactions() {
    _txSub?.cancel();
    _isLoading = true;
    notifyListeners();

    _txSub = _db
        .collection('transactions')
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .listen(
      (snap) {
        _transactions = snap.docs.map(Transaction.fromDoc).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        _isLoading = false;
        _error = null;
        _saveCachedBalance();
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _error = 'Failed to load transactions. Using cached data.';
        notifyListeners();
      },
    );
  }

  void _subscribeBudgets() {
    _budgetSub?.cancel();
    _budgetSub = _db
        .collection('budgets')
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .listen(
      (snap) {
        _budgets = snap.docs.map(Budget.fromDoc).toList();
        notifyListeners();
      },
      onError: (_) {},
    );
  }

  void _subscribeGoals() {
    _goalSub?.cancel();
    _goalSub = _db
        .collection('goals')
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .listen(
      (snap) {
        _goals = snap.docs.map(FinancialGoal.fromDoc).toList()
          ..sort((a, b) => a.targetDate.compareTo(b.targetDate));
        notifyListeners();
      },
      onError: (_) {},
    );
  }

  // CRUD: transactions
  Future<bool> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    try {
      final tx = Transaction(
        id: '',
        userId: _userId!,
        title: title,
        amount: amount,
        type: type,
        category: category,
        date: date,
        note: note,
      );
      await _db.collection('transactions').add(tx.toMap());
      return true;
    } catch (e) {
      _error = 'Failed to add transaction.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTransaction(Transaction tx) async {
    try {
      await _db.collection('transactions').doc(tx.id).update(tx.toMap());
      return true;
    } catch (e) {
      _error = 'Failed to update transaction.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTransaction(String id) async {
    try {
      await _db.collection('transactions').doc(id).delete();
      return true;
    } catch (e) {
      _error = 'Failed to delete transaction.';
      notifyListeners();
      return false;
    }
  }

  // CRUD: budgets
  Future<bool> setBudget({
    required String category,
    required double limit,
    required int month,
    required int year,
  }) async {
    try {
      final existing = _budgets.where(
          (b) => b.category == category && b.month == month && b.year == year);
      if (existing.isNotEmpty) {
        await _db
            .collection('budgets')
            .doc(existing.first.id)
            .update({'limit': limit});
      } else {
        final budget = Budget(
          id: '',
          userId: _userId!,
          category: category,
          limit: limit,
          month: month,
          year: year,
        );
        await _db.collection('budgets').add(budget.toMap());
      }
      return true;
    } catch (e) {
      _error = 'Failed to set budget.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteBudget(String id) async {
    try {
      await _db.collection('budgets').doc(id).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> addGoal({
    required String title,
    required double targetAmount,
    required double savedAmount,
    required DateTime targetDate,
    required String iconName,
  }) async {
    try {
      final goal = FinancialGoal(
        id: '',
        userId: _userId!,
        title: title,
        targetAmount: targetAmount,
        savedAmount: savedAmount,
        targetDate: targetDate,
        iconName: iconName,
        createdAt: DateTime.now(),
      );
      await _db.collection('goals').add(goal.toMap());
      return true;
    } catch (e) {
      _error = 'Failed to save goal.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateGoalProgress(FinancialGoal goal, double savedAmount) async {
    try {
      await _db.collection('goals').doc(goal.id).update({
        'savedAmount': savedAmount.clamp(0, goal.targetAmount).toDouble(),
      });
      return true;
    } catch (e) {
      _error = 'Failed to update goal.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGoal(String id) async {
    try {
      await _db.collection('goals').doc(id).delete();
      return true;
    } catch (e) {
      _error = 'Failed to delete goal.';
      notifyListeners();
      return false;
    }
  }

  // Offline cache
  Future<void> _saveCachedBalance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('cached_balance_$_userId', allTimeBalance);
    } catch (_) {}
  }

  Future<void> _loadCachedBalance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedBalance = prefs.getDouble('cached_balance_$_userId') ?? 0;
      notifyListeners();
    } catch (_) {}
  }

  void clearData() {
    _txSub?.cancel();
    _budgetSub?.cancel();
    _goalSub?.cancel();
    _transactions = [];
    _budgets = [];
    _goals = [];
    _userId = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

class MonthlyData {
  final DateTime month;
  final double income;
  final double expense;

  MonthlyData(
      {required this.month, required this.income, required this.expense});
}
