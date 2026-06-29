import 'package:flutter/material.dart';
import '../db_helper.dart';
import '../models/reward.dart';
import '../services/game_service.dart';

class MonopolyGamePage extends StatefulWidget {
  const MonopolyGamePage({super.key});

  @override
  State<MonopolyGamePage> createState() => _MonopolyGamePageState();
}

class _MonopolyGamePageState extends State<MonopolyGamePage> {
  static const int boardSize = 28;

  int _position = 0;
  int _dice = 0;
  int _streak = 0;
  bool _loading = true;
  bool _isRolling = false;

  Map<int, List<Reward>> _rewardsByTile = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final state = await GameService.instance.getState();
    final rewards = await DBHelper.instance.getRewardsByTile();

    if (!mounted) return;
    setState(() {
      _position = (state['position'] as int?) ?? 0;
      _dice = (state['dice'] as int?) ?? 0;
      _streak = (state['streak'] as int?) ?? 0;
      _rewardsByTile = rewards;
      _loading = false;
    });
  }

  Future<void> _roll() async {
    if (_dice <= 0) {
      _showMsg('沒有骰子，先去記帳累積吧！');
      return;
    }
    if (_isRolling) return;

    setState(() => _isRolling = true);
    await Future.delayed(const Duration(milliseconds: 1000));

    final result = await GameService.instance.rollDiceAndMove();
    await _load();

    if (!mounted) return;
    setState(() => _isRolling = false);

    await _checkRewards(result.endPos);
  }

  Future<void> _checkRewards(int pos) async {
    final rewards = _rewardsByTile[pos];
    if (rewards == null || rewards.isEmpty) return;

    for (final r in rewards) {
      if (r.enabled == false) continue;

      if (!r.repeatable) {
        final claimed = await DBHelper.instance.isRewardClaimed(r.id!);
        if (claimed) continue;
      }

      await DBHelper.instance.claimReward(r.id!);
      if (!mounted) return;
      _showRewardDialog(r);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF334155),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        title: const Text('理財城市遊戲', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => _showMsg('記帳即可獲得骰子，移動並收集獎勵吧！'),
          )
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : Column(
        children: [
          _buildStatusHeader(),
          Expanded(child: _buildGameBoard()),
          _buildRollAction(),
        ],
      ),
    );
  }

  Widget _buildStatusHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        children: [
          _statusItem(Icons.local_fire_department_rounded, '連續記帳', '$_streak 天', Colors.orange),
          const SizedBox(width: 12),
          _statusItem(Icons.casino_rounded, '擁有骰子', '$_dice 顆', Colors.blue),
        ],
      ),
    );
  }

  Widget _statusItem(IconData icon, String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold)),
                Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF0F172A))),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildGameBoard() {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: boardSize,
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (_, i) => _buildTile(i),
    );
  }

  Widget _buildTile(int index) {
    final rewards = _rewardsByTile[index] ?? [];
    final isPlayer = index == _position;
    final enabledRewards = rewards.where((r) => r.enabled != false).toList();
    final icon = enabledRewards.isNotEmpty ? enabledRewards.first.icon : null;

    return GestureDetector(
      onTap: () => _editTile(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.elasticOut,
        decoration: BoxDecoration(
          color: isPlayer ? Colors.amber.shade400 : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            if (isPlayer) BoxShadow(color: Colors.amber.withOpacity(0.5), blurRadius: 15, spreadRadius: 2),
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 4)),
          ],
          border: Border.all(
            color: isPlayer ? Colors.amber.shade700 : Colors.transparent,
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 6,
              left: 8,
              child: Text(
                '$index',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade300, fontWeight: FontWeight.bold),
              ),
            ),
            if (icon != null) Text(icon, style: const TextStyle(fontSize: 24)),
            if (isPlayer) const Icon(Icons.person_pin_circle_rounded, size: 36, color: Color(0xFF3F51B5)),
            Positioned(
              bottom: 4,
              right: 4,
              child: Icon(Icons.edit_note_rounded, size: 14, color: Colors.blueGrey.withOpacity(0.2)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildRollAction() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 64,
        child: ElevatedButton(
          onPressed: _isRolling ? null : _roll,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2E7D32),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 0,
          ),
          child: _isRolling
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
              : const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.casino_rounded, size: 28),
              SizedBox(width: 12),
              Text('擲骰子前進', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ],
          ),
        ),
      ),
    );
  }

  void _showRewardDialog(Reward r) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Text(r.icon, style: const TextStyle(fontSize: 72)),
            const SizedBox(height: 24),
            const Text(
              '恭喜獲得！',
              style: TextStyle(color: Colors.blueGrey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
            const SizedBox(height: 4),
            Text(r.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
            if (r.note != null && r.note!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  r.note!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey.shade600, height: 1.5),
                ),
              ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F51B5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text('收下', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            )
          ],
        ),
      ),
    );
  }

  // --------------------
  // ✅ 編輯格子獎勵
  // --------------------
  Future<void> _editTile(int tileIndex) async {
    final rewards = _rewardsByTile[tileIndex] ?? [];
    final action = await showModalBottomSheet<_TileAction>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _buildTileSheet(tileIndex, rewards),
    );

    if (action == null) return;

    if (action.type == _TileActionType.add) {
      await _showAddOrEditRewardDialog(tileIndex: tileIndex);
    } else if (action.reward != null) {
      await _showAddOrEditRewardDialog(tileIndex: tileIndex, reward: action.reward);
    }
  }

  Widget _buildTileSheet(int tileIndex, List<Reward> rewards) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('格子 $tileIndex 獎勵配置', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                IconButton(
                  onPressed: () => Navigator.pop(context, _TileAction.add()),
                  icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.green, size: 28),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (rewards.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  '目前這裡還是荒地\n點擊右上方新增建築獎勵吧！',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey, height: 1.5),
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: rewards
                      .map(
                        (r) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Colors.grey.shade100,
                        child: Text(r.icon, style: const TextStyle(fontSize: 20)),
                      ),
                      title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(r.repeatable ? '多週目領取 OK' : '僅限一次性領取', style: const TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.edit_rounded, size: 18),
                      onTap: () => Navigator.pop(context, _TileAction.edit(r)),
                    ),
                  )
                      .toList(),
                ),
              ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddOrEditRewardDialog({required int tileIndex, Reward? reward}) async {
    final isEdit = reward != null;

    final titleCtrl = TextEditingController(text: reward?.title ?? '');
    final noteCtrl = TextEditingController(text: reward?.note ?? '');
    final iconCtrl = TextEditingController(text: reward?.icon ?? '🎁');
    bool repeatable = reward?.repeatable ?? false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 18),
                Text(isEdit ? '編輯獎勵' : '新增獎勵', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),

                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final emojis = ['🎁', '💰', '⭐', '🎉', '🏆', '🍀', '💎'];
                        final picked = await showModalBottomSheet<String>(
                          context: context,
                          builder: (_) => Container(
                            padding: const EdgeInsets.all(20),
                            child: Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              children: emojis
                                  .map(
                                    (e) => GestureDetector(
                                  onTap: () => Navigator.pop(context, e),
                                  child: Text(e, style: const TextStyle(fontSize: 32)),
                                ),
                              )
                                  .toList(),
                            ),
                          ),
                        );
                        if (picked != null) {
                          iconCtrl.text = picked;
                          (ctx as Element).markNeedsBuild();
                        }
                      },
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(16)),
                        child: Center(child: Text(iconCtrl.text, style: const TextStyle(fontSize: 30))),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: titleCtrl,
                        decoration: const InputDecoration(labelText: '獎勵名稱', border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: '備註(選填)', border: OutlineInputBorder()),
                ),

                const SizedBox(height: 8),
                StatefulBuilder(
                  builder: (context, setSB) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('可重複領取'),
                    value: repeatable,
                    onChanged: (v) => setSB(() => repeatable = v),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    if (isEdit)
                      IconButton(
                        tooltip: '刪除',
                        onPressed: () async {
                          await DBHelper.instance.deleteReward(reward!.id!);
                          await _load();
                          if (!mounted) return;
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                      ),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final title = titleCtrl.text.trim();
                          if (title.isEmpty) {
                            _showMsg('請輸入獎勵名稱');
                            return;
                          }

                          final model = Reward(
                            id: reward?.id,
                            tileIndex: tileIndex,
                            title: title,
                            note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                            icon: iconCtrl.text.trim().isEmpty ? '🎁' : iconCtrl.text.trim(),
                            repeatable: repeatable,
                            enabled: true,
                            value: reward?.value ?? 0,
                          );

                          if (isEdit) {
                            await DBHelper.instance.updateReward(model);
                          } else {
                            await DBHelper.instance.insertReward(model);
                          }

                          await _load();
                          if (!mounted) return;
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3F51B5),
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: const Text('儲存', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _TileActionType { add, edit }

class _TileAction {
  final _TileActionType type;
  final Reward? reward;
  const _TileAction._(this.type, this.reward);

  factory _TileAction.add() => const _TileAction._(_TileActionType.add, null);
  factory _TileAction.edit(Reward r) => _TileAction._(_TileActionType.edit, r);
}
