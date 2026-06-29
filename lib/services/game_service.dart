// lib/services/game_service.dart
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import '../db_helper.dart';

class RollResult {
  final int step;
  final int startPos;
  final int endPos;
  RollResult({required this.step, required this.startPos, required this.endPos});
}

class GameService {
  static final GameService instance = GameService._internal();
  GameService._internal();

  final _rng = Random();

  Future<Map<String, dynamic>> getState() async {
    final db = await DBHelper.instance.database;
    await DBHelper.instance.ensureGameStateRow();

    // ✅ 每次讀取狀態都先做一次 check-in 同步
    await _syncCheckin(db);

    final rows = await db.query('game_state', where: 'id = 1', limit: 1);
    return rows.isEmpty ? {} : rows.first;
  }

  /// ✅ A 解法：記帳新增/編輯後呼叫，立刻同步 streak / dice
  Future<void> onRecordSaved() async {
    final db = await DBHelper.instance.database;
    await DBHelper.instance.ensureGameStateRow();
    await _syncCheckin(db);
  }

  Future<void> _syncCheckin(Database db) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final end = DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;

    final hasToday = await db.query(
      'records',
      columns: ['id'],
      where: 'date >= ? AND date < ?',
      whereArgs: [start, end],
      limit: 1,
    );

    if (hasToday.isEmpty) return;

    final stateRows = await db.query('game_state', where: 'id = 1', limit: 1);
    if (stateRows.isEmpty) return;
    final s = stateRows.first;

    final lastKey = s['last_checkin_key'] as String?;
    final todayKey = '${now.year}-${now.month}-${now.day}';

    if (lastKey == todayKey) return;

    final streak = (s['streak'] as int?) ?? 0;
    final daysPerDice = (s['days_per_dice'] as int?) ?? 1;
    final newStreak = streak + 1;

    int dice = (s['dice'] as int?) ?? 0;
    if (daysPerDice > 0 && (newStreak % daysPerDice == 0)) {
      dice += 1;
    }

    await db.update(
      'game_state',
      {
        'streak': newStreak,
        'dice': dice,
        'last_checkin_key': todayKey,
      },
      where: 'id = 1',
    );
  }

  Future<RollResult> rollDiceAndMove() async {
    final db = await DBHelper.instance.database;
    await DBHelper.instance.ensureGameStateRow();

    final rows = await db.query('game_state', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      return RollResult(step: 0, startPos: 0, endPos: 0);
    }

    final s = rows.first;
    final boardSize = (s['board_size'] as int?) ?? 28;
    int dice = (s['dice'] as int?) ?? 0;
    int pos = (s['position'] as int?) ?? 0;

    if (dice <= 0) {
      return RollResult(step: 0, startPos: pos, endPos: pos);
    }

    final step = _rng.nextInt(6) + 1;
    final startPos = pos;
    final endPos = (pos + step) % boardSize;

    dice -= 1;

    await db.update(
      'game_state',
      {'dice': dice, 'position': endPos},
      where: 'id = 1',
    );

    return RollResult(step: step, startPos: startPos, endPos: endPos);
  }
}
