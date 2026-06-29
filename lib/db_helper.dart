// lib/db_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'models/record.dart';
import 'models/reward.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._internal();
  DBHelper._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  // -----------------------------
  // ✅ 工具：檢查欄位是否存在（避免 duplicate column）
  // -----------------------------
  Future<bool> _columnExists(Database db, String table, String column) async {
    final result = await db.rawQuery('PRAGMA table_info($table)');
    return result.any((row) => row['name'] == column);
  }

  // -----------------------------
  // ✅ 工具：檢查資料表是否存在
  // -----------------------------
  Future<bool> _tableExists(Database db, String table) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [table],
    );
    return rows.isNotEmpty;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'accounting.db');

    return await openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        // ✅ budgets 保險
        await db.execute('''
          CREATE TABLE IF NOT EXISTS budgets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            year INTEGER NOT NULL,
            month INTEGER NOT NULL,
            category TEXT,
            amount INTEGER NOT NULL
          )
        ''');

        // ✅ records.is_fixed 保險
        final hasRecords = await _tableExists(db, 'records');
        if (hasRecords && !await _columnExists(db, 'records', 'is_fixed')) {
          await db.execute('''
            ALTER TABLE records
            ADD COLUMN is_fixed INTEGER NOT NULL DEFAULT 0
          ''');
        }

        // ✅ 遊戲表 + state row 保險
        await _createGameTables(db);
        await _ensureGameStateRow(db);

        // ✅ rewards：保險把未放置的 tile_index 統一成 -1（避免舊資料 NULL）
        final hasRewards = await _tableExists(db, 'rewards');
        if (hasRewards) {
          await db.execute('UPDATE rewards SET tile_index = -1 WHERE tile_index IS NULL');
        }
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // ✅ records
    await db.execute('''
      CREATE TABLE records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        category TEXT NOT NULL,
        note TEXT,
        date INTEGER NOT NULL,
        is_fixed INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // ✅ budgets
    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        category TEXT,
        amount INTEGER NOT NULL
      )
    ''');

    // ✅ 遊戲表
    await _createGameTables(db);

    // ✅ state 初始化
    await _ensureGameStateRow(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // v1 -> v2：budgets
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS budgets (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          year INTEGER NOT NULL,
          month INTEGER NOT NULL,
          category TEXT,
          amount INTEGER NOT NULL
        )
      ''');
    }

    // v2 -> v3：records.is_fixed
    if (oldVersion < 3) {
      final hasRecords = await _tableExists(db, 'records');
      if (hasRecords && !await _columnExists(db, 'records', 'is_fixed')) {
        await db.execute('''
          ALTER TABLE records
          ADD COLUMN is_fixed INTEGER NOT NULL DEFAULT 0
        ''');
      }
    }

    // v3 -> v4：遊戲表 + state
    if (oldVersion < 4) {
      await _createGameTables(db);
      await _ensureGameStateRow(db);
    }

    // v4 -> v5：rewards 欄位 + reward_history 防重複
    if (oldVersion < 5) {
      final hasRewards = await _tableExists(db, 'rewards');
      if (hasRewards) {
        if (!await _columnExists(db, 'rewards', 'tile_index')) {
          await db.execute('ALTER TABLE rewards ADD COLUMN tile_index INTEGER');
        }
        if (!await _columnExists(db, 'rewards', 'icon')) {
          await db.execute("ALTER TABLE rewards ADD COLUMN icon TEXT NOT NULL DEFAULT '🎁'");
        }
        if (!await _columnExists(db, 'rewards', 'value')) {
          await db.execute('ALTER TABLE rewards ADD COLUMN value INTEGER NOT NULL DEFAULT 0');
        }
        if (!await _columnExists(db, 'rewards', 'repeatable')) {
          await db.execute('ALTER TABLE rewards ADD COLUMN repeatable INTEGER NOT NULL DEFAULT 0');
        }
        // 把 NULL 補成 -1（未放置）
        await db.execute('UPDATE rewards SET tile_index = -1 WHERE tile_index IS NULL');
      } else {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS rewards (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            note TEXT,
            enabled INTEGER NOT NULL DEFAULT 1,
            tile_index INTEGER NOT NULL DEFAULT -1,
            icon TEXT NOT NULL DEFAULT '🎁',
            value INTEGER NOT NULL DEFAULT 0,
            repeatable INTEGER NOT NULL DEFAULT 0
          )
        ''');
      }

      // ✅ reward_history：一次性防重複（reward_id PRIMARY KEY）
      await db.execute('DROP TABLE IF EXISTS reward_history');
      await db.execute('''
        CREATE TABLE reward_history (
          reward_id INTEGER PRIMARY KEY,
          claimed_at INTEGER NOT NULL
        )
      ''');

      // game_state：board_size = 28
      final hasGame = await _tableExists(db, 'game_state');
      if (hasGame) {
        await db.execute('UPDATE game_state SET board_size = 28 WHERE id = 1');
      }
    }

    // v5 -> v6：統一 rewards.tile_index 規則（未放置 = -1）
    if (oldVersion < 6) {
      final hasRewards = await _tableExists(db, 'rewards');
      if (hasRewards) {
        await db.execute('UPDATE rewards SET tile_index = -1 WHERE tile_index IS NULL');
      }
    }
  }

  // =============================
  // ✅ 遊戲：建表（可重複呼叫）
  // 規則：tile_index = -1 代表「未放置(手動)」
  // =============================
  Future<void> _createGameTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS game_state (
        id INTEGER PRIMARY KEY,
        dice INTEGER NOT NULL DEFAULT 0,
        position INTEGER NOT NULL DEFAULT 0,
        board_size INTEGER NOT NULL DEFAULT 28,
        days_per_dice INTEGER NOT NULL DEFAULT 1,
        streak INTEGER NOT NULL DEFAULT 0,
        last_checkin_key TEXT,
        last_award_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS rewards (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        note TEXT,
        enabled INTEGER NOT NULL DEFAULT 1,
        tile_index INTEGER NOT NULL DEFAULT -1,
        icon TEXT NOT NULL DEFAULT '🎁',
        value INTEGER NOT NULL DEFAULT 0,
        repeatable INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reward_history (
        reward_id INTEGER PRIMARY KEY,
        claimed_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _ensureGameStateRow(Database db) async {
    final rows = await db.query('game_state', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      await db.insert('game_state', {
        'id': 1,
        'dice': 100,
        'position': 0,
        'board_size': 28,
        'days_per_dice': 1,
        'streak': 0,
        'last_checkin_key': null,
        'last_award_at': null,
      });
    }
  }

  /// 給外部呼叫（GameService）
  Future<void> ensureGameStateRow() async {
    final db = await database;
    await _ensureGameStateRow(db);
  }

  // =============================
  // ---------- 記帳 CRUD ----------
  // =============================
  Future<int> insertRecord(Record record) async {
    final db = await database;
    return await db.insert('records', record.toMap());
  }

  Future<int> updateRecord(Record record) async {
    final db = await database;
    return await db.update(
      'records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<int> deleteRecord(int id) async {
    final db = await database;
    return await db.delete('records', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Record>> getAllRecords() async {
    final db = await database;
    final maps = await db.query('records', orderBy: 'date DESC');
    return maps.map((e) => Record.fromMap(e)).toList();
  }

  /// 依分類統計支出，可選日期範圍（給 StatsPage 用）
  Future<List<Map<String, dynamic>>> getExpenseSummaryByCategory({
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await database;

    String where = 'type = 0';
    final whereArgs = <Object?>[];

    if (start != null) {
      where += ' AND date >= ?';
      whereArgs.add(start.millisecondsSinceEpoch);
    }
    if (end != null) {
      where += ' AND date < ?';
      whereArgs.add(end.millisecondsSinceEpoch);
    }

    return await db.query(
      'records',
      columns: ['category', 'SUM(amount) AS total'],
      where: where,
      whereArgs: whereArgs,
      groupBy: 'category',
    );
  }

  /// 某分類在日期範圍內的支出明細（給 CategoryDetailPage 用）
  Future<List<Record>> getRecordsByCategoryAndRange({
    required String category,
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await database;

    String where = 'type = 0 AND category = ?';
    final whereArgs = <Object?>[category];

    if (start != null) {
      where += ' AND date >= ?';
      whereArgs.add(start.millisecondsSinceEpoch);
    }
    if (end != null) {
      where += ' AND date < ?';
      whereArgs.add(end.millisecondsSinceEpoch);
    }

    final maps = await db.query(
      'records',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'date DESC',
    );
    return maps.map((e) => Record.fromMap(e)).toList();
  }

  // =============================
  // ---------- 預算相關 ----------
  // =============================
  Future<int?> getTotalBudget(int year, int month) async {
    final db = await database;
    final result = await db.query(
      'budgets',
      columns: ['amount'],
      where: 'year = ? AND month = ? AND category IS NULL',
      whereArgs: [year, month],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return (result.first['amount'] as num).toInt();
  }

  Future<Map<String, int>> getCategoryBudgets(int year, int month) async {
    final db = await database;
    final result = await db.query(
      'budgets',
      columns: ['category', 'amount'],
      where: 'year = ? AND month = ? AND category IS NOT NULL',
      whereArgs: [year, month],
    );

    final map = <String, int>{};
    for (final row in result) {
      final cat = row['category'] as String?;
      final amt = (row['amount'] as num).toInt();
      if (cat != null) map[cat] = amt;
    }
    return map;
  }

  /// 單筆設定（總預算 category=null / 分類預算 category='食'...）
  Future<void> setBudget({
    required int year,
    required int month,
    String? category,
    required int amount,
  }) async {
    final db = await database;

    if (category == null) {
      await db.delete(
        'budgets',
        where: 'year = ? AND month = ? AND category IS NULL',
        whereArgs: [year, month],
      );
    } else {
      await db.delete(
        'budgets',
        where: 'year = ? AND month = ? AND category = ?',
        whereArgs: [year, month, category],
      );
    }

    await db.insert('budgets', {
      'year': year,
      'month': month,
      'category': category,
      'amount': amount,
    });
  }

  Future<void> clearBudget({
    required int year,
    required int month,
    String? category,
  }) async {
    final db = await database;

    if (category == null) {
      await db.delete(
        'budgets',
        where: 'year = ? AND month = ? AND category IS NULL',
        whereArgs: [year, month],
      );
    } else {
      await db.delete(
        'budgets',
        where: 'year = ? AND month = ? AND category = ?',
        whereArgs: [year, month, category],
      );
    }
  }

  // ✅✅✅ 你 budget_page.dart 會用到的兩個方法（補上就不會報錯）
  Future<void> setTotalBudget(int year, int month, int total) async {
    await setBudget(year: year, month: month, category: null, amount: total);
  }

  Future<void> setCategoryBudgets(int year, int month, Map<String, int> catBudgets) async {
    final db = await database;
    final batch = db.batch();

    // 先清掉舊的分類預算
    batch.delete(
      'budgets',
      where: 'year = ? AND month = ? AND category IS NOT NULL',
      whereArgs: [year, month],
    );

    // 再插入新的
    catBudgets.forEach((cat, amt) {
      batch.insert('budgets', {
        'year': year,
        'month': month,
        'category': cat,
        'amount': amt,
      });
    });

    await batch.commit(noResult: true);
  }

  // =============================
  // ✅ Rewards（地圖獎勵）CRUD
  // 規則：tile_index = -1 代表「未放置(手動)」
  // =============================

  /// ✅ monopoly_game_page.dart 會用到
  Future<int> insertReward(Reward reward) async {
    final db = await database;
    final map = reward.toMap()..remove('id');
    return await db.insert('rewards', map);
  }

  /// ✅ RewardsPage 用的新增（你原本就在呼叫 DBHelper.instance.addReward）
  Future<int> addReward(
      String title, {
        String? note,
        int tileIndex = -1,
        String icon = '🎁',
        int value = 0,
        bool enabled = true,
        bool repeatable = false,
      }) async {
    final db = await database;
    return await db.insert('rewards', {
      'title': title,
      'note': note,
      'enabled': enabled ? 1 : 0,
      'tile_index': tileIndex,
      'icon': icon,
      'value': value,
      'repeatable': repeatable ? 1 : 0,
    });
  }

  Future<int> updateReward(Reward reward) async {
    final db = await database;
    final map = reward.toMap()..remove('id');
    return await db.update(
      'rewards',
      map,
      where: 'id = ?',
      whereArgs: [reward.id],
    );
  }

  Future<int> deleteReward(int id) async {
    final db = await database;
    final n = await db.delete('rewards', where: 'id = ?', whereArgs: [id]);
    await db.delete('reward_history', where: 'reward_id = ?', whereArgs: [id]);
    return n;
  }

  Future<int> setRewardEnabled(int id, bool enabled) async {
    final db = await database;
    return await db.update(
      'rewards',
      {'enabled': enabled ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// ✅ RewardsPage 需要：取得全部獎勵
  Future<List<Reward>> getAllRewards() async {
    final db = await database;
    final rows = await db.query('rewards', orderBy: 'id DESC');
    return rows.map((e) => Reward.fromMap(e)).toList();
  }

  /// ✅ 走到某格要觸發的獎勵（只取 enabled 且 tile_index = index）
  Future<List<Reward>> getRewardsOnTile(int tileIndex) async {
    final db = await database;
    final rows = await db.query(
      'rewards',
      where: 'enabled = 1 AND tile_index = ?',
      whereArgs: [tileIndex],
      orderBy: 'id DESC',
    );
    return rows.map((e) => Reward.fromMap(e)).toList();
  }

  /// ✅ 地圖顯示用：只取「放在地圖上的」依 tile_index 分組（tile_index >= 0）
  Future<Map<int, List<Reward>>> getRewardsByTile() async {
    final db = await database;
    final rows = await db.query(
      'rewards',
      where: 'enabled = 1 AND tile_index >= 0',
    );

    final map = <int, List<Reward>>{};
    for (final r in rows.map((e) => Reward.fromMap(e))) {
      final idx = r.tileIndex;
      map.putIfAbsent(idx, () => []).add(r);
    }
    return map;
  }

  // =============================
  // ✅ reward_history：一次性防重複
  // =============================
  Future<bool> isRewardClaimed(int rewardId) async {
    final db = await database;
    final rows = await db.query(
      'reward_history',
      where: 'reward_id = ?',
      whereArgs: [rewardId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> claimReward(int rewardId) async {
    final db = await database;
    await db.insert(
      'reward_history',
      {
        'reward_id': rewardId,
        'claimed_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // =============================
  // （可選）如果你想要一鍵重置DB（除錯用）
  // =============================
  Future<void> debugDropAll() async {
    final db = await database;
    await db.execute('DROP TABLE IF EXISTS records');
    await db.execute('DROP TABLE IF EXISTS budgets');
    await db.execute('DROP TABLE IF EXISTS game_state');
    await db.execute('DROP TABLE IF EXISTS rewards');
    await db.execute('DROP TABLE IF EXISTS reward_history');
  }
}
