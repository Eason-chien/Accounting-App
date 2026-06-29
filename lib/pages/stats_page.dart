// lib/pages/stats_page.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../db_helper.dart';
import '../models/record.dart';
import 'category_detail_page.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _data = [];
  bool _loadingPie = true;
  List<_MonthlyExpense> _monthly = [];
  bool _loadingMonthly = true;

  int _currentMonthTotal = 0;
  double _currentMonthAvgPerDay = 0;
  String _filter = '全部';

  // 統一品牌配色
  final Map<String, Color> _categoryColors = {
    '食': const Color(0xFFFB923C), // Orange
    '衣': const Color(0xFF60A5FA), // Blue
    '住': const Color(0xFF4ADE80), // Green
    '行': const Color(0xFFC084FC), // Purple
    '育': const Color(0xFF818CF8), // Indigo
    '樂': const Color(0xFFF472B6), // Pink
    '其他': const Color(0xFF94A3B8), // Slate
    '收入': const Color(0xFF2DD4BF), // Teal
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPieData();
    _loadMonthlyData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- 資料載入邏輯 ---
  Future<void> _loadPieData() async {
    setState(() => _loadingPie = true);
    final now = DateTime.now();
    DateTime? start; DateTime? end;

    if (_filter == '本月') {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 1);
    } else if (_filter == '本週') {
      final today = DateTime(now.year, now.month, now.day);
      start = today.subtract(Duration(days: today.weekday - 1));
      end = start.add(const Duration(days: 7));
    }

    final result = await DBHelper.instance.getExpenseSummaryByCategory(start: start, end: end);
    if (!mounted) return;
    setState(() {
      _data = result;
      _loadingPie = false;
    });
  }

  Future<void> _loadMonthlyData() async {
    setState(() => _loadingMonthly = true);
    final records = await DBHelper.instance.getAllRecords();
    final expenses = records.where((r) => r.type == 0);
    final Map<String, int> monthMap = {};
    final now = DateTime.now();

    for (final r in expenses) {
      final d = DateTime.fromMillisecondsSinceEpoch(r.date);
      final keyMonth = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      monthMap[keyMonth] = (monthMap[keyMonth] ?? 0) + r.amount;
    }

    final keys = monthMap.keys.toList()..sort();
    final lastKeys = keys.length > 6 ? keys.sublist(keys.length - 6) : keys;
    final monthly = lastKeys.map((k) {
      final p = k.split('-');
      return _MonthlyExpense(label: '${int.parse(p[1])}月', year: int.parse(p[0]), month: int.parse(p[1]), total: monthMap[k] ?? 0);
    }).toList();

    final currentKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final currentTotal = monthMap[currentKey] ?? 0;

    if (!mounted) return;
    setState(() {
      _monthly = monthly;
      _currentMonthTotal = currentTotal;
      _currentMonthAvgPerDay = now.day <= 0 ? 0 : currentTotal / now.day;
      _loadingMonthly = false;
    });
  }

  double get _total => _data.fold(0.0, (s, e) => s + (e['total'] as num).toDouble());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('統計分析', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF6366F1),
          indicatorWeight: 4,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: const Color(0xFF6366F1),
          unselectedLabelColor: const Color(0xFF94A3B8),
          labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          tabs: const [Tab(text: '類別佔比'), Tab(text: '趨勢動態')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildPieTab(), _buildMonthlyTab()],
      ),
    );
  }

  // ----------------- 圓餅圖 Tab -----------------
  Widget _buildPieTab() {
    if (_loadingPie) return const Center(child: CircularProgressIndicator());
    if (_data.isEmpty) return _buildEmptyState(Icons.donut_large_rounded);

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildFilterHeader(),
        const SizedBox(height: 20),
        _buildDonutChartCard(),
        const SizedBox(height: 32),
        _buildSectionHeader('詳細支出分析'),
        const SizedBox(height: 12),
        ..._data.map((e) => _buildCategoryCard(e)),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildFilterHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('支出結構', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _filter,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF6366F1)),
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF6366F1), fontSize: 13),
              items: const ['全部', '本月', '本週'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _filter = v);
                  _loadPieData();
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDonutChartCard() {
    return Container(
      height: 280,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              centerSpaceRadius: 75,
              sectionsSpace: 8,
              startDegreeOffset: -90,
              sections: _data.map((e) {
                final v = (e['total'] as num).toDouble();
                final cat = (e['category'] as String?) ?? '其他';
                return PieChartSectionData(
                  value: v,
                  color: _categoryColors[cat] ?? const Color(0xFFCBD5E1),
                  title: '',
                  radius: 22,
                );
              }).toList(),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('總額支出', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1)),
              const SizedBox(height: 4),
              Text('\$${_total.toInt()}',
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: -1)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> e) {
    final c = (e['category'] as String?) ?? '其他';
    final amount = (e['total'] as num?) ?? 0;
    final percent = _total == 0 ? 0 : (amount / _total * 100);
    final color = _categoryColors[c] ?? Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10)],
      ),
      child: ListTile(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryDetailPage(category: c, filter: _filter))),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
          child: Icon(Icons.pie_chart_outline_rounded, color: color, size: 22),
        ),
        title: Text(c, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1E293B), fontSize: 16)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent / 100,
              backgroundColor: const Color(0xFFF1F5F9),
              color: color,
              minHeight: 6,
            ),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('\$${amount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF0F172A))),
            Text('${percent.toStringAsFixed(1)}%', style: const TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // ----------------- 趨勢長條圖 Tab -----------------
  Widget _buildMonthlyTab() {
    if (_loadingMonthly) return const Center(child: CircularProgressIndicator());
    if (_monthly.isEmpty) return _buildEmptyState(Icons.bar_chart_rounded);

    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildSummaryGradientCard(),
        const SizedBox(height: 32),
        _buildSectionHeader('近半年支出波動'),
        const SizedBox(height: 20),
        _buildBarChartCard(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildSummaryGradientCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: const Color(0xFF4F46E5).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('本月總累計支出', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          Text('\$$_currentMonthTotal',
              style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: -1)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text('平均每日支出 \$${_currentMonthAvgPerDay.toInt()}',
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChartCard() {
    final maxValue = _monthly.map((e) => e.total).reduce((a, b) => a > b ? a : b).toDouble();

    return Container(
      height: 320,
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20)],
      ),
      child: BarChart(
        BarChartData(
          maxY: maxValue * 1.3,
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: const Color(0xFFF1F5F9), strokeWidth: 1.5)),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i >= 0 && i < _monthly.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_monthly[i].label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w900)),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
          ),
          barGroups: _monthly.asMap().entries.map((e) {
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: e.value.total.toDouble(),
                  gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)], begin: Alignment.bottomCenter, end: Alignment.topCenter),
                  width: 20,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                )
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(width: 5, height: 18, decoration: BoxDecoration(color: const Color(0xFF6366F1), borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF334155))),
      ],
    );
  }

  Widget _buildEmptyState(IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: const Color(0xFFE2E8F0)),
          const SizedBox(height: 16),
          const Text('尚無足夠的記帳資料', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _MonthlyExpense {
  final String label;
  final int year;
  final int month;
  final int total;
  _MonthlyExpense({required this.label, required this.year, required this.month, required this.total});
}