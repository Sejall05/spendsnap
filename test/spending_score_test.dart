import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendsnap/models/financial_goal.dart';
import 'package:spendsnap/models/transaction.dart';
import 'package:spendsnap/services/bank_import_service.dart';
import 'package:spendsnap/utils/helpers.dart';

void main() {
  group('SpendingScoreEngine', () {
    test('returns Excellent when savings, budgets, and diversity are healthy', () {
      final score = SpendingScoreEngine.calculate(
        totalIncome: 10000,
        totalExpense: 7000,
        categorySpend: {
          'Food': 1500,
          'Transport': 1000,
          'Shopping': 1500,
          'Entertainment': 1000,
          'Bills': 1000,
          'Health': 500,
          'Education': 500,
        },
        categoryBudgets: {
          'Food': 2000,
          'Transport': 1500,
          'Shopping': 2000,
          'Entertainment': 1500,
        },
      );
      expect(score.score, greaterThanOrEqualTo(80));
      expect(score.label, equals('Excellent'));
    });

    test('returns zero savings score when expense exceeds income', () {
      final score = SpendingScoreEngine.calculate(
        totalIncome: 5000,
        totalExpense: 8000,
        categorySpend: {'Food': 8000},
        categoryBudgets: {'Food': 3000},
      );
      expect(score.savingsScore, equals(0));
      expect(score.score, lessThan(50));
    });

    test('perfect compliance when all categories are within 80% of budget', () {
      final score = SpendingScoreEngine.calculate(
        totalIncome: 10000,
        totalExpense: 3000,
        categorySpend: {'Food': 700, 'Transport': 500},
        categoryBudgets: {'Food': 1000, 'Transport': 1000},
      );
      expect(score.complianceScore, equals(40));
    });

    test('diversity score is low when one category dominates', () {
      final score = SpendingScoreEngine.calculate(
        totalIncome: 10000,
        totalExpense: 5000,
        categorySpend: {'Shopping': 4500, 'Food': 500},
        categoryBudgets: {},
      );
      expect(score.diversityScore, equals(5));
    });

    test('score clamps between 0 and 100', () {
      final score = SpendingScoreEngine.calculate(
        totalIncome: 0,
        totalExpense: 0,
        categorySpend: {},
        categoryBudgets: {},
      );
      expect(score.score, inInclusiveRange(0, 100));
    });
  });

  group('Goal planning logic', () {
    test('calculates progress, remaining amount, and monthly requirement', () {
      final goal = FinancialGoal(
        id: 'g1',
        userId: 'u1',
        title: 'Laptop',
        targetAmount: 60000,
        savedAmount: 15000,
        targetDate: DateTime.now().add(const Duration(days: 90)),
        iconName: 'laptop',
        createdAt: DateTime.now(),
      );
      expect(goal.progress, closeTo(0.25, 0.01));
      expect(goal.remaining, equals(45000));
      expect(goal.monthlyRequired, greaterThan(0));
    });

    test('marks urgent low-progress goals at risk', () {
      final goal = FinancialGoal(
        id: 'g2',
        userId: 'u1',
        title: 'Emergency fund',
        targetAmount: 50000,
        savedAmount: 5000,
        targetDate: DateTime.now().add(const Duration(days: 20)),
        iconName: 'emergency',
        createdAt: DateTime.now(),
      );
      expect(goal.isAtRisk, isTrue);
    });
  });

  group('BankImportService', () {
    test('categorizes food, transport, health, and salary rows', () {
      expect(BankImportService.categorize('UPI SWIGGY DINNER', -480), 'Food');
      expect(BankImportService.categorize('METRO CARD RECHARGE', -300), 'Transport');
      expect(BankImportService.categorize('APOLLO PHARMACY', -620), 'Health');
      expect(BankImportService.categorize('SALARY CREDIT', 45000), 'Salary');
    });

    test('demo statement returns structured import candidates', () {
      final rows = BankImportService.demoStatement();
      expect(rows, isNotEmpty);
      expect(rows.any((row) => row.type == TransactionType.income), isTrue);
      expect(rows.any((row) => row.type == TransactionType.expense), isTrue);
    });
  });

  group('Helpers', () {
    test('formats currency with rupee label', () {
      final result = formatCurrency(1500.5);
      expect(result, contains('Rs'));
      expect(result, contains('1,500'));
    });

    test('returns Today for current date', () {
      expect(formatDate(DateTime.now()), equals('Today'));
    });

    test('returns icons for known and unknown categories', () {
      expect(categoryIcon('Food'), equals(Icons.restaurant_rounded));
      expect(categoryIcon('Unknown'), equals(Icons.attach_money_rounded));
    });
  });
}
