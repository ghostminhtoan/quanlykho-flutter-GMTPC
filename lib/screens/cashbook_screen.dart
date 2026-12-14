import 'package:flutter/material.dart';
import '../core/rust_bridge.dart';
import '../models/inventory_models.dart';
import '../theme/app_theme.dart';

class CashBookScreen extends StatefulWidget {
  const CashBookScreen({super.key});

  @override
  State<CashBookScreen> createState() => _CashBookScreenState();
}

class _CashBookScreenState extends State<CashBookScreen> {
  CashSummaryModel _summary = CashSummaryModel(
    totalIn: 0,
    totalOut: 0,
    diff: 0,
    cashBalance: 0,
    openShiftId: 0,
    openShiftTime: '',
    openingCash: 0,
  );
  List<CashTransactionModel> _items = [];
  String _search = '';
  int _filterType = 0; // 0: Tất cả, 1: Thu vào, 2: Chi ra

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await RustBridge.instance.initDatabase();
    final sum = RustBridge.instance.getCashSummary();
    final list = RustBridge.instance
        .getCashTransactions(search: _search, filterType: _filterType);
    if (!mounted) return;
    setState(() {
      _summary = sum;
      _items = list;
    });
  }

  Future<void> _showAddCashDialog(String txType) async {
    final amountCtrl = TextEditingController();
    final catCtrl = TextEditingController(
        text: txType == 'IN' ? 'Bán hàng / Thu nợ' : 'Nhập hàng / Chi phí');
    final noteCtrl = TextEditingController();
    final isIn = txType == 'IN';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isIn ? 'GHI THU (TIỀN VÀO)' : 'GHI CHI (TIỀN RA)',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(labelText: 'Số tiền (đ)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: catCtrl,
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(labelText: 'Hạng mục'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(fontSize: 18)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isIn ? AppTheme.success : AppTheme.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isIn ? 'Lưu Khoản Thu' : 'Lưu Khoản Chi'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final res = RustBridge.instance.addCashTransaction(
      txType: txType,
      amount: amount,
      category: catCtrl.text.trim(),
      note: noteCtrl.text.trim(),
    );

    if (!mounted) return;
    if (res == 'OK') {
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res, style: const TextStyle(fontSize: 18)),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  Future<void> _handleShift() async {
    if (_summary.openShiftId == 0) {
      final ctrl = TextEditingController(text: '0');
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('MỞ CA LÀM VIỆC MỚI',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            decoration: const InputDecoration(labelText: 'Tiền đầu ca (đ)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy', style: TextStyle(fontSize: 18)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Bắt Đầu Ca'),
            ),
          ],
        ),
      );
      if (ok == true) {
        RustBridge.instance.openShift(double.tryParse(ctrl.text.trim()) ?? 0);
        _loadData();
      }
    } else {
      RustBridge.instance
          .closeShift(_summary.openShiftId, _summary.cashBalance);
      _loadData();
    }
  }

  Widget _kpi(String title, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(val,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        title: const Text('SỔ THU CHI • DÒNG TIỀN',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            GridView.count(
              crossAxisCount: isWide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: isWide ? 1.9 : 2.1,
              children: [
                _kpi('TỔNG THU', '+${formatVnd(_summary.totalIn)}',
                    AppTheme.success),
                _kpi('TỔNG CHI', '-${formatVnd(_summary.totalOut)}',
                    AppTheme.danger),
                _kpi('CHÊNH LỆCH', formatVnd(_summary.diff),
                    const Color(0xFF1D4ED8)),
                _kpi('QUỸ TIỀN MẶT', formatVnd(_summary.cashBalance),
                    AppTheme.warning),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showAddCashDialog('IN'),
                  icon: const Icon(Icons.add_circle),
                  label: const Text('GHI THU (TIỀN VÀO)'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.danger,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showAddCashDialog('OUT'),
                  icon: const Icon(Icons.remove_circle),
                  label: const Text('GHI CHI (TIỀN RA)'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _summary.openShiftId == 0
                        ? const Color(0xFF0284C7)
                        : AppTheme.warning,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _handleShift,
                  icon: Icon(_summary.openShiftId == 0
                      ? Icons.play_arrow
                      : Icons.lock),
                  label: Text(_summary.openShiftId == 0
                      ? 'MỞ CA MỚI'
                      : 'CHỐT CA (${_summary.openShiftTime})'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 26),
                hintText: 'Tìm theo hạng mục, ghi chú...',
              ),
              onChanged: (v) {
                _search = v;
                _loadData();
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tất cả', style: TextStyle(fontSize: 16)),
                  selected: _filterType == 0,
                  onSelected: (_) {
                    _filterType = 0;
                    _loadData();
                  },
                ),
                ChoiceChip(
                  label: const Text('Thu vào', style: TextStyle(fontSize: 16)),
                  selected: _filterType == 1,
                  onSelected: (_) {
                    _filterType = 1;
                    _loadData();
                  },
                ),
                ChoiceChip(
                  label: const Text('Chi ra', style: TextStyle(fontSize: 16)),
                  selected: _filterType == 2,
                  onSelected: (_) {
                    _filterType = 2;
                    _loadData();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text('Chưa có giao dịch thu chi nào',
                      style: TextStyle(fontSize: 18)),
                ),
              ),
            ..._items.map((tx) {
              final isIn = tx.txType == 'IN';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor:
                        (isIn ? AppTheme.success : AppTheme.danger)
                            .withValues(alpha: 0.15),
                    child: Icon(
                      isIn ? Icons.arrow_downward : Icons.arrow_upward,
                      color: isIn ? AppTheme.success : AppTheme.danger,
                    ),
                  ),
                  title: Text(
                    tx.category.isEmpty ? (isIn ? 'Thu vào' : 'Chi ra') : tx.category,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${tx.createdAt}${tx.note.isNotEmpty ? " • ${tx.note}" : ""}',
                    style: const TextStyle(fontSize: 16),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${isIn ? "+" : "-"}${formatVnd(tx.amount)}',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: isIn ? AppTheme.success : AppTheme.danger,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: AppTheme.danger),
                        onPressed: () {
                          RustBridge.instance.deleteCashTransaction(tx.id);
                          _loadData();
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
