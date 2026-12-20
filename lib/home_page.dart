import 'package:flutter/material.dart';

import 'inventory_page.dart';
import 'tasks_page.dart';
import 'models.dart';
import 'sheets.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  final ValueChanged<int> onTab;
  final VoidCallback onAi;
  const HomePage({super.key, required this.onTab, required this.onAi});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openInventory({String? section, String filter = 'all'}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => InventoryScreen(section: section, filter: filter),
    ));
  }

  Future<void> _addSection() async {
    final name = await promptText(context, title: 'Add new section', hint: 'e.g. Toiletries');
    if (name == null) return;
    if (!store.addSection(name) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ye section pehle se hai ya naam khali hai.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Live(builder: (ctx) {
      final now = DateTime.now();
      final items = store.items;
      final attention = items.where((e) {
        final s = statusOf(e, now);
        return s == StockStatus.low || s == StockStatus.out;
      }).length;
      final expiring = items.where((e) {
        final s = statusOf(e, now);
        return s == StockStatus.expiring || s == StockStatus.expired;
      }).length;
      final q = query.trim().toLowerCase();

      return Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              _HomeHeader(
                onBell: () => _openInventory(filter: 'low'),
                onAvatar: () => widget.onTab(3),
                onAi: widget.onAi,
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: -26,
                child: SearchBox(
                  controller: _search,
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
          Expanded(
            child: q.isNotEmpty
                ? _results(ctx, items.where((e) => e.name.toLowerCase().contains(q) || e.section.toLowerCase().contains(q)).toList())
                : _dashboard(ctx, items, attention, expiring),
          ),
        ],
      );
    });
  }

  Widget _results(BuildContext ctx, List<StockItem> results) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${results.length} result${results.length == 1 ? '' : 's'}',
            style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: results.isEmpty
                ? const EmptyNote(text: 'Koi item nahi mila. "Add item" se naya item add karein.')
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: results.length,
                    itemBuilder: (_, i) => ItemTile(
                      item: results[i],
                      onTap: () => showItemSheet(ctx, item: results[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// The whole dashboard fits on one screen. Only the recent list scrolls.
  Widget _dashboard(BuildContext ctx, List<StockItem> items, int attention, int expiring) {
    final recent = items.reversed.take(30).toList();
    final sections = store.sections;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 74,
            child: Row(
              children: [
                Expanded(
                  child: _StatCard(
                    value: '${items.length}',
                    label: 'Total items',
                    icon: Icons.inventory_2_rounded,
                    color: kPrimary,
                    bg: const Color(0xFFE9F8EF),
                    onTap: () => _openInventory(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    value: '$attention',
                    label: 'Low stock',
                    icon: Icons.warning_amber_rounded,
                    color: const Color(0xFFD93A2F),
                    bg: const Color(0xFFFDECEA),
                    onTap: () => _openInventory(filter: 'low'),
                  ),
                ),
              ],
            ),
          ),
          SectionTitle(
            title: 'Sections',
            actionText: 'Manage',
            onAction: () => widget.onTab(3),
          ),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: sections.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                if (i == sections.length) return _AddSectionTile(onTap: _addSection);
                final s = sections[i];
                return _SectionTile(
                  name: s,
                  count: items.where((e) => e.section == s).length,
                  onTap: () => _openInventory(section: s),
                  onDelete: () {
                    if (!store.removeSection(s) && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Section tabhi delete hoga jab usme koi item na ho.'),
                      ));
                    }
                  },
                );
              },
            ),
          ),
          const SectionTitle(title: 'Quick actions'),
          SizedBox(
            height: 76,
            child: Row(
              children: [
                Expanded(
                  child: _QuickTile(
                    label: 'Add item',
                    icon: Icons.add_circle_rounded,
                    color: kPrimary,
                    bg: const Color(0xFFBDEBD0),
                    onTap: () => showItemSheet(ctx),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickTile(
                    label: 'Low stock',
                    icon: Icons.warning_amber_rounded,
                    color: const Color(0xFFD98A0D),
                    bg: const Color(0xFFFBDDB0),
                    badge: attention,
                    onTap: () => _openInventory(filter: 'low'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickTile(
                    label: 'Expiring',
                    icon: Icons.event_rounded,
                    color: const Color(0xFF7C4DD6),
                    bg: const Color(0xFFF0E9FC),
                    badge: expiring,
                    onTap: () => _openInventory(filter: 'expiring'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickTile(
                    label: 'Kaam',
                    icon: Icons.checklist_rounded,
                    color: const Color(0xFF2378D8),
                    bg: const Color(0xFFE6F0FD),
                    badge: store.tasks.where((t) => !t.done).length,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const TasksScreen(showBack: true),
                    )),
                  ),
                ),
              ],
            ),
          ),
          SectionTitle(
            title: 'Recent items',
            actionText: 'View all',
            onAction: () => widget.onTab(1),
          ),
          Expanded(
            child: recent.isEmpty
                ? const Padding(
                    // Keeps the text clear of the floating Add item button.
                    padding: EdgeInsets.only(bottom: 80),
                    child: EmptyNote(text: 'Abhi koi item nahi. "Add item" se shuru karein.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: recent.length,
                    itemBuilder: (_, i) => ItemTile(
                      item: recent[i],
                      onTap: () => showItemSheet(ctx, item: recent[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final VoidCallback onBell;
  final VoidCallback onAvatar;
  final VoidCallback onAi;
  const _HomeHeader({required this.onBell, required this.onAvatar, required this.onAi});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, top + 12, 10, 52),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF36AB6C), kPrimaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stock Manager',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                Text('Manage • Track • Care',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ask AI',
            onPressed: onAi,
            icon: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 25),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: onBell,
                icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 26),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: kPrimary, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: onAvatar,
            child: const CircleAvatar(
              radius: 19,
              backgroundColor: Colors.white,
              child: Text('H',
                  style: TextStyle(color: kPrimaryDark, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: kMuted)),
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

class _SectionTile extends StatelessWidget {
  final String name;
  final int count;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const _SectionTile({
    required this.name,
    required this.count,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final style = sectionStyle(name);
    return SizedBox(
      width: 118,
      child: Material(
        color: style.bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: Icon(style.icon, color: style.accent, size: 18),
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      icon: const Icon(Icons.more_vert_rounded, color: kMuted),
                      onSelected: (_) => onDelete(),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'delete', child: Text('Delete section')),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kInk)),
                      Text('$count items', style: const TextStyle(fontSize: 12, color: kMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddSectionTile extends StatelessWidget {
  final VoidCallback onTap;
  const _AddSectionTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedBorder(kPrimary),
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: kPrimary, size: 26),
                SizedBox(height: 2),
                Text(
                  'Add New Section',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  final Color color;
  const _DashedBorder(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder old) => old.color != color;
}

class _QuickTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final int badge;
  final VoidCallback onTap;
  const _QuickTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
    this.badge = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 24),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: kInk),
                  ),
                ],
              ),
            ),
            if (badge > 0)
              Positioned(
                top: 5,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    '$badge',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
