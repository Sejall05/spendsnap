import '../models/transaction.dart';

class BankImportCandidate {
  final String title;
  final double amount;
  final TransactionType type;
  final String category;
  final DateTime date;
  final String source;

  const BankImportCandidate({
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    required this.source,
  });
}

class BankImportService {
  static List<BankImportCandidate> demoStatement() {
    final now = DateTime.now();
    final rows = [
      ('UPI SWIGGY DINNER', -480.0, now.subtract(const Duration(days: 1))),
      ('METRO CARD RECHARGE', -300.0, now.subtract(const Duration(days: 2))),
      ('SALARY CREDIT ACME', 45000.0, now.subtract(const Duration(days: 3))),
      ('APOLLO PHARMACY', -620.0, now.subtract(const Duration(days: 5))),
      ('NETFLIX SUBSCRIPTION', -649.0, now.subtract(const Duration(days: 6))),
    ];

    return rows.map((row) {
      final rawTitle = row.$1;
      final amount = row.$2;
      return BankImportCandidate(
        title: _cleanTitle(rawTitle),
        amount: amount.abs(),
        type: amount >= 0 ? TransactionType.income : TransactionType.expense,
        category: categorize(rawTitle, amount),
        date: row.$3,
        source: 'Demo bank statement',
      );
    }).toList();
  }

  static String categorize(String description, double signedAmount) {
    final text = description.toLowerCase();
    if (signedAmount > 0) {
      if (text.contains('salary')) return 'Salary';
      if (text.contains('freelance')) return 'Freelance';
      if (text.contains('interest') || text.contains('dividend')) {
        return 'Investment';
      }
      return 'Other';
    }
    if (text.contains('swiggy') ||
        text.contains('zomato') ||
        text.contains('cafe') ||
        text.contains('restaurant')) {
      return 'Food';
    }
    if (text.contains('metro') ||
        text.contains('uber') ||
        text.contains('ola') ||
        text.contains('fuel')) {
      return 'Transport';
    }
    if (text.contains('amazon') ||
        text.contains('myntra') ||
        text.contains('store')) {
      return 'Shopping';
    }
    if (text.contains('electricity') ||
        text.contains('recharge') ||
        text.contains('bill')) {
      return 'Bills';
    }
    if (text.contains('pharmacy') ||
        text.contains('hospital') ||
        text.contains('clinic')) {
      return 'Health';
    }
    if (text.contains('netflix') ||
        text.contains('movie') ||
        text.contains('spotify')) {
      return 'Entertainment';
    }
    return 'Other';
  }

  static String _cleanTitle(String value) {
    final words = value
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map((word) => word[0] + word.substring(1).toLowerCase());
    return words.join(' ');
  }
}
