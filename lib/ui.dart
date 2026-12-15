import 'package:flutter/material.dart';

import 'assistant.dart';
import 'data.dart';
import 'voice.dart';

/// Rebuilds whenever the store changes. Wrap every screen's content in this.
class Live extends StatelessWidget {
  final WidgetBuilder builder;
  const Live({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (ctx, _) => builder(ctx),
    );
  }
}

typedef SectionStyle = ({Color bg, Color accent, IconData icon});

SectionStyle sectionStyle(String name) {
  final n = name.toLowerCase();
  if (n.contains('groc') || n.contains('kiryana')) {
    return (bg: const Color(0xFFE3F6EA), accent: kGreen, icon: Icons.shopping_basket_rounded);
  }
  if (n.contains('med') || n.contains('dawa')) {
    return (bg: const Color(0xFFE4EFFD), accent: const Color(0xFF2378D8), icon: Icons.medication_rounded);
  }
  return (bg: const Color(0xFFF0EAFB), accent: const Color(0xFF7C4DD6), icon: Icons.category_rounded);
}

// ---------- Shared pieces ----------

class GreenHeader extends StatelessWidget {
  final VoidCallback onBell;
  final VoidCallback onAvatar;
  const GreenHeader({super.key, required this.onBell, required this.onAvatar});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 60),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF36AB6C), kGreenDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Stock Manager',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  Text('Manage • Track • Care', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            Stack(
              children: [
                IconButton(
                  onPressed: onBell,
                  icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 28),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: kGreen, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: onAvatar,
              child: const CircleAvatar(
                radius: 21,
                backgroundColor: Colors.white,
                child: Text('H',
                    style: TextStyle(color: kGreenDark, fontWeight: FontWeight.w800, fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchBox extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onVoice;
  const SearchBox({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onVoice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, 6))],
      ),
      padding: const EdgeInsets.only(left: 14, right: 6),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.black45),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: const InputDecoration(
                hintText: 'Search items or sections...',
                border: InputBorder.none,
              ),
            ),
          ),
          MicButton(
            onText: (t, fin) {
              controller.text = t;
              controller.selection = TextSelection.collapsed(offset: t.length);
              onChanged(t);
            },
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? actionText;
  final VoidCallback? onAction;
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
      child: Row(
        children: [
          Icon(icon, color: kGreen, size: 22),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const Spacer(),
          if (actionText != null)
            TextButton(
              onPressed: onAction,
              child: Text('$actionText ›',
                  style: const TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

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
    final style = sectionStyle(item.section);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: style.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(style.icon, color: style.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text('${item.section}${expiryText(item)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.black54, fontSize: 13)),
                      const SizedBox(height: 4),
                      StatusPill(item: item),
                    ],
                  ),
                ),
                QtyStepper(item: item),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  final StockItem item;
  const QtyStepper({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepBtn(icon: Icons.remove, onTap: () => store.changeQty(item, -1)),
          SizedBox(
            width: 28,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text(
                '${item.qty}',
                key: ValueKey(item.qty),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
          _StepBtn(icon: Icons.add, onTap: () => store.changeQty(item, 1)),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(color: Color(0xFFEEF4F1), shape: BoxShape.circle),
        child: Icon(icon, size: 18, color: kGreenDark),
      ),
    );
  }
}

Future<void> showItemSheet(BuildContext context, {StockItem? item, String? defaultSection}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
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
  final _search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void setQuery(String v) => setState(() => query = v);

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
    return Live(builder: (ctx) {
      final items = store.items;
      final low = items.where((e) => e.isLow || e.isOut).length;
      final expiring = items.where((e) => e.isExpiringSoon || e.isExpired).length;
      final q = query.trim().toLowerCase();
      final results = q.isEmpty
          ? <StockItem>[]
          : items
              .where((e) => e.name.toLowerCase().contains(q) || e.section.toLowerCase().contains(q))
              .toList();
      final recent = items.reversed.take(5).toList();

      return ListView(
        padding: const EdgeInsets.only(bottom: 150),
        children: [
          GreenHeader(
            onBell: () => openInventory(filter: 'low'),
            onAvatar: () => widget.onTab(3),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -26),
                  child: SearchBox(
                    controller: _search,
                    onChanged: setQuery,
                    onVoice: setQuery,
                  ),
                ),
                if (q.isNotEmpty) ...[
                  Text('Results (${results.length})',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (results.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text('Koi item nahi mila.'),
                    ),
                  for (final it in results)
                    ItemTile(item: it, onTap: () => showItemSheet(context, item: it)),
                  const SizedBox(height: 8),
                ],
                Transform.translate(
                  offset: const Offset(0, -10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          bg: const Color(0xFFE9F8EF),
                          label: 'Total Items',
                          value: '${items.length}',
                          icon: Icons.inventory_2_rounded,
                          iconColor: kGreen,
                          onTap: () => openInventory(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          bg: const Color(0xFFFDECEA),
                          label: 'Low Stock Items',
                          value: '$low',
                          icon: Icons.warning_rounded,
                          iconColor: Colors.red,
                          trailing: Icons.chevron_right_rounded,
                          onTap: () => openInventory(filter: 'low'),
                        ),
                      ),
                    ],
                  ),
                ),
                SectionHeader(
                  icon: Icons.grid_view_rounded,
                  title: 'Sections',
                  actionText: 'Manage',
                  onAction: () => widget.onTab(3),
                ),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.05,
                  children: [
                    for (final s in store.sections)
                      _SectionCard(
                        name: s,
                        count: items.where((e) => e.section == s).length,
                        onTap: () => openInventory(section: s),
                        onDelete: () {
                          if (!store.removeSection(s)) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text('Section tab delete hoga jab usme koi item na ho.'),
                            ));
                          }
                        },
                      ),
                    _AddSectionCard(onTap: addSectionDialog),
                  ],
                ),
                SectionHeader(
                  icon: Icons.bolt_rounded,
                  title: 'Quick Actions',
                  actionText: 'See All',
                  onAction: () => widget.onTab(2),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _QuickTile(
                        label: 'Add Item',
                        icon: Icons.add_circle_rounded,
                        color: kGreen,
                        bg: const Color(0xFFE3F6EA),
                        onTap: () => showItemSheet(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickTile(
                        label: 'Low Stock',
                        icon: Icons.warning_amber_rounded,
                        color: Colors.orange,
                        bg: const Color(0xFFFDF0E3),
                        badge: low,
                        onTap: () => openInventory(filter: 'low'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickTile(
                        label: 'Expiry Soon',
                        icon: Icons.event_rounded,
                        color: Colors.purple,
                        bg: const Color(0xFFF0E9FC),
                        badge: expiring,
                        onTap: () => openInventory(filter: 'expiring'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickTile(
                        label: 'Reports',
                        icon: Icons.bar_chart_rounded,
                        color: Colors.blue,
                        bg: const Color(0xFFE6F0FD),
                        onTap: () => widget.onTab(2),
                      ),
                    ),
                  ],
                ),
                SectionHeader(
                  icon: Icons.schedule_rounded,
                  title: 'Recent Items',
                  actionText: 'View All',
                  onAction: () => widget.onTab(1),
                ),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Abhi koi item nahi. Neeche "Add Item" ya "Ask AI" se add karein.'),
                  ),
                for (final it in recent)
                  ItemTile(item: it, onTap: () => showItemSheet(context, item: it)),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final Color bg;
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final IconData? trailing;
  final VoidCallback onTap;
  const _StatCard({
    required this.bg,
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.black54, fontSize: 13)),
                  ],
                ),
              ),
              if (trailing != null) Icon(trailing, color: Colors.black38),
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
  final VoidCallback onDelete;
  const _SectionCard({
    required this.name,
    required this.count,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final style = sectionStyle(name);
    return Material(
      color: style.bg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Icon(style.icon, color: style.accent, size: 28),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (_) => onDelete(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'delete', child: Text('Delete section')),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              Text('$count items', style: const TextStyle(color: Colors.black54)),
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
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedRRect(kGreen),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: kGreen, size: 34),
              SizedBox(height: 4),
              Text('Add New Section',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRRect extends CustomPainter {
  final Color color;
  _DashedRRect(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(22)));
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRect old) => old.color != color;
}

class _QuickTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final int? badge;
  final VoidCallback onTap;
  const _QuickTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: Colors.white,
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(height: 8),
                  Text(label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
                ],
              ),
            ),
            if (badge != null && badge! > 0)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
                  child: Text('$badge',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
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
  final _search = TextEditingController();
  String query = '';

  static const filters = {
    'all': 'All',
    'in': 'In stock',
    'low': 'Low',
    'out': 'Out',
    'expiring': 'Expiring',
  };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
    return Live(builder: (ctx) {
      final list = store.items.where(matches).toList();
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: Text(widget.section ?? 'Inventory',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Add item',
              icon: const Icon(Icons.add_circle, color: kGreen, size: 28),
              onPressed: () => showItemSheet(context, defaultSection: widget.section),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SearchBox(
                controller: _search,
                onChanged: (v) => setState(() => query = v),
                onVoice: (v) => setState(() => query = v),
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
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 150),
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
    });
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
    final safeQty = q < 0 ? 0 : q;
    if (it == null) {
      store.addItem(StockItem(
        id: newId(),
        name: n,
        section: section,
        qty: safeQty,
        unit: unit.text.trim(),
        expMonth: month,
        expYear: y,
      ));
    } else {
      it.name = n;
      it.section = section;
      it.qty = safeQty;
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
                    decoration: const InputDecoration(
                        labelText: 'Unit (pcs, kg, strip)', border: OutlineInputBorder()),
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
        builder: (ctx, setD) {
          return AlertDialog(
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
          );
        },
      ),
    );
    amount.dispose();
    note.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      final all = store.expenses;
      final total = all.fold<double>(0, (s, e) => s + e.amount);
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text('Reports', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Add expense',
              icon: const Icon(Icons.add_circle, color: kGreen, size: 28),
              onPressed: () => addExpenseDialog(context),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 150),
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
                            Text(c, style: const TextStyle(color: Colors.black54)),
                            Text(
                              money(all
                                  .where((e) => e.category == c)
                                  .fold<double>(0, (s, e) => s + e.amount)),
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
            if (all.isEmpty) const Text('Abhi koi kharcha record nahi hua.'),
            for (final e in all)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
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
    });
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
    return Live(builder: (ctx) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 150),
          children: [
            const Text('Sections', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 8),
            for (final s in store.sections)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: Icon(sectionStyle(s).icon, color: kGreen),
                  title: Text(s),
                  trailing: IconButton(
                    tooltip: 'Delete section',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      final ok = store.removeSection(s);
                      if (!ok) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Section tab delete hoga jab usme koi item na ho aur ye aakhri section na ho.'),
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: const Text(
                'Aap ka sara data is phone par save hota hai. Internet ki zaroorat nahi.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ---------- Floating nav and Ask AI ----------

class FloatingNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const FloatingNav({super.key, required this.index, required this.onChanged});

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.inventory_2_rounded, 'Inventory'),
    (Icons.bar_chart_rounded, 'Reports'),
    (Icons.settings_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => onChanged(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: index == i ? kGreen.withOpacity(0.12) : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        _items[i].$1,
                        color: index == i ? kGreen : Colors.black45,
                      ),
                    ),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: index == i ? FontWeight.w700 : FontWeight.w500,
                        color: index == i ? kGreen : Colors.black54,
                      ),
                      child: Text(_items[i].$2),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AskAiButton extends StatelessWidget {
  final VoidCallback onTap;
  const AskAiButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kGreen,
      elevation: 6,
      shadowColor: kGreen.withOpacity(0.5),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.smart_toy_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text('Ask AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Offline assistant sheet ----------

Future<void> showAssistant(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const AssistantSheet(),
  );
}

class _Msg {
  final String text;
  final bool fromUser;
  final List<StockItem> items;
  _Msg({required this.text, required this.fromUser, this.items = const []});
}

class AssistantSheet extends StatefulWidget {
  const AssistantSheet({super.key});

  @override
  State<AssistantSheet> createState() => _AssistantSheetState();
}

class _AssistantSheetState extends State<AssistantSheet> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> msgs = [
    _Msg(
      text: 'Assalam-o-Alaikum! Main offline assistant hun. Stock ke bare mein likhein ya mic dabakar bolein.',
      fromUser: false,
    ),
  ];

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void send([String? override]) {
    final text = (override ?? _c.text).trim();
    if (text.isEmpty) return;
    final reply = handleCommand(text);
    setState(() {
      msgs.add(_Msg(text: text, fromUser: true));
      msgs.add(_Msg(text: reply.text, fromUser: false, items: reply.items));
    });
    _c.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  const Icon(Icons.smart_toy_rounded, color: kGreen),
                  const SizedBox(width: 8),
                  const Text('Ask AI', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: kGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('Offline',
                        style: TextStyle(color: kGreenDark, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length,
                itemBuilder: (_, i) => _Bubble(msg: msgs[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  MicButton(
                    onText: (t, fin) {
                      _c.text = t;
                      _c.selection = TextSelection.collapsed(offset: t.length);
                      if (fin) send(t);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _c,
                      onSubmitted: (_) => send(),
                      decoration: InputDecoration(
                        hintText: 'Jaise: Atta kahan hai?',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: kGreen),
                    onPressed: () => send(),
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final mine = msg.fromUser;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 250),
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 8), child: child),
      ),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: mine ? kGreen : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(msg.text, style: TextStyle(color: mine ? Colors.white : Colors.black87)),
              for (final it in msg.items) ...[
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => showItemSheet(context, item: it),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F6F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${it.name} • ${it.qty} ${it.unit}',
                              style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600)),
                        ),
                        StatusPill(item: it),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Item form and dialogs are above. ----------
