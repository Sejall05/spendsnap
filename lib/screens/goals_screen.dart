import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/financial_goal.dart';
import '../providers/finance_provider.dart';
import '../utils/app_theme.dart';
import '../utils/helpers.dart';
import '../widgets/glass_card.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          backgroundColor: AppColors.background,
          title: const Text(
            'Goals',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 22,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Add goal',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _showGoalSheet(context),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              GlassCard(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.income.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.auto_graph_rounded,
                          color: AppColors.income),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        finance.goalInsight,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (finance.goals.isEmpty)
                const _GoalEmptyState()
              else
                ...finance.goals.map(
                  (goal) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _GoalCard(goal: goal),
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  final FinancialGoal goal;

  const _GoalCard({required this.goal});

  @override
  Widget build(BuildContext context) {
    final color = goal.progress >= 1
        ? AppColors.income
        : goal.isAtRisk
            ? AppColors.warning
            : AppColors.primary;

    return Dismissible(
      key: Key(goal.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.expense.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_rounded, color: AppColors.expense),
      ),
      confirmDismiss: (_) async {
        return showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Delete Goal',
                style: TextStyle(color: AppColors.textPrimary)),
            content: Text(
              'Remove ${goal.title} from your goals?',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete',
                    style: TextStyle(color: AppColors.expense)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => context.read<FinanceProvider>().deleteGoal(goal.id),
      child: GlassCard(
        onTap: () => _showProgressSheet(context, goal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_goalIcon(goal.iconName), color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        goal.daysLeft < 0
                            ? 'Target date passed'
                            : '${goal.daysLeft} days left',
                        style: TextStyle(color: color, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(goal.progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: goal.progress),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOut,
                builder: (_, value, __) => LinearProgressIndicator(
                  value: value,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${formatCurrencyCompact(goal.savedAmount)} saved',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${formatCurrencyCompact(goal.remaining)} left',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalEmptyState extends StatelessWidget {
  const _GoalEmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Column(
        children: [
          const Icon(Icons.flag_rounded, size: 56, color: AppColors.textMuted),
          const SizedBox(height: 14),
          const Text(
            'No goals yet',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _showGoalSheet(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create a financial goal'),
          ),
        ],
      ),
    );
  }
}

void _showGoalSheet(BuildContext context) {
  final titleCtrl = TextEditingController();
  final targetCtrl = TextEditingController();
  final savedCtrl = TextEditingController();
  DateTime targetDate = DateTime.now().add(const Duration(days: 90));
  String iconName = 'savings';

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 22,
            bottom: MediaQuery.of(context).viewInsets.bottom + 22,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New Goal',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Goal title',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Target amount',
                    prefixText: 'Rs ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: savedCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Already saved',
                    prefixText: 'Rs ',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['savings', 'travel', 'laptop', 'emergency']
                      .map(
                        (name) => ChoiceChip(
                          label: Text(name),
                          selected: iconName == name,
                          onSelected: (_) => setState(() => iconName = name),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_rounded),
                  title: Text(formatDate(targetDate)),
                  subtitle: const Text('Target date'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: targetDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 1825)),
                    );
                    if (picked != null) setState(() => targetDate = picked);
                  },
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      final target = double.tryParse(targetCtrl.text) ?? 0;
                      final saved = double.tryParse(savedCtrl.text) ?? 0;
                      if (titleCtrl.text.trim().isEmpty || target <= 0) {
                        return;
                      }
                      await sheetContext.read<FinanceProvider>().addGoal(
                            title: titleCtrl.text.trim(),
                            targetAmount: target,
                            savedAmount: saved.clamp(0, target).toDouble(),
                            targetDate: targetDate,
                            iconName: iconName,
                          );
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                    child: const Text('Save Goal'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _showProgressSheet(BuildContext context, FinancialGoal goal) {
  final ctrl = TextEditingController(text: goal.savedAmount.toStringAsFixed(0));
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 22,
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 22,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            goal.title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
            ],
            decoration: const InputDecoration(
              labelText: 'Saved so far',
              prefixText: 'Rs ',
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () async {
                final saved = double.tryParse(ctrl.text) ?? 0;
                await sheetContext
                    .read<FinanceProvider>()
                    .updateGoalProgress(goal, saved);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
              child: const Text('Update Progress'),
            ),
          ),
        ],
      ),
    ),
  );
}

IconData _goalIcon(String iconName) {
  switch (iconName) {
    case 'travel':
      return Icons.flight_takeoff_rounded;
    case 'laptop':
      return Icons.laptop_mac_rounded;
    case 'emergency':
      return Icons.health_and_safety_rounded;
    default:
      return Icons.savings_rounded;
  }
}
