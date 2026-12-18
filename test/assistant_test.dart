import 'package:flutter_test/flutter_test.dart';
import 'package:stock_manager/assistant_core.dart';
import 'package:stock_manager/models.dart';

StockItem mk(String name, int qty, {String section = 'Groceries'}) => StockItem(
      id: name,
      name: name,
      section: section,
      qty: qty,
      unit: 'pcs',
    );

List<StockItem> freshItems() => [
      mk('Atta', 3),
      mk('Cheeni', 0),
      mk('Panadol', 1, section: 'Medicines'),
    ];

AssistantResult ask(String text, {List<StockItem>? items}) => handleCommand(
      text,
      items: items ?? freshItems(),
      sections: const ['Groceries', 'Medicines'],
      expenses: const [],
      now: DateTime(2026, 12, 17),
    );

void main() {
  test('finds an item and shows its stock', () {
    final r = ask('atta kahan hai');
    expect(r.items.map((e) => e.name), ['Atta']);
    expect(r.text, contains('3'));
    expect(r.action, isNull);
  });

  test('understands the misspelling aata and a question word', () {
    final r = ask('aata kitna he');
    expect(r.items.single.name, 'Atta');
    expect(r.action, isNull);
  });

  test('adds stock with "kro"', () {
    final r = ask('atta 2 kro');
    expect(r.action, isA<ChangeQtyAction>());
    expect((r.action as ChangeQtyAction).delta, 2);
  });

  test('reduces stock with "use kiya"', () {
    final r = ask('atta 1 use kiya');
    expect((r.action as ChangeQtyAction).delta, -1);
  });

  test('"khatam" sets stock to zero', () {
    final r = ask('panadol khatam');
    expect((r.action as ChangeQtyAction).delta, -1);
  });

  test('a question to the assistant never creates an item', () {
    final r = ask('kia tum groceries kr skkte ho');
    expect(r.action, isNull);
    expect(r.text, helpText);
  });

  test('"krdo" after a greeting is a command word, not part of the item name', () {
    final r = ask('hello aata add krdo');
    expect(r.action, isA<ChangeQtyAction>());
    final act = r.action as ChangeQtyAction;
    expect(act.item.name, 'Atta');
    expect(act.delta, 1);
  });

  test('a new item is created only when asked to add it', () {
    final r = ask('bread 2 add karo');
    expect(r.action, isA<AddItemAction>());
    final item = (r.action as AddItemAction).item;
    expect(item.name, 'Bread');
    expect(item.qty, 2);
    expect(item.section, 'Groceries');
  });

  test('a medicine goes to the medicines section', () {
    final r = ask('brufen 1 add karo');
    final item = (r.action as AddItemAction).item;
    expect(item.section, 'Medicines');
  });

  test('a known item gets stock added instead of a duplicate', () {
    final r = ask('chini 2 add karo');
    expect(r.action, isA<ChangeQtyAction>());
    expect((r.action as ChangeQtyAction).delta, 2);
  });

  test('unknown word is not added and says it was not found', () {
    final r = ask('bread');
    expect(r.action, isNull);
    expect(r.text, contains('nahi mila'));
  });

  test('a long sentence is not turned into an item', () {
    final r = ask('mujhe kal bazar se bohat saari cheezain lani hain aur wo bhi jaldi');
    expect(r.action, isNull);
  });

  test('low stock question lists the low and empty items', () {
    final r = ask('kam stock');
    expect(r.items.length, 2);
    expect(r.action, isNull);
  });

  test('total question', () {
    final r = ask('kitne items');
    expect(r.text, contains('Kul items: 3'));
  });

  test('expiry question with no expiry set', () {
    final r = ask('expiry');
    expect(r.text, contains('expire nahi'));
  });

  test('greeting gets a greeting, not an action', () {
    final r = ask('salam');
    expect(r.text, startsWith('Walaikum'));
    expect(r.action, isNull);
  });

  test('thanks gets a thanks reply', () {
    final r = ask('shukriya');
    expect(r.text, startsWith('Shukriya'));
  });

  test('two matching items asks which one, without changing anything', () {
    final items = [mk('Atta Super', 2), mk('Atta Chakki', 5)];
    final r = ask('atta 1 use kiya', items: items);
    expect(r.action, isNull);
    expect(r.items.length, 2);
  });

  test('normalize maps spelling variants and strips punctuation', () {
    expect(normalize('Aata?? Chini!'), 'atta cheeni');
  });

  test('levenshtein distance basics', () {
    expect(levenshtein('atta', 'atta'), 0);
    expect(levenshtein('atta', 'aata'), 1);
  });
}
