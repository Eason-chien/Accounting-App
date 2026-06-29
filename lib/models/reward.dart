// lib/models/reward.dart
class Reward {
  final int? id;
  final int tileIndex;
  final String title;
  final String? note;
  final int value;
  final String icon;
  final bool enabled;
  final bool repeatable;

  const Reward({
    this.id,
    required this.tileIndex,
    required this.title,
    this.note,
    this.value = 0,
    this.icon = '🎁',
    this.enabled = true,
    this.repeatable = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'tile_index': tileIndex, // ✅ 改這裡
    'title': title,
    'note': note,
    'value': value,
    'icon': icon,
    'enabled': enabled ? 1 : 0,
    'repeatable': repeatable ? 1 : 0,
  };

  factory Reward.fromMap(Map<String, dynamic> m) => Reward(
    id: m['id'] as int?,
    tileIndex: (m['tile_index'] as num?)?.toInt() ?? 0, // ✅ 改這裡
    title: (m['title'] ?? '') as String,
    note: m['note'] as String?,
    value: (m['value'] as num?)?.toInt() ?? 0,
    icon: (m['icon'] ?? '🎁') as String,
    enabled: ((m['enabled'] as num?)?.toInt() ?? 1) == 1,
    repeatable: ((m['repeatable'] as num?)?.toInt() ?? 0) == 1,
  );
}
