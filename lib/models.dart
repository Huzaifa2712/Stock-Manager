// Pure Dart models. No Flutter imports, so they can be unit tested.

enum StockStatus { out, expired, low, expiring, ok }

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

  String get unitLabel => unit.trim().isEmpty ? 'pcs' : unit.trim();

  bool get isOut => qty <= 0;
  bool get isLow => qty > 0 && qty <= 1;

  /// Last day of the expiry month, or null when no expiry is set.
  DateTime? get expiryEnd {
    final m = expMonth;
    final y = expYear;
    if (m == null || y == null) return null;
    return DateTime(y, m + 1, 0);
  }

  bool isExpiredAt(DateTime now) {
    final end = expiryEnd;
    return end != null && end.isBefore(now);
  }

  bool isExpiringSoonAt(DateTime now) {
    final end = expiryEnd;
    if (end == null || isExpiredAt(now)) return false;
    return end.difference(now).inDays <= 60;
  }

  String get expiryLabel {
    final m = expMonth;
    final y = expYear;
    if (m == null || y == null) return '';
    return '${m.toString().padLeft(2, '0')}/$y';
  }
}

StockStatus statusOf(StockItem it, [DateTime? now]) {
  final t = now ?? DateTime.now();
  if (it.isOut) return StockStatus.out;
  if (it.isExpiredAt(t)) return StockStatus.expired;
  if (it.isLow) return StockStatus.low;
  if (it.isExpiringSoonAt(t)) return StockStatus.expiring;
  return StockStatus.ok;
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
