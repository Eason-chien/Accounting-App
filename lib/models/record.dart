// lib/models/record.dart
class Record {
  final int? id;
  final int type; // 0=支出, 1=收入
  final int amount;
  final String category;
  final String? note;
  final int date; // millisecondsSinceEpoch
  final bool isFixed; // 固定支出

  Record({
    this.id,
    required this.type,
    required this.amount,
    required this.category,
    this.note,
    required this.date,
    this.isFixed = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type,
    'amount': amount,
    'category': category,
    'note': note,
    'date': date,
    'is_fixed': isFixed ? 1 : 0,
  };

  factory Record.fromMap(Map<String, dynamic> map) => Record(
    id: map['id'] as int?,
    type: (map['type'] as int?) ?? 0,
    amount: (map['amount'] as int?) ?? 0,
    category: (map['category'] as String?) ?? '',
    note: map['note'] as String?,
    date: (map['date'] as int?) ?? 0,
    isFixed: ((map['is_fixed'] as int?) ?? 0) == 1,
  );
}
