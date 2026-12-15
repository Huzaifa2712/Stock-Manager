import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kGreen = Color(0xFF1E8A56);
const kGreenDark = Color(0xFF16603C);
const kBg = Color(0xFFF4F6F5);

final Store store = Store();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  store.load();
  runApp(const StockApp());
}

// ---------- Models ----------

class StockItem {
  final String id;
  String name;
  String section;
  int qty;
  String unit;
  int? expMonth;
  int? expYear;

  StockItem({
    required this.id,
    required this.name,
    required this.section,
    required this.qty,
    required this.unit,
    this.expMonth,
    this.expYear,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'section': section,
        'qty': qty,
        'unit': unit,
        'expMonth': expMonth,
        'expYear': expYear,
      };

  factory StockItem.fromJson(Map<String, dynamic> j) => StockItem(
        id: j['id'] as String,
        name: j['name'] as String,
        section: j['section'] as String,
        qty: (j['qty'] as num).toInt(),
        unit: j['unit'] as String? ?? '',
        expMonth: (j['expMonth'] as num?)?.toInt(),
        expYear: (j['expYear'] as num?)?.toInt(),
      );

  bool get isOut => qty <= 0;
  bool get isLow => qty > 0 && qty <= 1;

  DateTime? get _expiryEnd {
    if (expMonth == null || expYear == null) return null;
    // Day 0 of the next month is the last day of this month.
    return DateTime(expYear!, expMonth! + 1, 0);
  }

  bool get isExpired {
    final end = _expiryEnd;
    return end != null && end.isBefore(DateTime.now());
  }

  bool get isExpiringSoon {
    final end = _expiryEnd;
    if (end == null || isExpired) return false;
    return end.difference(DateTime.now()).inDays <= 60;
  }
}

class Expense {
  final String id;
  final String category;
  final double amount;
  final DateTime date;
  final String note;

  Expense({
    required this.id,
    required this.category,
    required this.amount,
    required this.date,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        category: j['category'] as String,
        amount: (j['amount'] as num).toDouble(),
        date: DateTime.parse(j['date'] as String),
        note: j['note'] as String? ?? '',
      );
}

const expenseCategories = ['Groceries', 'Medicines', 'Other'];

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

Color statusColor(StockItem it) {
  if (it.isOut) return Colors.red;
  if (it.isExpired) return Colors.deepOrange;
  if (it.isLow) return Colors.orange;
  if (it.isExpiringSoon) return Colors.purple;
  return kGreen;
}

String statusText(StockItem it) {
  if (it.isOut) return 'Out';
  if (it.isExpired) return 'Expired';
  if (it.isLow) return 'Low';
  if (it.isExpiringSoon) return 'Expiring';
  return 'In stock';
}

String expiryText(StockItem it) {
  if (it.expMonth == null || it.expYear == null) return '';
  return ' • Exp ${it.expMonth.toString().padLeft(2, '0')}/${it.expYear}';
}

// ---------- Store (local data, saved on phone) ----------

class Store extends ChangeNotifier {
  static const _itemsKey = 'items_v1';
  static const _sectionsKey = 'sections_v1';
  static const _expensesKey = 'expenses_v1';

  List<String> sections = ['Groceries', 'Medicines', 'Cleaning'];
  List<StockItem> items = [];
  List<Expense> expenses = [];
  bool loaded = false;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString(_sectionsKey);
      if (s != null) sections = List<String>.from(jsonDecode(s) as List);
      final i = p.getString(_itemsKey);
      if (i != null) {
        items = (jsonDecode(i) as List)
            .map((e) => StockItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      final e = p.getString(_expensesKey);
      if (e != null) {
        expenses = (jsonDecode(e) as List)
            .map((x) => Expense.fromJson(Map<String, dynamic>.from(x as Map)))
            .toList();
      }
    } catch (_) {
      // Corrupt data: start empty rather than crash.
    }
    if (sections.isEmpty) sections = ['Groceries'];
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_sectionsKey, jsonEncode(sections));
    await p.setString(_itemsKey, jsonEncode(items.map((e) => e.toJson()).toList()));
    await p.setString(_expensesKey, jsonEncode(expenses.map((e) => e.toJson()).toList()));
  }

  /// Call after changing any item or expense in place.
  void save() {
    notifyListeners();
    _persist();
  }

  void addItem(StockItem it) {
    items.add(it);
    save();
  }

  void removeItem(String id) {
    items.removeWhere((e) => e.id == id);
    save();
  }

  void changeQty(StockItem it, int delta) {
    it.qty = (it.qty + delta).clamp(0, 9999).toInt();
    save();
  }

  /// Returns false if the name is empty or already exists.
  bool addSection(String name) {
    final n = name.trim();
    if (n.isEmpty || sections.contains(n)) return false;
    sections.add(n);
    save();
    return true;
  }

  /// A section can be removed only when it is empty and is not the last one.
  bool removeSection(String name) {
    if (sections.length <= 1) return false;
    if (items.any((e) => e.section == name)) return false;
    sections.remove(name);
    save();
    return true;
  }

  void addExpense(Expense e) {
    expenses.insert(0, e);
    save();
  }

  void removeExpense(String id) {
    expenses.removeWhere((e) => e.id == id);
    save();
  }
}

// ---------- App shell ----------

class StockApp extends StatelessWidget {
  const StockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stock Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
        scaffoldBackgroundColor: kBg,
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
      ),
      home: const Root(),
    );
  }
}

class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  int tab = 0;

  void goTab(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.loaded) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return Scaffold(
          body: IndexedStack(
            index: tab,
            children: [
              HomeTab(onTab: goTab),
              const InventoryScreen(),
              const ReportsScreen(),
              const SettingsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: goTab,
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Inventory'),
              NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Reports'),
              NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings'),
            ],
          ),
        );
      },
    );
  }
}

// ---------- Shared widgets ----------

class StatusPill extends StatelessWidget {
  final StockItem item;
  const StatusPill({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(item);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(statusText(item),
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class ItemTile extends StatelessWidget {
  final StockItem item;
  final VoidCallback onTap;
  const ItemTile({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${item.section}${expiryText(item)}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusPill(item: item),
            IconButton(
              tooltip: 'Less',
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: () => store.changeQty(item, -1),
            ),
            Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.w800)),
            IconButton(
              tooltip: 'More',
              icon: const Icon(Icons.add_circle_outline, color: kGreen),
              onPressed: () => store.changeQty(item, 1),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showItemSheet(BuildContext context, {StockItem? item, String? defaultSection}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ItemForm(item: item, defaultSection: defaultSection),
  );
}

// ---------- Home ----------

class HomeTab extends StatefulWidget {
  final void Function(int) onTab;
  const HomeTab({super.key, required this.onTab});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String query = '';

  void openInventory({String? section, String filter = 'all'}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => InventoryScreen(section: section, filter: filter),
    ));
  }

  Future<void> addSectionDialog() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add new section'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Toiletries'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) store.addSection(c.text);
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = store.items;
    final lowCount = items.where((e) => e.isLow || e.isOut).length;
    final expiringCount = items.where((e) => e.isExpiringSoon || e.isExpired).length;
    final q = query.trim().toLowerCase();
    final results = q.isEmpty
        ? <StockItem>[]
        : items.where((e) => e.name.toLowerCase().contains(q)).toList();
    final recent = items.reversed.take(5).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 56),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF36AB6C), kGreenDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.inventory_2, color: Colors.white),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Stock Manager',
                          style: TextStyle(
                              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      Text('Manage • Track • Care', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -26),
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: InputDecoration(
                      hintText: 'Search items or sections...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                if (q.isNotEmpty) ...[
                  Text('Results (${results.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (results.isEmpty)
                    const Text('Koi item nahi mila. Naya item add karein.'),
                  ...results.map((it) => ItemTile(item: it, onTap: () => showItemSheet(context, item: it))),
                  const SizedBox(height: 16),
                ],
                Transform.translate(
                  offset: const Offset(0, -20),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Total Items',
                          value: '${items.length}',
                          icon: Icons.inventory_2,
                          color: kGreen,
                          onTap: () => openInventory(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          label: 'Low Stock',
                          value: '$lowCount',
                          icon: Icons.warning_amber_rounded,
                          color: Colors.red,
                          onTap: () => openInventory(filter: 'low'),
                        ),
                      ),
                    ],
                  ),
                ),
                const _SectionTitle(title: 'Sections'),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                  children: [
                    for (final s in store.sections)
                      _SectionCard(
                        name: s,
                        count: items.where((e) => e.section == s).length,
                        onTap: () => openInventory(section: s),
                      ),
                    _AddSectionCard(onTap: addSectionDialog),
                  ],
                ),
                const _SectionTitle(title: 'Quick Actions'),
                Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        label: 'Add Item',
                        icon: Icons.add_circle,
                        color: kGreen,
                        onTap: () => showItemSheet(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickAction(
                        label: 'Low Stock',
                        icon: Icons.warning_amber,
                        color: Colors.orange,
                        onTap: () => openInventory(filter: 'low'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickAction(
                        label: 'Expiry ($expiringCount)',
                        icon: Icons.event,
                        color: Colors.purple,
                        onTap: () => openInventory(filter: 'expiring'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickAction(
                        label: 'Reports',
                        icon: Icons.bar_chart,
                        color: Colors.blue,
                        onTap: () => widget.onTab(2),
                      ),
                    ),
                  ],
                ),
                const _SectionTitle(title: 'Recent Items'),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Abhi koi item nahi. + dabakar item add karein.'),
                  ),
                ...recent.map((it) => ItemTile(item: it, onTap: () => showItemSheet(context, item: it))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback onTap;
  const _SectionCard({required this.name, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.category_outlined, color: kGreen, size: 30),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text('$count items', style: const TextStyle(color: Colors.black54)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddSectionCard extends StatelessWidget {
  final VoidCallback onTap;
  const _AddSectionCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kGreen, style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: kGreen, size: 30),
            Text('Add New Section', style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}

// ---------- Inventory ----------

class InventoryScreen extends StatefulWidget {
  final String? section;
  final String filter;
  const InventoryScreen({super.key, this.section, this.filter = 'all'});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late String filter = widget.filter;
  String query = '';

  static const filters = {
    'all': 'All',
    'in': 'In stock',
    'low': 'Low',
    'out': 'Out',
    'expiring': 'Expiring',
  };

  bool matches(StockItem it) {
    if (widget.section != null && it.section != widget.section) return false;
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty && !it.name.toLowerCase().contains(q)) return false;
    switch (filter) {
      case 'in':
        return !it.isOut;
      case 'low':
        return it.isLow;
      case 'out':
        return it.isOut;
      case 'expiring':
        return it.isExpiringSoon || it.isExpired;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = store.items.where(matches).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(widget.section ?? 'Inventory',
            style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kGreenDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
        onPressed: () => showItemSheet(context, defaultSection: widget.section),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: 'Search...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.value),
                      selected: filter == f.key,
                      onSelected: (_) => setState(() => filter = f.key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Is filter mein koi item nahi.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: list.length,
                    itemBuilder: (_, i) => ItemTile(
                      item: list[i],
                      onTap: () => showItemSheet(context, item: list[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class ItemForm extends StatefulWidget {
  final StockItem? item;
  final String? defaultSection;
  const ItemForm({super.key, this.item, this.defaultSection});

  @override
  State<ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<ItemForm> {
  late final TextEditingController name;
  late final TextEditingController qty;
  late final TextEditingController unit;
  late final TextEditingController year;
  late String section;
  int? month;
  String? error;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    name = TextEditingController(text: it?.name ?? '');
    qty = TextEditingController(text: (it?.qty ?? 1).toString());
    unit = TextEditingController(text: it?.unit ?? 'pcs');
    year = TextEditingController(text: it?.expYear?.toString() ?? '');
    month = it?.expMonth;
    section = it?.section ?? widget.defaultSection ?? store.sections.first;
    if (!store.sections.contains(section)) section = store.sections.first;
  }

  @override
  void dispose() {
    name.dispose();
    qty.dispose();
    unit.dispose();
    year.dispose();
    super.dispose();
  }

  void save() {
    final n = name.text.trim();
    if (n.isEmpty) {
      setState(() => error = 'Naam likhna zaroori hai');
      return;
    }
    final q = int.tryParse(qty.text.trim()) ?? 0;
    final y = int.tryParse(year.text.trim());
    if ((y == null) != (month == null)) {
      setState(() => error = 'Expiry ke liye month aur year dono bharein, ya dono khali chhorein');
      return;
    }
    final it = widget.item;
    if (it == null) {
      store.addItem(StockItem(
        id: newId(),
        name: n,
        section: section,
        qty: q < 0 ? 0 : q,
        unit: unit.text.trim(),
        expMonth: month,
        expYear: y,
      ));
    } else {
      it.name = n;
      it.section = section;
      it.qty = q < 0 ? 0 : q;
      it.unit = unit.text.trim();
      it.expMonth = month;
      it.expYear = y;
      store.save();
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(editing ? 'Edit item' : 'New item',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: section,
              decoration: const InputDecoration(labelText: 'Section', border: OutlineInputBorder()),
              items: [
                for (final s in store.sections) DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => setState(() => section = v ?? section),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: unit,
                    decoration: const InputDecoration(labelText: 'Unit (pcs, kg, strip)', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    value: month,
                    decoration: const InputDecoration(labelText: 'Expiry month', border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('No expiry')),
                      for (var m = 1; m <= 12; m++) DropdownMenuItem<int?>(value: m, child: Text('$m')),
                    ],
                    onChanged: (v) => setState(() => month = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: year,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Expiry year', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kGreen, minimumSize: const Size.fromHeight(48)),
              onPressed: save,
              child: const Text('Save'),
            ),
            if (editing) ...[
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () {
                  store.removeItem(widget.item!.id);
                  Navigator.pop(context);
                },
                child: const Text('Delete item'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------- Reports ----------

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  String money(double v) => 'Rs ${v.round()}';

  Future<void> addExpenseDialog(BuildContext context) async {
    String category = expenseCategories.first;
    final amount = TextEditingController();
    final note = TextEditingController();
    String? err;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in expenseCategories) DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setD(() => category = v ?? category),
                ),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (PKR)'),
                ),
                TextField(
                  controller: note,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                if (err != null) Text(err!, style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final a = double.tryParse(amount.text.trim());
                if (a == null || a <= 0) {
                  setD(() => err = 'Sahi amount likhein');
                  return;
                }
                store.addExpense(Expense(
                  id: newId(),
                  category: category,
                  amount: a,
                  date: DateTime.now(),
                  note: note.text.trim(),
                ));
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    note.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = store.expenses;
    final total = all.fold<double>(0, (s, e) => s + e.amount);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Reports', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kGreenDark,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
        onPressed: () => addExpenseDialog(context),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF36AB6C), kGreenDark]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total expenses', style: TextStyle(color: Colors.white70)),
                Text(money(total),
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final c in expenseCategories)
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c, style: const TextStyle(color: Colors.black54)),
                          Text(
                            money(all.where((e) => e.category == c).fold<double>(0, (s, e) => s + e.amount)),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('History', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 8),
          if (all.isEmpty)
            const Text('Abhi koi kharcha record nahi hua.'),
          for (final e in all)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${e.category} • ${money(e.amount)}'),
                subtitle: Text(
                    '${e.date.day}/${e.date.month}/${e.date.year}${e.note.isEmpty ? '' : ' • ${e.note}'}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => store.removeExpense(e.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Settings ----------

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> addSectionDialog(BuildContext context) async {
    final c = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add section'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              store.addSection(c.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    c.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Sections', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 8),
          for (final s in store.sections)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.category_outlined, color: kGreen),
                title: Text(s),
                trailing: IconButton(
                  tooltip: 'Delete section',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    final ok = store.removeSection(s);
                    if (!ok) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Section tab hi delete hoga jab usme koi item na ho aur ye aakhri section na ho.'),
                      ));
                    }
                  },
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => addSectionDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Add new section'),
          ),
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Aap ka sara data is phone par save hota hai. Internet ki zaroorat nahi.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
