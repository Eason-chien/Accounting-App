import 'package:flutter/material.dart';
import '../db_helper.dart';
import '../models/record.dart';
import 'edit_record_page.dart';
import 'budget_page.dart';
import 'stats_page.dart';
import 'monopoly_game_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<String> _modes = [ '日','月','年','全部'];
  int _modeIndex = 1;
  DateTime _focusDate = DateTime.now();

  bool _loading = true;
  List<Record> _records = [];
  int? _monthBudget;

  // ✅ 新增：分類預算 + 本月分類支出
  Map<String, int> _categoryBudgets = {};
  Map<String, int> _monthExpenseByCategory = {};

  // 篩選器：null = 全部，0 = 支出，1 = 收入
  int? _typeFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ✅ 本月支出（用於「月預算」比較合理）
  int get _monthExpense {
    final y = _focusDate.year;
    final m = _focusDate.month;
    return _records.where((r) {
      if (r.type != 0) return false;
      final d = DateTime.fromMillisecondsSinceEpoch(r.date);
      return d.year == y && d.month == m;
    }).fold(0, (s, r) => s + r.amount);
  }

  // ✅ 取得超支分類：entry.value = 超支金額 (spent - budget)
  List<MapEntry<String, int>> get _overBudgetCategories {
    final result = <MapEntry<String, int>>[];

    _categoryBudgets.forEach((cat, budget) {
      final spent = _monthExpenseByCategory[cat] ?? 0;
      if (budget > 0 && spent > budget) {
        result.add(MapEntry(cat, spent - budget));
      }
    });

    result.sort((a, b) => b.value.compareTo(a.value));
    return result;
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final data = await DBHelper.instance.getAllRecords();

    // ✅ 本月總預算
    final budget = await DBHelper.instance.getTotalBudget(
      _focusDate.year,
      _focusDate.month,
    );

    // ✅ 本月分類預算
    final catBudgets = await DBHelper.instance.getCategoryBudgets(
      _focusDate.year,
      _focusDate.month,
    );

    // ✅ 算本月支出依分類加總
    final y = _focusDate.year;
    final m = _focusDate.month;
    final Map<String, int> expenseByCat = {};
    for (final r in data) {
      if (r.type != 0) continue;
      final d = DateTime.fromMillisecondsSinceEpoch(r.date);
      if (d.year != y || d.month != m) continue;
      expenseByCat[r.category] = (expenseByCat[r.category] ?? 0) + r.amount;
    }

    if (!mounted) return;
    setState(() {
      _records = data;
      _monthBudget = budget;
      _categoryBudgets = catBudgets;
      _monthExpenseByCategory = expenseByCat;
      _loading = false;
    });
  }

  // 篩選與計算邏輯（用於清單顯示）
  bool _inRange(DateTime d) {
    final f = _focusDate;
    if (_modeIndex == 0) return d.year == f.year && d.month == f.month && d.day == f.day;
    if (_modeIndex == 1) return d.year == f.year && d.month == f.month;
    if (_modeIndex == 2) return d.year == f.year;
    return true;
  }

  List<Record> get _visibleRecords {
    final list = _records.where((r) {
      final d = DateTime.fromMillisecondsSinceEpoch(r.date);
      return _inRange(d) && (_typeFilter == null || r.type == _typeFilter);
    }).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int get _periodExpense => _records
      .where((r) => _inRange(DateTime.fromMillisecondsSinceEpoch(r.date)) && r.type == 0)
      .fold(0, (s, r) => s + r.amount);

  int get _periodIncome => _records
      .where((r) => _inRange(DateTime.fromMillisecondsSinceEpoch(r.date)) && r.type == 1)
      .fold(0, (s, r) => s + r.amount);

  int get _balance => _periodIncome - _periodExpense;

  double get _budgetProgress {
    if (_monthBudget == null || _monthBudget! <= 0) return 0;
    return (_monthExpense / _monthBudget!).clamp(0.0, 1.0);
  }

  void _changeDate(int offset) {
    setState(() {
      if (_modeIndex == 0) _focusDate = _focusDate.add(Duration(days: offset));
      else if (_modeIndex == 1) _focusDate = DateTime(_focusDate.year, _focusDate.month + offset, 1);
      else if (_modeIndex == 2) _focusDate = DateTime(_focusDate.year + offset, _focusDate.month, 1);
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: _buildAppBarTitle(),
        actions: [
          IconButton(onPressed: () => _changeDate(-1), icon: const Icon(Icons.chevron_left, color: Colors.black)),
          IconButton(onPressed: () => _changeDate(1), icon: const Icon(Icons.chevron_right, color: Colors.black)),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : Column(
        children: [
          _buildModeSelector(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildBudgetCard(),
                const SizedBox(height: 10),

                // ✅ 新增：超支分類卡（有超支才顯示）
                _buildOverBudgetCard(),
                const SizedBox(height: 20),

                _buildSummaryRow(),
                const SizedBox(height: 24),
                _buildListHeader(),
                const SizedBox(height: 12),
                _GroupedRecordList(records: _visibleRecords, onRefresh: _load),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildAppBarTitle() {
    String label = ['今日', '${_focusDate.year}/${_focusDate.month}', '${_focusDate.year}年', '全部'][_modeIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const Text('我的帳本', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 20)),
      ],
    );
  }

  Widget _buildModeSelector() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: List.generate(_modes.length, (i) {
            bool sel = _modeIndex == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _modeIndex = i;
                  _load();
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: sel ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)] : null,
                  ),
                  child: Center(
                    child: Text(
                      _modes[i],
                      style: TextStyle(
                        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                        color: sel ? Colors.black : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildBudgetCard() {
    final remaining = (_monthBudget ?? 0) - _monthExpense;
    return GestureDetector(
      onTap: () async {
        if (await Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetPage())) == true) {
          _load();
        }
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
        ),
        child: Row(
          children: [
            Stack(alignment: Alignment.center, children: [
              CircularProgressIndicator(
                value: _budgetProgress,
                strokeWidth: 6,
                backgroundColor: Colors.grey[100],
                color: Colors.indigo,
              ),
              Text('${(_budgetProgress * 100).toInt()}%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('月預算進度', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(
                    _monthBudget == null
                        ? '未設定預算'
                        : (remaining >= 0 ? '剩餘 NT\$ $remaining' : '已超支 NT\$ ${-remaining}'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  if (_monthBudget != null)
                    Text(
                      '本月支出 NT\$ $_monthExpense / 預算 NT\$ $_monthBudget',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  // ✅ 超支分類顯示
  Widget _buildOverBudgetCard() {
    final list = _overBudgetCategories;
    if (list.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFEE2E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '本月超支分類',
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE11D48)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: list.take(8).map((e) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFFDA4AF)),
                ),
                child: Text(
                  '${e.key} 超支 ${e.value}',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE11D48), fontSize: 12),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          const Text(
            '（依分類預算判定；只計本月支出）',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow() {
    return Row(
      children: [
        _summaryItem('支出', _periodExpense, Colors.redAccent, 0),
        const SizedBox(width: 16),
        _summaryItem('收入', _periodIncome, Colors.teal, 1),
      ],
    );
  }

  Widget _summaryItem(String label, int amount, Color color, int type) {
    bool isSel = _typeFilter == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _typeFilter = isSel ? null : type),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSel ? color : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isSel ? color : Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: isSel ? Colors.white70 : Colors.grey, fontSize: 12)),
              Text('\$$amount', style: TextStyle(color: isSel ? Colors.white : color, fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('交易明細', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text('結餘 \$$_balance', style: const TextStyle(color: Colors.grey, fontSize: 13)),
      ],
    );
  }

  Widget _buildFab() {
    return FloatingActionButton(
      backgroundColor: Colors.indigo,
      elevation: 4,
      onPressed: () async {
        if (await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditRecordPage())) == true) _load();
      },
      child: const Icon(Icons.add, color: Colors.white, size: 30),
    );
  }

  Widget _buildBottomBar() {
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: const Icon(Icons.insights),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatsPage())),
            ),
            const SizedBox(width: 40),
            IconButton(
              icon: const Icon(Icons.auto_awesome_rounded, color: Colors.amber),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonopolyGamePage())),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================
// 分組列表組件（含 Swipe 刪除 + 確認）
// ==========================
class _GroupedRecordList extends StatelessWidget {
  final List<Record> records;
  final VoidCallback onRefresh;
  const _GroupedRecordList({required this.records, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.only(top: 40),
          child: Text('無交易紀錄', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    // ✅ 依日期分組（用 yyyy-mm-dd 避免不同月份混在一起）
    final Map<String, List<Record>> grouped = {};
    for (var r in records) {
      final d = DateTime.fromMillisecondsSinceEpoch(r.date);
      final key = "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
      grouped.putIfAbsent(key, () => []).add(r);
    }

    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a)); // 新到舊

    return Column(
      children: keys.map((key) {
        final dayList = grouped[key]!..sort((a, b) => b.date.compareTo(a.date));
        final date = DateTime.fromMillisecondsSinceEpoch(dayList.first.date);
        final show = "${date.month}/${date.day}";

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text(
                show,
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey, fontSize: 12),
              ),
            ),
            ...dayList.map((r) => _recordTile(context, r)).toList(),
          ],
        );
      }).toList(),
    );
  }

  Widget _recordTile(BuildContext context, Record r) {
    final hasId = r.id != null;

    return Dismissible(
      key: ValueKey('rec_${r.id ?? r.date}'),
      direction: hasId ? DismissDirection.endToStart : DismissDirection.none,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.redAccent,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: hasId
          ? (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('確認刪除'),
            content: const Text('確定要刪除這筆紀錄嗎？'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('刪除', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
            false;
      }
          : null,
      onDismissed: hasId
          ? (_) async {
        await DBHelper.instance.deleteRecord(r.id!);
        onRefresh();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已刪除')));
      }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: ListTile(
          onTap: () async {
            if (await Navigator.push(context, MaterialPageRoute(builder: (_) => EditRecordPage(record: r))) == true) {
              onRefresh();
            }
          },
          leading: CircleAvatar(
            backgroundColor: Colors.grey[50],
            child: Text(r.category.isNotEmpty ? r.category.substring(0, 1) : '?'),
          ),
          title: Text(r.category, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: (r.note != null && r.note!.isNotEmpty) ? Text(r.note!, style: const TextStyle(fontSize: 12)) : null,
          trailing: Text(
            '${r.type == 0 ? "-" : "+"}${r.amount}',
            style: TextStyle(fontWeight: FontWeight.bold, color: r.type == 0 ? Colors.redAccent : Colors.teal),
          ),
        ),
      ),
    );
  }
}
