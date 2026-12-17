import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'assistant_core.dart';
import 'models.dart';

/// One app-wide store. Every screen listens to it, so a change shows up everywhere at once.
final Store store = Store();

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
      // Corrupt saved data: start with what could be read instead of crashing.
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

  /// Call after any change. Updates the screens right away and saves to the phone.
  void save() {
    notifyListeners();
    _persist().catchError((_) {});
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
    final next = it.qty + delta;
    it.qty = next < 0 ? 0 : (next > 9999 ? 9999 : next);
    save();
  }

  /// Applies a change decided by the assistant.
  void applyAction(AssistantAction action) {
    if (action is AddItemAction) {
      items.add(action.item);
      save();
    } else if (action is ChangeQtyAction) {
      changeQty(action.item, action.delta);
    }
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
