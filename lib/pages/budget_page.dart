// lib/pages/budget_page.dart
import 'package:flutter/material.dart';
import '../db_helper.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  final _totalCtrl = TextEditingController();
  final List<String> _cats = const ['食', '衣', '住', '行', '育', '樂'];
  final Map<String, TextEditingController> _catCtrls = {};

  bool _loading = true;
  late int _year;
  late int _month;

  final Map<String, Color> _catColors = {
    '食': Colors.orange,
    '衣': Colors.blue,
    '住': Colors.green,
    '行': Colors.purple,
    '育': Colors.indigo,
    '樂': Colors.pink,
  };

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;

    for (final c in _cats) {
      _catCtrls[c] = TextEditingController(text: '0');
    }
    _load();
  }

  @override
  void dispose() {
    _totalCtrl.dispose();
    for (final c in _cats) {
      _catCtrls[c]?.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    // 你 HomePage 已經在用這個
    final total = await DBHelper.instance.getTotalBudget(_year, _month);

    // 需要你 DBHelper 有這個方法（我可以幫你補）
    final catMap = await DBHelper.instance.getCategoryBudgets(_year, _month);

    if (!mounted) return;
    setState(() {
      _totalCtrl.text = (total ?? 0).toString();
      for (final c in _cats) {
        _catCtrls[c]!.text = (catMap[c] ?? 0).toString();
      }
      _loading = false;
    });
  }

  int _toInt(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _save() async {
    final total = _toInt(_totalCtrl);
    if (total < 0) return _toast('總預算不能小於 0');

    final Map<String, int> catBudgets = {};
    for (final c in _cats) {
      final v = _toInt(_catCtrls[c]!);
      if (v < 0) return _toast('分類預算不能小於 0');
      catBudgets[c] = v;
    }

    // 需要你 DBHelper 有這兩個方法（我可以幫你補）
    await DBHelper.instance.setTotalBudget(_year, _month, total);
    await DBHelper.instance.setCategoryBudgets(_year, _month, catBudgets);

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  void _reset() {
    _totalCtrl.text = '0';
    for (final c in _cats) {
      _catCtrls[c]!.text = '0';
    }
    setState(() {});
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = '$_year/${_month.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('預算設定', style: TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        actions: [
          TextButton(
            onPressed: _loading ? null : _reset,
            child: const Text('重設', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          _infoCard(monthLabel),
          const SizedBox(height: 16),

          // ✅ 這行是你之前會爆的：NT$ -> 用 raw string 解掉
          const Text(r'本月總預算（NT$）', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _moneyField(_totalCtrl, hint: '例如：20000'),
          const SizedBox(height: 18),

          const Text(r'分類預算（NT$）', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ..._cats.map((c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _catRow(c),
          )),

          const SizedBox(height: 18),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                elevation: 0,
              ),
              child: const Text('儲存', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String monthLabel) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.calendar_month_rounded, color: Colors.indigo),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('設定月份', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                Text(monthLabel, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _catRow(String c) {
    final color = _catColors[c] ?? Colors.blueGrey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blueGrey.shade50),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color.withOpacity(0.12),
            child: Text(c, style: TextStyle(color: color, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 10),
          Expanded(child: _moneyField(_catCtrls[c]!, hint: '0', dense: true)),
        ],
      ),
    );
  }

  Widget _moneyField(TextEditingController c, {required String hint, bool dense = false}) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        isDense: dense,
        contentPadding: dense
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}
