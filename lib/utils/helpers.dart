import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final _currencyFormatter = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs ',
  decimalDigits: 2,
);

final _compactFormatter = NumberFormat.compact(locale: 'en_IN');

String formatCurrency(double amount) => _currencyFormatter.format(amount);

String formatCurrencyCompact(double amount) =>
    'Rs ${_compactFormatter.format(amount)}';

String formatDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final d = DateTime(date.year, date.month, date.day);

  if (d == today) return 'Today';
  if (d == yesterday) return 'Yesterday';
  return DateFormat('dd MMM yyyy').format(date);
}

String formatMonthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

String formatShortDate(DateTime date) => DateFormat('dd MMM').format(date);

IconData categoryIcon(String category) {
  switch (category) {
    case 'Food':
      return Icons.restaurant_rounded;
    case 'Transport':
      return Icons.directions_car_rounded;
    case 'Shopping':
      return Icons.shopping_bag_rounded;
    case 'Bills':
      return Icons.receipt_long_rounded;
    case 'Health':
      return Icons.favorite_rounded;
    case 'Entertainment':
      return Icons.movie_rounded;
    case 'Education':
      return Icons.school_rounded;
    case 'Salary':
      return Icons.account_balance_rounded;
    case 'Freelance':
      return Icons.laptop_rounded;
    case 'Investment':
      return Icons.trending_up_rounded;
    case 'Gift':
      return Icons.card_giftcard_rounded;
    default:
      return Icons.attach_money_rounded;
  }
}

class SpendingScoreEngine {
  static SpendingScore calculate({
    required double totalIncome,
    required double totalExpense,
    required Map<String, double> categorySpend,
    required Map<String, double> categoryBudgets,
  }) {
    double savingsScore;
    if (totalIncome > 0) {
      final savingsRate = (totalIncome - totalExpense) / totalIncome;
      if (savingsRate >= 0.20) {
        savingsScore = 30;
      } else if (savingsRate >= 0.10) {
        savingsScore = 20;
      } else if (savingsRate >= 0) {
        savingsScore = 10;
      } else {
        savingsScore = 0;
      }
    } else {
      savingsScore = 0;
    }

    double complianceScore = 40;
    final budgetedCategories =
        categoryBudgets.entries.where((entry) => entry.value > 0).toList();
    if (budgetedCategories.isNotEmpty) {
      var withinBudget = 0;
      var nearBudget = 0;
      for (final entry in budgetedCategories) {
        final spent = categorySpend[entry.key] ?? 0;
        final ratio = spent / entry.value;
        if (ratio <= 0.8) {
          withinBudget++;
        } else if (ratio <= 1.0) {
          nearBudget++;
        }
      }
      final complianceRatio =
          (withinBudget + nearBudget * 0.5) / budgetedCategories.length;
      complianceScore = (complianceRatio * 40).clamp(0, 40);
    }

    double diversityScore = 30;
    if (totalExpense > 0 && categorySpend.isNotEmpty) {
      final topSpend = categorySpend.values
          .fold<double>(0, (previous, value) => value > previous ? value : previous);
      final concentration = topSpend / totalExpense;
      if (concentration <= 0.30) {
        diversityScore = 30;
      } else if (concentration <= 0.50) {
        diversityScore = 20;
      } else if (concentration <= 0.70) {
        diversityScore = 10;
      } else {
        diversityScore = 5;
      }
    }

    final total =
        (savingsScore + complianceScore + diversityScore).round().clamp(0, 100);

    String label;
    String advice;
    Color labelColor;

    if (total >= 80) {
      label = 'Excellent';
      advice = 'Great job! Your finances are in strong shape.';
      labelColor = const Color(0xFF00D4AA);
    } else if (total >= 60) {
      label = 'Good';
      advice = 'You are doing well. Keep watching budget categories.';
      labelColor = const Color(0xFF6C63FF);
    } else if (total >= 40) {
      label = 'Fair';
      advice = 'Reduce top spending categories and increase savings.';
      labelColor = const Color(0xFFFFC300);
    } else {
      label = 'Needs Work';
      advice = 'Spending exceeds income or budgets. Review expenses now.';
      labelColor = const Color(0xFFFF6B6B);
    }

    return SpendingScore(
      score: total,
      label: label,
      advice: advice,
      labelColor: labelColor,
      savingsScore: savingsScore.round(),
      complianceScore: complianceScore.round(),
      diversityScore: diversityScore.round(),
    );
  }
}

class SpendingScore {
  final int score;
  final String label;
  final String advice;
  final Color labelColor;
  final int savingsScore;
  final int complianceScore;
  final int diversityScore;

  SpendingScore({
    required this.score,
    required this.label,
    required this.advice,
    required this.labelColor,
    required this.savingsScore,
    required this.complianceScore,
    required this.diversityScore,
  });
}
