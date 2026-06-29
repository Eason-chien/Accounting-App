// lib/pages/category_detail_page.dart
import 'package:flutter/material.dart';
import '../db_helper.dart';
import '../models/record.dart';

class CategoryDetailPage extends StatefulWidget {
  final String category;
  final String filter; // 全部/本月/本週

  const CategoryDetailPage({
    super.key,
    required this.category,
    required this.filter,
  });

  @override
  State<CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState extends State<CategoryDetailPage> {
  bool _loading = true;
  List<Record> _records = [];

  // Tailwind-like 色碼（避免 Colors.slate 不存在）
  static const Color _bg = Color(0xFFF8FAFC); // Slate-50
  static const Color _slate900 = Color(0xFF0F172A);
  static const Color _slate700 = Color(0xFF334155);
  static const Color _slate600 = Color(0xFF475569);
  static const Color _slate500 = Color(0xFF64748B);
  static const Color _slate400 = Color(0xFF94A3B8);
  static const Color _slate300 = Color(0xFFCBD5E1);
  static const Color _slate200 = Color(0xFFE2E8F0);
  static const Color _slate100 = Color(0xFFF1F5F9);

  // 分類色
  final Map<String, Color> _catColors = const {
    '食': Color(0xFFFB923C), // Orange-400
    '衣': Color(0xFF60A5FA), // Blue-400
    '住': Color(0xFF4ADE80), // Green-400
    '行': Color(0xFFC084FC), // Purple-400
    '育': Color(0xFF818CF8), // Indigo-400
    '樂': Color(0xFFF472B6), // Pink-400
    '其他': Color(0xFF94A3B8), // Slate-400
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final now = DateTime.now();
    DateTime? start;
    DateTime? end;

    if (widget.filter == '本月') {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 1);
    } else if (widget.filter == '本週') {
      final today = DateTime(now.year, now.month, now.day);
      start = today.subtract(Duration(days: today.weekday - 1));
      end = start.add(const Duration(days: 7));
    } else {
      // '全部' -> start/end = null
      start = null;
      end = null;
    }

    final list = await DBHelper.instance.getRecordsByCategoryAndRange(
      category: widget.category,
      start: start,
      end: end,
    );

    if (!mounted) return;
    setState(() {
      _records = list;
      _loading = false;
    });
  }

  int get _totalAmount => _records.fold<int>(0, (sum, r) => sum + r.amount);

  @override
  Widget build(BuildContext context) {
    final themeColor = _catColors[widget.category] ?? const Color(0xFF6366F1);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          '${widget.category} 支出明細',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: _slate900,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 3))
          : RefreshIndicator(
        onRefresh: _load,
        color: themeColor,
        displacement: 20,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          children: [
            _buildHeaderCard(themeColor),
            const SizedBox(height: 32),
            _buildSectionTitleWithIcon('歷史交易明細'),
            const SizedBox(height: 12),
            if (_records.isEmpty) _buildEmptyState() else ..._records.map((r) => _buildRecordCard(r, themeColor)),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Color color) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.12),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.filter,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Icon(Icons.auto_graph_rounded, color: color.withOpacity(0.3), size: 36),
            ],
          ),
          const SizedBox(height: 28),
          const Text(
            '累計支出總計',
            style: TextStyle(
              color: _slate500,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'NT\$ $_totalAmount',
            style: TextStyle(
              color: color,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _slate100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.receipt_long_rounded, size: 18, color: color.withOpacity(0.7)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '目前共記錄了 ${_records.length} 筆資料',
                    style: const TextStyle(
                      color: _slate600,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitleWithIcon(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _slate500,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: _slate700,
          ),
        ),
      ],
    );
  }

  Widget _buildRecordCard(Record r, Color color) {
    final d = DateTime.fromMillisecondsSinceEpoch(r.date);
    final titleText = (r.note != null && r.note!.trim().isNotEmpty) ? r.note!.trim() : widget.category;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              widget.category.substring(0, 1),
              style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ),
        ),
        title: Text(
          titleText,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: Color(0xFF1E293B),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              const Icon(Icons.access_time_rounded, size: 14, color: _slate400),
              const SizedBox(width: 4),
              Text(
                '${d.month}月${d.day}日',
                style: const TextStyle(
                  color: _slate400,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        trailing: Text(
          '-${r.amount}',
          style: const TextStyle(
            color: Color(0xFFEF4444), // Red-500
            fontWeight: FontWeight.w900,
            fontSize: 19,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.only(top: 60),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: const BoxDecoration(
                color: _slate100,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.analytics_outlined,
                size: 64,
                color: _slate200, // ✅ 不用 Colors.slate
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '尚無任何紀錄',
              style: TextStyle(
                color: _slate400,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '這段期間您還沒有這類的支出喔',
              style: TextStyle(
                color: _slate300,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
