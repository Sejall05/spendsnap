import 'package:cloud_firestore/cloud_firestore.dart';

class FinancialGoal {
  final String id;
  final String userId;
  final String title;
  final double targetAmount;
  final double savedAmount;
  final DateTime targetDate;
  final String iconName;
  final DateTime createdAt;

  FinancialGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    required this.targetDate,
    required this.iconName,
    required this.createdAt,
  });

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  double get remaining => (targetAmount - savedAmount).clamp(0.0, targetAmount);

  int get daysLeft {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return end.difference(start).inDays;
  }

  double get monthlyRequired {
    final monthsLeft = (daysLeft / 30).ceil().clamp(1, 240).toInt();
    return remaining / monthsLeft;
  }

  bool get isAtRisk => progress < 0.5 && daysLeft < 45 && remaining > 0;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'targetAmount': targetAmount,
      'savedAmount': savedAmount,
      'targetDate': Timestamp.fromDate(targetDate),
      'iconName': iconName,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory FinancialGoal.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FinancialGoal(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      targetAmount: (data['targetAmount'] ?? 0).toDouble(),
      savedAmount: (data['savedAmount'] ?? 0).toDouble(),
      targetDate: (data['targetDate'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 90)),
      iconName: data['iconName'] ?? 'savings',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
