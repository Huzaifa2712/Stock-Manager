// Offline assistant logic. Pure Dart (no Flutter), so it is covered by unit tests in test/.
// It understands English and Roman Urdu, tolerates spelling mistakes, and never
// creates an item unless the user clearly asked to add one.

import 'models.dart';

sealed class AssistantAction {
  const AssistantAction();
}

/// Add a brand new item to the store.
class AddItemAction extends AssistantAction {
  final StockItem item;
  const AddItemAction(this.item);
}

/// Change the quantity of an existing item by [delta] (negative to reduce).
class ChangeQtyAction extends AssistantAction {
  final StockItem item;
  final int delta;
  const ChangeQtyAction(this.item, this.delta);
}

class AssistantResult {
  final String text;
  final List<StockItem> items;
  final AssistantAction? action;
  const AssistantResult(this.text, {this.items = const [], this.action});
}

// Common spelling variants, mapped to one name so "aata" and "atta" match.
const _canon = <String, String>{
  'aata': 'atta',
  'ata': 'atta',
  'aate': 'atta',
  'chini': 'cheeni',
  'cheni': 'cheeni',
  'chinni': 'cheeni',
  'chaval': 'chawal',
  'chawl': 'chawal',
  'dudh': 'doodh',
  'andey': 'anday',
  'andy': 'anday',
  'anda': 'anday',
  'ande': 'anday',
  'dawai': 'dawa',
};

const _greetings = {
  'salam', 'salaam', 'assalam', 'assalamualaikum', 'walaikum', 'aoa', 'hi', 'hello', 'hey',
  'kaise', 'kaisi', 'ho', 'theek', 'thik', 'ji',
};
const _thanks = {'shukriya', 'shukria', 'thanks', 'thank', 'meharbani'};
const _helpWords = {'help', 'madad', 'commands', 'guide'};
const _youWords = {'tum', 'aap', 'ap', 'tumhe', 'tumhara'};
const _abilityWords = {'kar', 'sakte', 'sakti', 'sakta', 'kya', 'kia', 'kr', 'skkte', 'skte'};

const _addWords = {
  'add', 'dalo', 'daal', 'lao', 'kharid', 'khareed', 'kharido', 'buy', 'naya', 'new', 'aaya',
  'aya', 'laya', 'shamil',
};
const _addPhrases = [
  'le lo', 'le lena', 'lena hai', 'dal do', 'daal do', 'add karo', 'add kar', 'add kro',
  'khareed lo', 'kharid lo',
];
// These only mean "add" when a number is also given, e.g. "atta 2 kro".
const _addVerbs = {'kro', 'karo', 'kr'};

const _useWords = {'use', 'istemal', 'nikal', 'nikalo', 'minus', 'used'};
const _usePhrases = [
  'use kiya', 'use kar', 'istemal kiya', 'kam kar', 'kam karo', 'kam kro', 'kha liya',
  'le liya', 'nikal diya', 'laga diya', 'kharch kar',
];

const _expiryWords = {'expiry', 'expire', 'expired', 'expiring', 'exp'};
const _expenseWords = {'kharcha', 'kharch', 'kharche', 'expense', 'expenses', 'spent', 'paise'};
const _totalWords = {'total', 'kul', 'count', 'items', 'item'};
const _questionWords = {
  'kitna', 'kitni', 'kitne', 'kahan', 'kaha', 'kahaan', 'kab', 'kyun', 'kaisa', 'hai', 'he',
  'h', 'hain', 'bacha', 'baki', 'bachi', 'bache', 'remaining', 'stock', 'check', 'batao',
  'bata', 'dikhao', 'show', 'find', 'search', 'dhoondo', 'dhundo', 'dhoondho',
};
const _fillers = {
  'mera', 'meri', 'mere', 'ka', 'ki', 'ke', 'ko', 'k', 'mein', 'me', 'main', 'mai', 'ye',
  'yeh', 'wo', 'woh', 'is', 'us', 'aur', 'and', 'or', 'the', 'a', 'an', 'of', 'my', 'are',
  'please', 'plz', 'pls', 'lo', 'le', 'liya', 'lia', 'gaya', 'gayi', 'gaye', 'hua', 'hui',
  'hona', 'do', 'dalo', 'karna', 'bhi', 'thoda', 'thodi', 'quantity', 'qty', 'cheez',
  'kiya', 'kiye', 'kiyi', 'diya', 'diye', 'laga', 'lagaya',
};

const _medWords = {
  'panadol', 'tablet', 'tablets', 'syrup', 'dawa', 'capsule', 'strip', 'brufen', 'injection',
  'drops', 'medicine',
};
const _groceryWords = {
  'atta', 'cheeni', 'chawal', 'doodh', 'tel', 'dal', 'namak', 'chai', 'biscuit', 'anday',
  'ghee', 'masala', 'mirch', 'sabun',
};

// Every word that is a command or question, not part of an item name.
final Set<String> _stop = {
  ..._greetings,
  ..._thanks,
  ..._helpWords,
  ..._youWords,
  ..._abilityWords,
  ..._addWords,
  ..._addVerbs,
  ..._useWords,
  ..._expiryWords,
  ..._expenseWords,
  ..._totalWords,
  ..._questionWords,
  ..._fillers,
  'khatam',
  'kam',
  'low',
  // Command verb forms users type after an item name.
  'krdo', 'kardo', 'karde', 'kardein', 'krdein', 'krna', 'karna', 'kro', 'karo',
  'dedo', 'dein', 'karein', 'krein', 'kardiye', 'krdiye', 'dijiye',
};

const helpText = 'Main ye kaam kar sakta hun:\n'
    '• "Atta kahan hai" ya "Aata kitna hai": stock dekhna\n'
    '• "Atta 2 add karo": stock barhana, naya item bhi ban jata hai\n'
    '• "Atta 1 use kiya": stock kam karna\n'
    '• "Cheeni khatam": stock 0 karna\n'
    '• "Kam stock": kam wale items\n'
    '• "Expiry": expire hone wale items\n'
    '• "Kitne items": total\n'
    '• "Kharcha": kharche ka hisaab';

/// Converts text to lowercase, removes punctuation and maps spelling variants.
String normalize(String input) {
  final cleaned = input
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]+'), ' ')
      .trim();
  if (cleaned.isEmpty) return '';
  return cleaned.split(RegExp(r'\s+')).map((w) => _canon[w] ?? w).join(' ');
}

List<String> _tokens(String text) => text.split(' ').where((w) => w.isNotEmpty).toList();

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

/// Does [word] match one of the words in an item name, allowing small typos?
bool wordMatches(String word, List<String> nameTokens) {
  if (word.length <= 3) return nameTokens.contains(word);
  final tol = word.length == 4 ? 1 : 2;
  for (final t in nameTokens) {
    if (t == word) return true;
    if (t.startsWith(word)) return true;
    if ((t.length - word.length).abs() <= tol && levenshtein(t, word) <= tol) return true;
  }
  return false;
}

/// Items whose name matches every search term. Exact name matches come first.
List<StockItem> findItems(String normText, List<StockItem> items) {
  final terms = _tokens(normText)
      .where((w) => !_stop.contains(w) && int.tryParse(w) == null)
      .toList();
  if (terms.isEmpty) return const [];
  final exact = terms.join(' ');
  final scored = <(StockItem, int)>[];
  for (final it in items) {
    final name = normalize(it.name);
    final nameTokens = _tokens(name);
    if (nameTokens.isEmpty) continue;
    if (!terms.every((w) => wordMatches(w, nameTokens))) continue;
    scored.add((it, name == exact ? 0 : nameTokens.length));
  }
  scored.sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final s in scored) s.$1];
}

int? _firstNumber(List<String> words) {
  for (final w in words) {
    final v = int.tryParse(w);
    if (v != null && v > 0 && v <= 9999) return v;
  }
  return null;
}

String _titleCase(List<String> words) => words
    .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
    .join(' ');

String _guessSection(List<String> words, List<String> sections) {
  String? find(bool Function(String lower) test) {
    for (final s in sections) {
      if (test(s.toLowerCase())) return s;
    }
    return null;
  }

  if (words.any(_medWords.contains)) {
    final s = find((l) => l.contains('med') || l.contains('dawa'));
    if (s != null) return s;
  }
  if (words.any(_groceryWords.contains)) {
    final s = find((l) => l.contains('groc') || l.contains('kiryana'));
    if (s != null) return s;
  }
  return sections.isEmpty ? 'Groceries' : sections.first;
}

String _stockLine(StockItem it, DateTime when) {
  final exp = it.expiryLabel.isEmpty ? '' : ' Expiry: ${it.expiryLabel}.';
  switch (statusOf(it, when)) {
    case StockStatus.out:
      return '${it.name}: khatam hai. Section: ${it.section}.$exp';
    case StockStatus.expired:
      return '${it.name}: ${it.qty} ${it.unitLabel} hain, lekin expire ho chuka hai.$exp';
    case StockStatus.low:
      return '${it.name}: sirf ${it.qty} ${it.unitLabel} bacha hai. Section: ${it.section}.$exp';
    case StockStatus.expiring:
      return '${it.name}: ${it.qty} ${it.unitLabel} hain. Expiry qareeb hai.$exp';
    case StockStatus.ok:
      return '${it.name}: ${it.qty} ${it.unitLabel} hain. Section: ${it.section}.$exp';
  }
}

double _categoryTotal(List<Expense> ex, String c) =>
    ex.where((e) => e.category == c).fold<double>(0, (s, e) => s + e.amount);

AssistantResult _expenseSummary(List<Expense> ex) {
  if (ex.isEmpty) {
    return const AssistantResult(
        'Abhi koi kharcha record nahi hua. Reports tab mein kharcha add kar sakte hain.');
  }
  final total = ex.fold<double>(0, (s, e) => s + e.amount);
  final lines = [for (final c in expenseCategories) '$c: Rs ${_categoryTotal(ex, c).round()}'];
  return AssistantResult('Kul kharcha: Rs ${total.round()}\n${lines.join('\n')}');
}

AssistantResult _expirySummary(List<StockItem> items, DateTime when) {
  final expired = items.where((e) => e.isExpiredAt(when)).toList();
  final soon = items.where((e) => e.isExpiringSoonAt(when)).toList();
  if (expired.isEmpty && soon.isEmpty) {
    return const AssistantResult('Koi item expire nahi ho raha. Sab theek hai.');
  }
  return AssistantResult(
    'Expire ho chuke: ${expired.length}. 60 din mein expire hone wale: ${soon.length}.',
    items: [...expired, ...soon].take(8).toList(),
  );
}

AssistantResult _lowSummary(List<StockItem> items, DateTime when) {
  final low = items.where((e) => statusOf(e, when) == StockStatus.low || e.isOut).toList();
  if (low.isEmpty) return const AssistantResult('Sab stock theek hai, koi item kam nahi.');
  return AssistantResult('Kam ya khatam items: ${low.length}.', items: low.take(8).toList());
}

AssistantResult _totalSummary(List<StockItem> items) {
  final out = items.where((e) => e.isOut).length;
  final low = items.where((e) => e.isLow).length;
  return AssistantResult('Kul items: ${items.length}. Khatam: $out. Kam: $low.');
}

/// Reads one user message and decides what to say and what to change.
AssistantResult handleCommand(
  String input, {
  required List<StockItem> items,
  required List<String> sections,
  required List<Expense> expenses,
  DateTime? now,
}) {
  final when = now ?? DateTime.now();
  final raw = input.trim();
  if (raw.isEmpty) return const AssistantResult('Kuch likhein ya mic dabakar bolein.');

  final t = normalize(raw);
  final words = _tokens(t);
  if (words.isEmpty) return const AssistantResult(helpText);

  final padded = ' $t ';
  bool has(String w) => words.contains(w);
  bool any(Set<String> s) => words.any(s.contains);
  bool phrase(List<String> ps) => ps.any((p) => padded.contains(' $p '));

  final number = _firstNumber(words);
  final n = number ?? 1;

  // Greetings and thanks.
  final onlySmallTalk = words.every(
      (w) => _greetings.contains(w) || _thanks.contains(w) || _fillers.contains(w));
  if (onlySmallTalk) {
    if (any(_thanks)) return const AssistantResult('Shukriya! Koi aur kaam ho to bataein.');
    if (any(_greetings)) {
      return const AssistantResult(
          'Walaikum Assalam! Main aap ka stock assistant hun. Kya dekhna ya badalna hai?');
    }
    return const AssistantResult(helpText);
  }

  // Questions about the assistant itself.
  if (any(_helpWords) || (any(_youWords) && any(_abilityWords))) {
    return const AssistantResult(helpText);
  }

  final matches = findItems(t, items);
  final wantsDone = has('khatam');
  final wantsUse = !wantsDone &&
      (phrase(_usePhrases) || any(_useWords) || (has('kam') && number != null));
  final wantsAdd = !wantsDone &&
      !wantsUse &&
      (phrase(_addPhrases) || any(_addWords) || (number != null && any(_addVerbs)));

  // The message is about an item that exists.
  if (matches.isNotEmpty) {
    if (matches.length > 1 && (wantsDone || wantsUse || wantsAdd)) {
      return AssistantResult(
        '${matches.length} items mile. Kis ke liye karna hai? Poora naam likhein.',
        items: matches.take(5).toList(),
      );
    }
    final it = matches.first;
    if (wantsDone) {
      if (it.qty <= 0) return AssistantResult('${it.name} pehle se khatam hai.', items: [it]);
      return AssistantResult(
        '${it.name} ka stock 0 kar diya.',
        items: [it],
        action: ChangeQtyAction(it, -it.qty),
      );
    }
    if (wantsUse) {
      final left = it.qty - n < 0 ? 0 : it.qty - n;
      return AssistantResult(
        '${it.name} mein se $n kam kar diye. Ab $left ${it.unitLabel} bache hain.',
        items: [it],
        action: ChangeQtyAction(it, -n),
      );
    }
    if (wantsAdd) {
      return AssistantResult(
        '${it.name} mein $n add kar diye. Ab total ${it.qty + n} ${it.unitLabel} hain.',
        items: [it],
        action: ChangeQtyAction(it, n),
      );
    }
    if (matches.length > 1) {
      return AssistantResult('${matches.length} items mile:', items: matches.take(5).toList());
    }
    return AssistantResult(_stockLine(it, when), items: [it]);
  }

  // General questions, no item named.
  if (any(_expenseWords)) return _expenseSummary(expenses);
  if (any(_expiryWords)) return _expirySummary(items, when);
  if (has('low') || (has('kam') && number == null && !wantsUse && !wantsAdd)) {
    return _lowSummary(items, when);
  }
  if (any(_totalWords) && !wantsAdd && !wantsUse) return _totalSummary(items);

  final nameWords = words.where((w) => !_stop.contains(w) && int.tryParse(w) == null).toList();
  if (nameWords.isEmpty) return const AssistantResult(helpText);

  // Long sentences are not item names. Ask the user to be shorter.
  if (nameWords.length > 4) {
    return const AssistantResult(
        'Ye request samajh nahi aayi. Chhota likhein, jaise "Atta 2 add karo" ya "Atta kahan hai". Madad ke liye "help" likhein.');
  }

  // Adding a new item. Only when the user clearly asked for it.
  if (wantsAdd) {
    final section = _guessSection(nameWords, sections);
    final name = _titleCase(nameWords);
    final item = StockItem(
      id: newId(),
      name: name,
      section: section,
      qty: n,
      unit: 'pcs',
    );
    return AssistantResult(
      '"$name" ($n) ko "$section" mein add kar diya.',
      items: [item],
      action: AddItemAction(item),
    );
  }

  final shown = _titleCase(nameWords);
  if (wantsUse || wantsDone) {
    return AssistantResult('"$shown" stock mein nahi mila. Pehle add karein, phir kam karein.');
  }
  final looksLikeQuestion = any(_questionWords) || raw.contains('?');
  if (looksLikeQuestion || nameWords.length <= 3) {
    return AssistantResult(
      '"$shown" stock mein nahi mila.\nAdd karne ke liye likhein: "${nameWords.join(' ')} 1 add karo".',
    );
  }
  return const AssistantResult('Ye request samajh nahi aayi. Madad ke liye "help" likhein.');
}
