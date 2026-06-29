// lib/models/game_state.dart
class GameState {
  final int dice;
  final int position;
  final int boardSize;
  final int daysPerDice;
  final int streak;
  final String? lastCheckinKey;

  GameState({
    required this.dice,
    required this.position,
    required this.boardSize,
    required this.daysPerDice,
    required this.streak,
    required this.lastCheckinKey,
  });

  factory GameState.fromMap(Map<String, dynamic> map) => GameState(
    dice: (map['dice'] as int?) ?? 0,
    position: (map['position'] as int?) ?? 0,
    boardSize: (map['board_size'] as int?) ?? 28,
    daysPerDice: (map['days_per_dice'] as int?) ?? 1,
    streak: (map['streak'] as int?) ?? 0,
    lastCheckinKey: map['last_checkin_key'] as String?,
  );
}
