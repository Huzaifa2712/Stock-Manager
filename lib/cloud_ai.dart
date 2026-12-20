import 'package:firebase_ai/firebase_ai.dart';

import 'models.dart';

/// Gemini through Firebase AI Logic. The API key stays on Firebase's side, not in the app.
/// Returns null when the AI cannot answer (no internet, not set up, or an error),
/// so the caller can fall back to the offline assistant.
Future<String?> askGemini(
  String question, {
  required List<StockItem> items,
  required List<String> sections,
  required List<Expense> expenses,
}) async {
  try {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash',
      systemInstruction: Content.system(_instructions),
    );
    final res = await model
        .generateContent([Content.text(_context(question, items, sections, expenses))])
        .timeout(const Duration(seconds: 25));
    final text = res.text?.trim();
    return (text == null || text.isEmpty) ? null : text;
  } catch (_) {
    return null;
  }
}

const _instructions = '''
Tum ek dost ki tarah reply karne wale assistant ho jo ghar ka stock sambhalne mein madad karta hai.
- Hamesha Roman Urdu mein jawab do (user Urdu/Hindi/English mix bolta hai, usi andaz mein jawab do).
- WhatsApp chat ki tarah chhota, dostana aur seedha jawab do. Zyada lamba mat likho.
- Sirf diye gaye stock data ke mutabiq jawab do. Jo data mein nahi, us ke baray mein andaza mat lagao.
- Agar user stock mein kuch add, use ya khatam karne ko kahe, to batao ke ye kaam app ke Add/Edit se ya "atta 2 add karo" likh kar hota hai.
- Medical ya qanooni salah na do.
''';

String _context(
  String question,
  List<StockItem> items,
  List<String> sections,
  List<Expense> expenses,
) {
  final b = StringBuffer();
  b.writeln('Sections: ${sections.join(', ')}');
  b.writeln('Stock items (${items.length}):');
  for (final it in items.take(300)) {
    final exp = it.expiryLabel.isEmpty ? '' : ', expiry ${it.expiryLabel}';
    b.writeln('- ${it.name}: ${it.qty} ${it.unitLabel} (${it.section}$exp)');
  }
  final total = expenses.fold<num>(0, (s, e) => s + e.amount);
  b.writeln('Kul kharcha: $total');
  b.writeln();
  b.writeln('User ka sawal: $question');
  return b.toString();
}
