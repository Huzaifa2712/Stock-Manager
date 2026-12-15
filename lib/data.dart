import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kGreen = Color(0xFF1E8A56);
const kGreenDark = Color(0xFF16603C);
const kBg = Color(0xFFF4F6F5);

/// One app-wide store. Every screen listens to it, so changes show up everywhere at once.
final Store store = Store();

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
  return 'In Stock';
}

String expiryText(StockItem it) {
  if (it.expMonth == null || it.expYear == null) return '';
  return ' • Exp ${it.expMonth.toString().padLeft(2, '0')}/${it.expYear}';
}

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
      // Corrupt saved data: start empty rather than crash.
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

  /// Call after any change. Updates the screen right away and saves to the phone.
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
