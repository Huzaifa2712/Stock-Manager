import 'package:flutter/material.dart';

import 'models.dart';
import 'sheets.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

const _filterLabels = <String, String>{
  'all': 'All',
  'in': 'In stock',
  'low': 'Low',
  'out': 'Out',
  'expiring': 'Expiring',
};

class InventoryScreen extends StatefulWidget {
  final String? section;
  final String filter;
  const InventoryScreen({super.key, this.section, this.filter = 'all'});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late String _filter = widget.filter;
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(StockItem it, DateTime now) {
    if (widget.section != null && it.section != widget.section) return false;
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty && !it.name.toLowerCase().contains(q)) return false;
    final s = statusOf(it, now);
    switch (_filter) {
      case 'in':
        return s != StockStatus.out;
      case 'low':
        return s == StockStatus.low;
      case 'out':
        return s == StockStatus.out;
      case 'expiring':
        return s == StockStatus.expiring || s == StockStatus.expired;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = Navigator.of(context).canPop();
    return Live(builder: (ctx) {
      final now = DateTime.now();
      final list = store.items.where((it) => _matches(it, now)).toList();
      return Scaffold(
        // Opened from Home (pushed route): it needs its own add button.
        floatingActionButton: canGoBack
            ? FloatingActionButton.extended(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add item', style: TextStyle(fontWeight: FontWeight.w700)),
                onPressed: () => showItemSheet(ctx, defaultSection: widget.section),
              )
            : null,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PageHeader(
                title: widget.section ?? 'Inventory',
                subtitle: '${list.length} items',
                showBack: canGoBack,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: SearchBox(
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final f in _filterLabels.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f.value),
                          selected: _filter == f.key,
                          selectedColor: kPrimary.withOpacity(0.18),
                          onSelected: (_) => setState(() => _filter = f.key),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: list.isEmpty
                    ? const EmptyNote(text: 'Is filter mein koi item nahi.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        itemCount: list.length,
                        itemBuilder: (_, i) => ItemTile(
                          item: list[i],
                          onTap: () => showItemSheet(ctx, item: list[i]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
