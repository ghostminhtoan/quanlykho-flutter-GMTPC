import 'package:flutter/material.dart';
import '../core/rust_bridge.dart';
import '../models/inventory_models.dart';
import '../theme/app_theme.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int _mode = 0; // 0: Hôm nay, 1: Tháng này, 2: Tất cả
  List<StockReportItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await RustBridge.instance.initDatabase();
    final now = DateTime.now();
    String prefix = '';
    if (_mode == 0) {
      prefix =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    } else if (_mode == 1) {
      prefix =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    }
    final list = RustBridge.instance.getStockReport(datePrefix: prefix);
    if (!mounted) return;
    setState(() => _items = list);
  }

  @override
  Widget build(BuildContext context) {
    int totalIn = 0;
    int totalOut = 0;
    for (final e in _items) {
      if (e.txType == 'IN') {
        totalIn += e.quantity;
      } else {
        totalOut += e.quantity;
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        title: const Text('BÁO CÁO NHẬP XUẤT KHO',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Wrap(
            spacing: 10,
            children: [
              ChoiceChip(
                label: const Text('Hôm nay', style: TextStyle(fontSize: 17)),
                selected: _mode == 0,
                onSelected: (_) {
                  _mode = 0;
                  _load();
                },
              ),
              ChoiceChip(
                label: const Text('Tháng này', style: TextStyle(fontSize: 17)),
                selected: _mode == 1,
                onSelected: (_) {
                  _mode = 1;
                  _load();
                },
              ),
              ChoiceChip(
                label: const Text('Tất cả', style: TextStyle(fontSize: 17)),
                selected: _mode == 2,
                onSelected: (_) {
                  _mode = 2;
                  _load();
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Card(
                  color: AppTheme.success,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text('TỔNG NHẬP',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('$totalIn',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  color: AppTheme.warning,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text('TỔNG XUẤT',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('$totalOut',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('Chưa có lịch sử nhập xuất trong kỳ này',
                    style: TextStyle(fontSize: 18)),
              ),
            ),
          ..._items.map((e) {
            final isIn = e.txType == 'IN';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Icon(
                  isIn ? Icons.login : Icons.logout,
                  size: 30,
                  color: isIn ? AppTheme.success : AppTheme.warning,
                ),
                title: Text('${e.productCode} • ${e.productName}',
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${e.createdAt}${e.note.isNotEmpty ? " • ${e.note}" : ""}',
                  style: const TextStyle(fontSize: 16),
                ),
                trailing: Text(
                  '${isIn ? "+" : "-"}${e.quantity} ${e.unit}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isIn ? AppTheme.success : AppTheme.warning,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
