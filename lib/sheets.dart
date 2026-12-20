import 'package:flutter/material.dart';

import 'assistant_core.dart';
import 'cloud_ai.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'voice.dart';
import 'widgets.dart';

// ---------- Item form ----------

Future<void> showItemSheet(BuildContext context, {StockItem? item, String? defaultSection}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => ItemForm(item: item, defaultSection: defaultSection),
  );
}

class ItemForm extends StatefulWidget {
  final StockItem? item;
  final String? defaultSection;
  const ItemForm({super.key, this.item, this.defaultSection});

  @override
  State<ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<ItemForm> {
  late final TextEditingController _name;
  late final TextEditingController _qty;
  late final TextEditingController _unit;
  late final TextEditingController _year;
  late String _section;
  int? _month;
  String? _error;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _name = TextEditingController(text: it?.name ?? '');
    _qty = TextEditingController(text: (it?.qty ?? 1).toString());
    _unit = TextEditingController(text: it?.unitLabel ?? 'pcs');
    _year = TextEditingController(text: it?.expYear?.toString() ?? '');
    _month = it?.expMonth;
    final fallback = store.sections.isEmpty ? 'Groceries' : store.sections.first;
    final wanted = it?.section ?? widget.defaultSection ?? fallback;
    _section = store.sections.contains(wanted) ? wanted : fallback;
  }

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _unit.dispose();
    _year.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Naam likhna zaroori hai.');
      return;
    }
    final qty = int.tryParse(_qty.text.trim()) ?? 0;
    final year = int.tryParse(_year.text.trim());
    if ((year == null) != (_month == null)) {
      setState(() => _error = 'Expiry ke liye month aur year dono likhein, ya dono khali chhorein.');
      return;
    }
    final safeQty = qty < 0 ? 0 : qty;
    final unit = _unit.text.trim().isEmpty ? 'pcs' : _unit.text.trim();
    final it = widget.item;
    if (it == null) {
      store.addItem(StockItem(
        id: newId(),
        name: name,
        section: _section,
        qty: safeQty,
        unit: unit,
        expMonth: _month,
        expYear: year,
      ));
    } else {
      it.name = name;
      it.section = _section;
      it.qty = safeQty;
      it.unit = unit;
      it.expMonth = _month;
      it.expYear = year;
      store.save();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              editing ? 'Edit item' : 'New item',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kInk),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _section,
              decoration: const InputDecoration(labelText: 'Section'),
              items: [
                for (final s in store.sections) DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: (v) => setState(() => _section = v ?? _section),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _unit,
                    decoration: const InputDecoration(labelText: 'Unit (pcs, kg, strip)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    value: _month,
                    decoration: const InputDecoration(labelText: 'Expiry month'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('No expiry')),
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem<int?>(value: m, child: Text(m.toString().padLeft(2, '0'))),
                    ],
                    onChanged: (v) => setState(() => _month = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _year,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Expiry year'),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kPrimary,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: _save,
              child: const Text('Save'),
            ),
            if (editing) ...[
              const SizedBox(height: 6),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () {
                  store.removeItem(widget.item!.id);
                  Navigator.of(context).pop();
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

// ---------- Expense form ----------

Future<void> showExpenseSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: kBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => const _ExpenseForm(),
  );
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm();

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  String _category = expenseCategories.first;
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final a = double.tryParse(_amount.text.trim());
    if (a == null || a <= 0) {
      setState(() => _error = 'Sahi amount likhein.');
      return;
    }
    store.addExpense(Expense(
      id: newId(),
      category: _category,
      amount: a,
      date: DateTime.now(),
      note: _note.text.trim(),
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('New expense',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in expenseCategories) DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (PKR)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kPrimary,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: _save,
              child: const Text('Save expense'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Simple text prompt ----------

Future<String?> promptText(BuildContext context, {required String title, String hint = ''}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kPrimary),
          onPressed: () => Navigator.of(ctx).pop(c.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

// ---------- Ask AI (offline assistant) ----------

Future<void> showAssistant(BuildContext context) {
  return showModalBottomSheet<void>(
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
  const _Msg({required this.text, required this.fromUser, this.items = const []});
}

class AssistantSheet extends StatefulWidget {
  const AssistantSheet({super.key});

  @override
  State<AssistantSheet> createState() => _AssistantSheetState();
}

class _AssistantSheetState extends State<AssistantSheet> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [
    const _Msg(
      text: 'Assalam-o-Alaikum! Main aap ka stock assistant hun. Kuch bhi poochhein, ya mic dabakar bolein.',
      fromUser: false,
    ),
  ];

  static const _suggestions = ['Kam stock', 'Expiry', 'Kitne items', 'Kharcha', 'Help'];

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? override]) async {
    final text = (override ?? _c.text).trim();
    if (text.isEmpty) return;
    final res = handleCommand(
      text,
      items: store.items,
      sections: store.sections,
      expenses: store.expenses,
    );
    _c.clear();

    // Stock changes always go through the offline rules: they are exact and safe.
    if (res.action != null) {
      store.applyAction(res.action!);
      _addPair(text, res.text, res.items);
      return;
    }

    // Anything else is a conversation: ask Gemini, fall back to the offline reply.
    setState(() => _msgs.add(_Msg(text: text, fromUser: true)));
    _scrollDown();
    final ai = await askGemini(
      text,
      items: store.items,
      sections: store.sections,
      expenses: store.expenses,
    );
    if (!mounted) return;
    setState(() {
      _msgs.add(ai != null
          ? _Msg(text: ai, fromUser: false)
          : _Msg(text: res.text, fromUser: false, items: res.items));
    });
    _scrollDown();
  }

  void _addPair(String userText, String reply, List<StockItem> items) {
    setState(() {
      _msgs.add(_Msg(text: userText, fromUser: true));
      _msgs.add(_Msg(text: reply, fromUser: false, items: items));
    });
    _scrollDown();
  }

  void _scrollDown() {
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
    final height = MediaQuery.of(context).size.height * 0.82;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 4),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle),
                    child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text('Ask AI',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: kPrimary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('Offline',
                        style: TextStyle(color: kPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                itemCount: _msgs.length,
                itemBuilder: (_, i) => _Bubble(msg: _msgs[i]),
              ),
            ),
            if (_msgs.length == 1)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final s in _suggestions)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(s),
                          onPressed: () => _send(s == 'Help' ? 'help' : s),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                children: [
                  MicButton(
                    size: 44,
                    onText: (t, fin) {
                      _c.text = t;
                      _c.selection = TextSelection.collapsed(offset: t.length);
                      if (fin) _send(t);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _c,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Jaise: Atta kahan hai?'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: kPrimary),
                    onPressed: () => _send(),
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
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? kPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg.text, style: TextStyle(color: mine ? Colors.white : kInk, height: 1.35)),
            for (final it in msg.items) ...[
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showItemSheet(context, item: it),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: kBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${it.name} • ${it.qty} ${it.unitLabel}',
                          style: const TextStyle(color: kInk, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
