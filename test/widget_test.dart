import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendsnap/utils/app_theme.dart';
import 'package:spendsnap/widgets/budget_progress_bar.dart';
import 'package:spendsnap/widgets/glass_card.dart';

Widget wrapWidget(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: child),
  );
}

void main() {
  group('GlassCard Widget', () {
    testWidgets('renders child content', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWidget(
        const GlassCard(child: Text('Test Content')),
      ));
      expect(find.text('Test Content'), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (WidgetTester tester) async {
      var tapped = false;
      await tester.pumpWidget(wrapWidget(
        GlassCard(
          onTap: () => tapped = true,
          child: const Text('Tap Me'),
        ),
      ));
      await tester.tap(find.text('Tap Me'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('renders GradientCard child content', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWidget(
        const GradientCard(child: Text('Gradient Child')),
      ));
      expect(find.text('Gradient Child'), findsOneWidget);
    });
  });

  group('BudgetProgressBar Widget', () {
    testWidgets('shows category name', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWidget(
        const BudgetProgressBar(
          category: 'Food',
          spent: 500,
          limit: 1000,
        ),
      ));
      expect(find.text('Food'), findsOneWidget);
    });

    testWidgets('shows Over Budget badge when spent exceeds limit',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWidget(
        const BudgetProgressBar(
          category: 'Shopping',
          spent: 1500,
          limit: 1000,
        ),
      ));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Over Budget'), findsOneWidget);
    });

    testWidgets('shows Near Limit badge when spent is 80-100% of limit',
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWidget(
        const BudgetProgressBar(
          category: 'Transport',
          spent: 850,
          limit: 1000,
        ),
      ));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Near Limit'), findsOneWidget);
    });
  });
}
