import 'data.dart';

/// Offline assistant. It works 100% on the phone with rules, no internet.
/// It understands English and Roman Urdu commands, and works with typed or spoken text.

class AssistantReply {
  final String text;
  final List<StockItem> items;
  const AssistantReply(this.text, [this.items = const []]);
}

String norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9؀-ۿ]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

int levenshtein(String a, String b) {
  final m = a.length;
  final n = b.length;
  var prev = List<int>.generate(n + 1, (j) => j);
  for (var i = 1; i <= m; i++) {
    final cur = List<int>.filled(n + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= n; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var best = cur[j - 1] + 1;
      if (prev[j] + 1 < best) best = prev[j] + 1;
      if (prev[j - 1] + cost < best) best = prev[j - 1] + cost;
      cur[j] = best;
    }
    prev = cur;
  }
  return prev[n];
}

/// True if the word appears in the item name, allowing small spelling mistakes.
bool wordMatches(String itemName, String word) {
  if (word.length < 2) return false;
  if (itemName.contains(word)) return true;
  final tol = word.length <= 4 ? 1 : 2;
  return itemName.split(' ').any((t) => t.length >= 2 && levenshtein(t, word) <= tol);
}

bool matchAll(String itemName, String query) {
  final n = norm(itemName);
  return norm(query).split(' ').where((w) => w.isNotEmpty).every((w) => wordMatches(n, w));
}

const _fillers = {
  'mera', 'meri', 'mere', 'ka', 'ki', 'ke', 'ko', 'hai', 'hain', 'kahan', 'kahaan', 'kaha',
  'dhoondo', 'dhundo', 'dhoondho', 'search', 'find', 'show', 'dikhao', 'batao', 'mein', 'me',
  'add', 'karo', 'kar', 'do', 'dalo', 'daal', 'lao', 'le', 'lo', 'kharid', 'kharida', 'buy',
  'naya', 'new', 'use', 'istemal', 'kiya', 'nikal', 'minus', 'khatam', 'hua', 'the', 'is', 'of',
  'stock', 'quantity', 'qty', 'item', 'items', 'please', 'plz',
};

const _addWords = ['add', 'dalo', 'daal', 'lao', 'le lo', 'kharid', 'buy', 'naya', 'new'];
const _useWords = ['use', 'istemal', 'nikal', 'minus', 'khatam kar', 'used'];
const _medicineWords = ['panadol', 'tablet', 'syrup', 'dawa', 'dawai', 'capsule', 'strip', 'brufen', 'injection', 'drops', 'medicine'];

String _titleCase(String s) => s
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1))
    .join(' ');

String _guessSection(String name) {
  final isMed = _medicineWords.any(name.contains);
  if (isMed) {
    for (final s in store.sections) {
      final l = s.toLowerCase();
      if (l.contains('med') || l.contains('dawa')) return s;
    }
  }
  return store.sections.first;
}

const _help = 'Main ye kar sakta hun:\n'
    '• "Atta kahan hai" – item dhoondhna\n'
    '• "Atta 2 add karo" – stock barhana (naya item bhi ban jayega)\n'
    '• "Atta 1 use kiya" – stock kam karna\n'
    '• "Kam stock" – kam wale items\n'
    '• "Expiry" – expiry wale items\n'
    '• "Kitne items" – total\n'
    '• "Kharcha" – expenses ka hisaab';

AssistantReply handleCommand(String input) {
  final raw = input.trim();
  if (raw.isEmpty) return const AssistantReply('Kuch likhein ya mic dabakar bolein.');

  final t = norm(raw);
  final words = t.split(' ').where((w) => w.isNotEmpty).toList();
  final numText = RegExp(r'\d+').firstMatch(t)?.group(0);
  final number = numText == null ? null : int.tryParse(numText);

  bool has(List<String> keys) => keys.any((k) => t.contains(k));

  if (has(['help', 'madad', 'kya kar', 'commands'])) return const AssistantReply(_help);

  if (has(['total', 'kitne', 'kul', 'how many', 'count'])) {
    final out = store.items.where((e) => e.isOut).length;
    return AssistantReply('Aap ke paas kul ${store.items.length} items hain. $out khatam hain.');
  }

  if (has(['low', 'kam stock', 'kam hai', 'kam hain', 'khatam hone'])) {
    final l = store.items.where((e) => e.isLow || e.isOut).toList();
    return AssistantReply(
      l.isEmpty ? 'Sab stock theek hai, koi item kam nahi.' : '${l.length} items kam hain:',
      l,
    );
  }

  if (has(['expir', 'expire', 'date khatam'])) {
    final l = store.items.where((e) => e.isExpiringSoon || e.isExpired).toList();
    return AssistantReply(
      l.isEmpty ? 'Koi item expiry ke qareeb nahi hai.' : '${l.length} items expiry par hain ya qareeb hain:',
      l,
    );
  }

  if (has(['kharch', 'expense', 'spent', 'paise'])) {
    final total = store.expenses.fold<double>(0, (s, e) => s + e.amount);
    final parts = [
      for (final c in expenseCategories)
        '$c: Rs ${store.expenses.where((e) => e.category == c).fold<double>(0, (s, e) => s + e.amount).round()}',
    ];
    return AssistantReply('Total kharcha: Rs ${total.round()}\n${parts.join('\n')}');
  }

  final isAdd = _addWords.any(t.contains);
  final isUse = _useWords.any(t.contains);
  final name = words.where((w) => !_fillers.contains(w) && int.tryParse(w) == null).join(' ');

  if (isAdd || isUse) {
    if (name.isEmpty) {
      return AssistantReply('Kis cheez ka bataein? Jaise "Atta 2 add karo".');
    }
    final qty = number ?? 1;
    final hits = store.items.where((e) => matchAll(e.name, name)).toList();

    if (isUse) {
      if (hits.isEmpty) return AssistantReply('"$name" stock mein nahi mila.');
      final it = hits.first;
      store.changeQty(it, -qty);
      return AssistantReply('${it.name} mein se $qty kam ho gaye. Ab ${it.qty} ${it.unit} bache hain.', [it]);
    }

    if (hits.isNotEmpty) {
      final it = hits.first;
      store.changeQty(it, qty);
      return AssistantReply('${it.name} mein $qty add ho gaye. Ab total ${it.qty} ${it.unit} hain.', [it]);
    }

    final it = StockItem(
      id: newId(),
      name: _titleCase(name),
      section: _guessSection(name),
      qty: qty,
      unit: 'pcs',
    );
    store.addItem(it);
    return AssistantReply('${it.name} ($qty) "${it.section}" mein add ho gaya.', [it]);
  }

  if (name.isEmpty) return const AssistantReply(_help);

  final found = store.items.where((e) => matchAll(e.name, name)).toList();
  if (found.isEmpty) {
    return AssistantReply(
      '"$name" stock mein nahi mila. Add karna ho to likhein: "$name 2 add karo".',
    );
  }
  if (found.length == 1) {
    final f = found.first;
    return AssistantReply('${f.name}: ${f.qty} ${f.unit}, section ${f.section}.', found);
  }
  return AssistantReply('${found.length} items mile:', found);
}
