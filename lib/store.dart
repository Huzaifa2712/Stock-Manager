import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'assistant_core.dart';
import 'models.dart';
import 'task.dart';

/// One app-wide store. Every screen listens to it, so a change shows up everywhere at once.
final Store store = Store();

class Store extends ChangeNotifier {
  static const _itemsKey = 'items_v1';
  static const _sectionsKey = 'sections_v1';
  static const _expensesKey = 'expenses_v1';
  static const _tasksKey = 'tasks_v1';

  List<String> sections = ['Groceries', 'Medicines', 'Cleaning'];
  List<StockItem> items = [];
  List<Expense> expenses = [];
  List<Task> tasks = [];
  bool loaded = false;

  String? _groupId;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _itemSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _expenseSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _taskSub;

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
    try {
      final p = await SharedPreferences.getInstance();
      final t = p.getString(_tasksKey);
      if (t != null) {
        tasks = (jsonDecode(t) as List)
            .map((x) => Task.fromJson(Map<String, dynamic>.from(x as Map)))
            .toList();
      }
    } catch (_) {}
    if (sections.isEmpty) sections = ['Groceries'];
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_sectionsKey, jsonEncode(sections));
    await p.setString(_itemsKey, jsonEncode(items.map((e) => e.toJson()).toList()));
    await p.setString(_expensesKey, jsonEncode(expenses.map((e) => e.toJson()).toList()));
    await p.setString(_tasksKey, jsonEncode(tasks.map((t) => t.toJson()).toList()));
  }

  /// Call after any change. Updates the screens right away and saves to the phone.
  void save() {
    notifyListeners();
    _persist().catchError((_) {});
  }

  // ---- Group sharing -------------------------------------------------------

  /// Shares items and expenses with a group, so every member sees the same stock.
  /// Pass null to stop sharing (the data stays on this phone).
  void useGroup(String? gid) {
    if (gid == _groupId) return;
    _itemSub?.cancel();
    _expenseSub?.cancel();
    _taskSub?.cancel();
    _itemSub = null;
    _expenseSub = null;
    _taskSub = null;
    _groupId = gid;
    if (gid == null) return;

    final root = FirebaseFirestore.instance.collection('groups').doc(gid);

    var firstItems = true;
    _itemSub = root.collection('items').snapshots().listen((snap) {
      final remote = snap.docs.map((d) => StockItem.fromJson(d.data())).toList();
      if (firstItems) {
        // First snapshot in this group: upload items this phone has that the group lacks.
        final remoteIds = snap.docs.map((d) => d.id).toSet();
        final extra = items.where((it) => !remoteIds.contains(it.id)).toList();
        for (final it in extra) {
          _cloudSet('items', it.id, it.toJson());
        }
        items = [...remote, ...extra];
        firstItems = false;
      } else {
        items = remote;
      }
      notifyListeners();
      _persist().catchError((_) {});
    }, onError: (_) {});

    var firstExpenses = true;
    _expenseSub = root.collection('expenses').snapshots().listen((snap) {
      final remote = snap.docs.map((d) => Expense.fromJson(d.data())).toList();
      if (firstExpenses) {
        final remoteIds = snap.docs.map((d) => d.id).toSet();
        final extra = expenses.where((e) => !remoteIds.contains(e.id)).toList();
        for (final e in extra) {
          _cloudSet('expenses', e.id, e.toJson());
        }
        expenses = [...remote, ...extra];
        firstExpenses = false;
      } else {
        expenses = remote;
      }
      notifyListeners();
      _persist().catchError((_) {});
    }, onError: (_) {});
    var firstTasks = true;
    _taskSub = root.collection('tasks').snapshots().listen((snap) {
      final remote = snap.docs.map((d) => Task.fromJson(d.data())).toList();
      if (firstTasks) {
        final remoteIds = snap.docs.map((d) => d.id).toSet();
        final extra = tasks.where((t) => !remoteIds.contains(t.id)).toList();
        for (final t in extra) {
          _cloudSet('tasks', t.id, t.toJson());
        }
        tasks = [...remote, ...extra];
        firstTasks = false;
      } else {
        tasks = remote;
      }
      notifyListeners();
      _persist().catchError((_) {});
    }, onError: (_) {});
  }

  void _cloudSet(String collection, String id, Map<String, dynamic> data) {
    final gid = _groupId;
    if (gid == null) return;
    FirebaseFirestore.instance
        .collection('groups')
        .doc(gid)
        .collection(collection)
        .doc(id)
        .set(data)
        .catchError((_) {});
  }

  void _cloudDelete(String collection, String id) {
    final gid = _groupId;
    if (gid == null) return;
    FirebaseFirestore.instance
        .collection('groups')
        .doc(gid)
        .collection(collection)
        .doc(id)
        .delete()
        .catchError((_) {});
  }

  // ---- Tasks ---------------------------------------------------------------

  void addTask(String title) {
    final text = title.trim();
    if (text.isEmpty) return;
    final task = Task(id: newId(), title: text);
    tasks.add(task);
    _cloudSet('tasks', task.id, task.toJson());
    save();
  }

  void toggleTask(Task t) {
    t.done = !t.done;
    _cloudSet('tasks', t.id, t.toJson());
    save();
  }

  void removeTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    _cloudDelete('tasks', id);
    save();
  }

  // ---- Items ---------------------------------------------------------------

  void addItem(StockItem it) {
    items.add(it);
    _cloudSet('items', it.id, it.toJson());
    save();
  }

  void removeItem(String id) {
    items.removeWhere((e) => e.id == id);
    _cloudDelete('items', id);
    save();
  }

  void changeQty(StockItem it, int delta) {
    final next = it.qty + delta;
    it.qty = next < 0 ? 0 : (next > 9999 ? 9999 : next);
    _cloudSet('items', it.id, it.toJson());
    save();
  }

  /// Applies a change decided by the assistant.
  void applyAction(AssistantAction action) {
    if (action is AddItemAction) {
      addItem(action.item);
    } else if (action is ChangeQtyAction) {
      changeQty(action.item, action.delta);
    }
  }

  // ---- Sections (kept on this phone) ---------------------------------------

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

  // ---- Expenses ------------------------------------------------------------

  void addExpense(Expense e) {
    expenses.insert(0, e);
    _cloudSet('expenses', e.id, e.toJson());
    save();
  }

  void removeExpense(String id) {
    expenses.removeWhere((e) => e.id == id);
    _cloudDelete('expenses', id);
    save();
  }
}
