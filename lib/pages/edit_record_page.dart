// lib/pages/edit_record_page.dart
import 'package:flutter/material.dart';
import '../db_helper.dart';
import '../models/record.dart';
import '../services/game_service.dart';

class EditRecordPage extends StatefulWidget {
  final Record? record;
  const EditRecordPage({super.key, this.record});

  @override
  State<EditRecordPage> createState() => _EditRecordPageState();
}

class _EditRecordPageState extends State<EditRecordPage> {
  // 0=支出, 1=收入
  int _type = 0;

  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _selectedCategory = '食';
  DateTime _selectedDate = DateTime.now();
  bool _isFixed = false;

  // 統一設計規範色碼
  static const Color _bg = Color(0xFFF8FAFC);
  static const Color _slate900 = Color(0xFF0F172A);
  static const Color _slate700 = Color(0xFF334155);
  static const Color _slate500 = Color(0xFF64748B);
  static const Color _slate400 = Color(0xFF94A3B8);
  static const Color _slate300 = Color(0xFFCBD5E1); // ✅ 修正：補上你有用到的 _slate300
  static const Color _slate100 = Color(0xFFF1F5F9);

  // 分類設定（icon + color）同步全 App 風格
  final Map<String, Map<String, dynamic>> _categoryConfigs = const {
    '食': {'icon': Icons.restaurant_rounded, 'color': Color(0xFFFB923C)},
    '衣': {'icon': Icons.checkroom_rounded, 'color': Color(0xFF60A5FA)},
    '住': {'icon': Icons.home_rounded, 'color': Color(0xFF4ADE80)},
    '行': {'icon': Icons.directions_car_rounded, 'color': Color(0xFFC084FC)},
    '育': {'icon': Icons.school_rounded, 'color': Color(0xFF818CF8)},
    '樂': {'icon': Icons.celebration_rounded, 'color': Color(0xFFF472B6)},
  };

  @override
  void initState() {
    super.initState();
    final r = widget.record;
    if (r != null) {
      _type = r.type;
      _amountController.text = r.amount.toString();
      _noteController.text = r.note ?? '';
      _selectedCategory = (r.type == 0) ? r.category : '食';
      _selectedDate = DateTime.fromMillisecondsSinceEpoch(r.date);
      _isFixed = r.isFixed;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 支出=Red, 收入=Teal
    final Color themeColor =
    _type == 0 ? const Color(0xFFEF4444) : const Color(0xFF14B8A6);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          widget.record == null ? '新增帳目' : '編輯帳目',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: _slate900,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // --- 頂部區域：金額與切換 ---
            _buildTopSection(themeColor),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_type == 0) ...[
                    _buildSubTitle('分類標籤'),
                    _buildCategoryGrid(),
                    const SizedBox(height: 24),
                    _buildSubTitle('支出循環'),
                    _buildFixedSwitch(themeColor),
                    const SizedBox(height: 24),
                  ],
                  _buildSubTitle('詳細內容'),
                  _buildInfoCard(themeColor),
                  const SizedBox(height: 40),
                  _buildSubmitButton(themeColor),
                  if (widget.record != null) ...[
                    const SizedBox(height: 16),
                    _buildDeleteButton(),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSection(Color themeColor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
      child: Column(
        children: [
          _buildTypeToggle(themeColor),
          const SizedBox(height: 32),
          _buildAmountInput(themeColor),
        ],
      ),
    );
  }

  Widget _buildTypeToggle(Color activeColor) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _slate100,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _toggleItem('支出', 0, activeColor),
          _toggleItem('收入', 1, activeColor),
        ],
      ),
    );
  }

  Widget _toggleItem(String label, int index, Color activeColor) {
    final isSelected = _type == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _type = index;
          if (_type == 1) {
            _selectedCategory = '食';
            _isFixed = false;
          }
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
              BoxShadow(
                color: activeColor.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )
            ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : _slate400,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountInput(Color color) {
    return TextField(
      controller: _amountController,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      autofocus: widget.record == null,
      style: TextStyle(
        fontSize: 56,
        fontWeight: FontWeight.w900,
        color: color,
        letterSpacing: -2,
      ),
      decoration: InputDecoration(
        hintText: '0',
        prefixIcon: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Icon(
            Icons.monetization_on_rounded,
            size: 32,
            color: color.withOpacity(0.4),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        border: InputBorder.none,
        hintStyle: TextStyle(color: color.withOpacity(0.1)),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)
        ],
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 20,
        alignment: WrapAlignment.start,
        children: _categoryConfigs.keys.map((cat) {
          final isSelected = _selectedCategory == cat;
          final config = _categoryConfigs[cat]!;
          final Color catColor = config['color'] as Color;

          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: SizedBox(
              width: 62,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected ? catColor : _slate100,
                      shape: BoxShape.circle,
                      boxShadow: isSelected
                          ? [
                        BoxShadow(
                          color: catColor.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ]
                          : null,
                    ),
                    child: Icon(
                      config['icon'] as IconData,
                      color: isSelected ? Colors.white : _slate400,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cat,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                      color: isSelected ? catColor : _slate500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInfoCard(Color themeColor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)
        ],
      ),
      child: Column(
        children: [
          ListTile(
            onTap: _selectDate,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: themeColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.calendar_today_rounded,
                size: 18,
                color: themeColor,
              ),
            ),
            title: const Text(
              '交易日期',
              style: TextStyle(
                color: _slate400,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '${_selectedDate.year} / ${_selectedDate.month} / ${_selectedDate.day}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: _slate700,
              ),
            ),
            trailing:
            const Icon(Icons.chevron_right_rounded, color: _slate300),
          ),
          const Divider(height: 1, indent: 70, color: _slate100),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: TextField(
              controller: _noteController,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _slate700,
              ),
              decoration: const InputDecoration(
                prefixIcon:
                Icon(Icons.notes_rounded, size: 22, color: _slate400),
                hintText: '想寫點備註嗎？',
                hintStyle: TextStyle(
                  color: _slate300,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFixedSwitch(Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15)
        ],
      ),
      child: SwitchListTile.adaptive(
        title: const Text(
          '固定週期帳目',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            color: _slate700,
          ),
        ),
        subtitle: const Text(
          '如房租、訂閱費用等',
          style: TextStyle(
            fontSize: 12,
            color: _slate400,
            fontWeight: FontWeight.w600,
          ),
        ),
        activeColor: color,
        value: _isFixed,
        onChanged: (v) => setState(() => _isFixed = v),
      ),
    );
  }

  Widget _buildSubmitButton(Color color) {
    return Container(
      width: double.infinity,
      height: 62,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: ElevatedButton(
        onPressed: _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 0,
        ),
        child: Text(
          widget.record == null ? '確認新增' : '儲存修改',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: TextButton.icon(
        onPressed: _delete,
        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
        label: const Text(
          '移除此筆紀錄',
          style: TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
        style: TextButton.styleFrom(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      ),
    );
  }

  Widget _buildSubTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: _slate700,
        ),
      ),
    );
  }

  // --- Actions ---

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: _type == 0
                ? const Color(0xFFEF4444)
                : const Color(0xFF14B8A6),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      _showMsg('請輸入正確金額');
      return;
    }

    final category = _type == 0 ? _selectedCategory : '收入';

    final record = Record(
      id: widget.record?.id,
      type: _type,
      amount: amount,
      category: category,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      date: _selectedDate.millisecondsSinceEpoch,
      isFixed: _type == 0 ? _isFixed : false,
    );

    if (widget.record == null) {
      await DBHelper.instance.insertRecord(record);
    } else {
      await DBHelper.instance.updateRecord(record);
    }

    await GameService.instance.onRecordSaved();
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    if (widget.record?.id == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('確定刪除？', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text(
          '紀錄刪除後將無法恢復，確定要繼續嗎？',
          style: TextStyle(fontWeight: FontWeight.w600, color: _slate500),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              '確認刪除',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok == true) {
      await DBHelper.instance.deleteRecord(widget.record!.id!);
      await GameService.instance.onRecordSaved();
      if (!mounted) return;
      Navigator.pop(context, true);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
