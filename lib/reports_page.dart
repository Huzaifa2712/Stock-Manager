import 'package:flutter/material.dart';

import 'models.dart';
import 'sheets.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  String _money(double v) => 'Rs ${v.round()}';

  double _sum(List<Expense> ex, String category) => ex
      .where((e) => e.category == category)
      .fold<double>(0, (s, e) => s + e.amount);

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      final all = store.expenses;
      final total = all.fold<double>(0, (s, e) => s + e.amount);
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: 'Reports',
                subtitle: 'Kharche ka hisaab',
                action: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => showExpenseSheet(ctx),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add expense'),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF36AB6C), kPrimaryDark]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total expenses', style: TextStyle(color: Colors.white70)),
                          const SizedBox(height: 4),
                          Text(
                            _money(total),
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final c in expenseCategories)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c, style: const TextStyle(color: kMuted, fontSize: 12.5)),
                                    const SizedBox(height: 2),
                                    Text(
                                      _money(_sum(all, c)),
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SectionTitle(title: 'History'),
                    if (all.isEmpty)
                      const EmptyNote(text: 'Abhi koi kharcha record nahi hua.'),
                    for (final e in all)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          title: Text('${e.category} • ${_money(e.amount)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                          subtitle: Text(
                            '${e.date.day}/${e.date.month}/${e.date.year}${e.note.isEmpty ? '' : ' • ${e.note}'}',
                            style: const TextStyle(color: kMuted),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: kMuted),
                            onPressed: () => store.removeExpense(e.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
