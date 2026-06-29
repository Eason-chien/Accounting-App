import 'package:flutter/material.dart';
import '../db_helper.dart';
import '../models/reward.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  bool _loading = true;
  List<Reward> _rewards = [];

  // 配色系統
  static const Color _bg = Color(0xFFF8FAFC);
  static const Color _indigoBrand = Color(0xFF3F51B5);

  static const int boardSize = 28;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await DBHelper.instance.getAllRewards();
    if (!mounted) return;
    setState(() {
      _rewards = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('獎勵管理中心', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _showEditSheet(),
            icon: const Icon(Icons.add_circle_outline_rounded, color: _indigoBrand), // ✅ 這裡保留 const 沒問題（color 是 const）
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _indigoBrand))
          : _rewards.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        physics: const BouncingScrollPhysics(),
        itemCount: _rewards.length,
        itemBuilder: (_, i) => _rewardCard(_rewards[i]),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEditSheet(),
        backgroundColor: _indigoBrand,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('新增獎勵', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _rewardCard(Reward r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 15, offset: const Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _showEditSheet(reward: r),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // 左側 Icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _indigoBrand.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(child: Text(r.icon, style: const TextStyle(fontSize: 28))),
                ),
                const SizedBox(width: 16),

                // 中間文字資訊
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.title,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildTag(r.tileIndex >= 0 ? '第 ${r.tileIndex} 格' : '未放置', Colors.blue),
                          _buildTag(r.repeatable ? '可重複' : '一次性', Colors.orange),
                          if (r.value > 0) _buildTag('Value: ${r.value}', Colors.teal),
                        ],
                      ),
                      if (r.note != null && r.note!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          r.note!.trim(),
                          style: TextStyle(color: Colors.blueGrey.shade300, fontSize: 12, fontWeight: FontWeight.w600),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ]
                    ],
                  ),
                ),

                // 右側操作開關
                Column(
                  children: [
                    Switch.adaptive(
                      value: r.enabled,
                      activeColor: _indigoBrand,
                      onChanged: (v) async {
                        await DBHelper.instance.setRewardEnabled(r.id!, v);
                        await _load();
                      },
                    ),
                    const Text('狀態', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
    );
  }

  // =========================
  // ✅ 新增 / 編輯 BottomSheet
  // =========================
  Future<void> _showEditSheet({Reward? reward}) async {
    final isEdit = reward != null;

    final titleCtrl = TextEditingController(text: reward?.title ?? '');
    final noteCtrl = TextEditingController(text: reward?.note ?? '');

    String currentIcon = reward?.icon ?? '🎁';
    int tileIndex = reward?.tileIndex ?? -1;
    bool enabled = reward?.enabled ?? true;
    bool repeatable = reward?.repeatable ?? false;

    // ✅ 數字欄位用 controller（避免 initialValue+controller 爆炸）
    final valueCtrl = TextEditingController(text: (reward?.value ?? 0).toString());

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              padding: EdgeInsets.fromLTRB(24, 12, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(isEdit ? '✨ 編輯獎勵細節' : '🎁 新增獎勵項目',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        if (isEdit)
                          IconButton(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await _confirmDelete(reward);
                            },
                            icon: const Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 名稱與圖示區
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () async {
                            final picked = await _pickEmoji(ctx, currentIcon);
                            if (picked != null) setLocal(() => currentIcon = picked);
                          },
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.blueGrey.shade50),
                            ),
                            child: Center(child: Text(currentIcon, style: const TextStyle(fontSize: 36))),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(child: _buildTextField(controller: titleCtrl, label: '獎勵名稱', hint: '例如：財富自由')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(controller: noteCtrl, label: '補充說明', hint: '選填'),
                    const SizedBox(height: 20),

                    // 格點與數值配置
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: _buildDropdownField(
                            label: '配置格子',
                            value: tileIndex,
                            items: [
                              const DropdownMenuItem(value: -1, child: Text('未放置')),
                              ...List.generate(boardSize, (i) => DropdownMenuItem(value: i, child: Text('第 $i 格'))),
                            ],
                            onChanged: (v) => setLocal(() => tileIndex = v ?? -1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: _buildTextField(
                            controller: valueCtrl,
                            label: '數值',
                            hint: '0',
                            isNumber: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    _buildModernSwitch('目前啟用中', '玩家走到該格是否觸發', enabled, (v) => setLocal(() => enabled = v)),
                    _buildModernSwitch('可重複領取', '關閉則變為一次性任務', repeatable, (v) => setLocal(() => repeatable = v)),

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: () async {
                          final title = titleCtrl.text.trim();
                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('請輸入獎勵名稱')));
                            return;
                          }

                          final value = int.tryParse(valueCtrl.text.trim()) ?? 0;

                          final model = Reward(
                            id: reward?.id,
                            title: title,
                            note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                            tileIndex: tileIndex,
                            icon: currentIcon,
                            value: value,
                            enabled: enabled,
                            repeatable: repeatable,
                          );

                          if (isEdit) {
                            await DBHelper.instance.updateReward(model);
                          } else {
                            await DBHelper.instance.insertReward(model);
                          }

                          if (ctx.mounted) Navigator.pop(ctx);
                          await _load();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _indigoBrand,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          elevation: 0,
                        ),
                        child: Text(isEdit ? '儲存變更' : '確認新增',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =========================
  // 核心 UI 組件庫
  // =========================

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isNumber = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.blueGrey)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required int value,
    required List<DropdownMenuItem<int>> items,
    required ValueChanged<int?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.blueGrey)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              items: items,
              onChanged: onChanged,
              isExpanded: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernSwitch(String title, String sub, bool val, ValueChanged<bool> onChanged) {
    return SwitchListTile.adaptive(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      value: val,
      onChanged: onChanged,
      activeColor: _indigoBrand,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome_motion_rounded, size: 80, color: Colors.blueGrey.shade50),
          const SizedBox(height: 16),
          const Text('尚未建立任何獎勵紀錄', style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('為您的理財城市添加一些驚喜吧！', style: TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(Reward? r) async {
    if (r == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('確定刪除？', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Text('這將永久移除獎勵「${r.title}」。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('確認刪除', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await DBHelper.instance.deleteReward(r.id!);
      await _load();
    }
  }

  Future<String?> _pickEmoji(BuildContext context, String current) async {
    final emojis = ['🎁', '💰', '⭐', '🎉', '🏆', '🍀', '💎', '📈', '🏠', '🍔', '🎮', '📚'];
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('選擇代表圖示', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: emojis.length,
              itemBuilder: (ctx, i) => InkWell(
                onTap: () => Navigator.pop(ctx, emojis[i]),
                child: Container(
                  decoration: BoxDecoration(
                    color: emojis[i] == current ? _indigoBrand.withOpacity(0.1) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(child: Text(emojis[i], style: const TextStyle(fontSize: 28))),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
