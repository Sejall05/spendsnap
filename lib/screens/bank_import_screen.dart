import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../services/bank_import_service.dart';
import '../utils/app_theme.dart';
import '../utils/helpers.dart';

class BankImportScreen extends StatefulWidget {
  const BankImportScreen({super.key});

  @override
  State<BankImportScreen> createState() => _BankImportScreenState();
}

class _BankImportScreenState extends State<BankImportScreen> {
  late final List<BankImportCandidate> _items;
  late final Set<int> _selected;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _items = BankImportService.demoStatement();
    _selected = Set<int>.from(Iterable.generate(_items.length));
  }

  Future<void> _importSelected() async {
    if (_selected.isEmpty) return;
    setState(() => _isSaving = true);
    final finance = context.read<FinanceProvider>();
    var imported = 0;
    for (final index in _selected) {
      final item = _items[index];
      final ok = await finance.addTransaction(
        title: item.title,
        amount: item.amount,
        type: item.type,
        category: item.category,
        date: item.date,
        note: item.source,
      );
      if (ok) imported++;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$imported transaction${imported == 1 ? '' : 's'} imported')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bank Import'),
        actions: [
          TextButton(
            onPressed: _selected.length == _items.length
                ? null
                : () => setState(() {
                      _selected
                        ..clear()
                        ..addAll(Iterable.generate(_items.length));
                    }),
            child: const Text('Select All'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Review the demo bank feed before importing. Real bank APIs can be connected behind this screen when a provider exposes an approved API.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          ..._items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isSelected = _selected.contains(index);
            final color = item.type.name == 'income'
                ? AppColors.income
                : AppColors.expense;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CheckboxListTile(
                value: isSelected,
                onChanged: (value) => setState(() {
                  if (value == true) {
                    _selected.add(index);
                  } else {
                    _selected.remove(index);
                  }
                }),
                activeColor: AppColors.primary,
                tileColor: AppColors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border),
                ),
                secondary: Icon(categoryIcon(item.category), color: color),
                title: Text(
                  "${item.title}  ${item.type.name == 'income' ? '+' : '-'}${formatCurrency(item.amount)}",
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${item.category} - ${formatDate(item.date)}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                controlAffinity: ListTileControlAffinity.trailing,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                dense: false,
                isThreeLine: false,
                visualDensity: VisualDensity.compact,
                checkColor: Colors.white,
              ),
            );
          }),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isSaving || _selected.isEmpty ? null : _importSelected,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.cloud_download_rounded),
              label: Text('Import ${_selected.length} selected'),
            ),
          ),
        ),
      ),
    );
  }
}
