import 'dart:async';
import 'package:flutter/material.dart';
import '../core/rust_bridge.dart';
import '../models/inventory_models.dart';
import '../theme/app_theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  DashboardSummary _summary = DashboardSummary(
    cashBalance: 0,
    totalProducts: 0,
    totalStock: 0,
    lowStockCount: 0,
    todayImport: 0,
    todayExport: 0,
  );
  List<ProductModel> _products = [];
  String _search = '';
  int _filter = 0; // 0: Tất cả, 1: Còn hàng, 2: Sắp hết, 3: Hết hàng
  bool _lockEdit = false;
  String _clock = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateClock();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());
    _loadData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _updateClock() {
    final now = DateTime.now();
    final s =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    if (mounted) setState(() => _clock = s);
  }

  Future<void> _loadData() async {
    await RustBridge.instance.initDatabase();
    final sum = RustBridge.instance.getDashboardSummary();
    final list =
        RustBridge.instance.getProducts(search: _search, filter: _filter);
    if (!mounted) return;
    setState(() {
      _summary = sum;
      _products = list;
    });
  }

  Future<void> _showStockTxDialog(ProductModel p, String txType) async {
    final qtyCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();
    final isIn = txType == 'IN';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${isIn ? "NHẬP KHO" : "XUẤT KHO"}: ${p.name}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tồn hiện tại: ${p.currentStock} ${p.unit}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(labelText: 'Số lượng'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              style: const TextStyle(fontSize: 18),
              decoration: const InputDecoration(labelText: 'Ghi chú (không bắt buộc)'),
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
              backgroundColor: isIn ? AppTheme.success : AppTheme.warning,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isIn ? 'Xác nhận Nhập' : 'Xác nhận Xuất'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
    final res = RustBridge.instance.stockTransaction(
      productId: p.id,
      txType: txType,
      quantity: qty,
      unitPrice: isIn ? p.importPrice : p.sellPrice,
      note: noteCtrl.text.trim(),
    );

    if (!mounted) return;
    if (res == 'OK') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${isIn ? "Nhập" : "Xuất"} thành công $qty ${p.unit} ${p.name}',
            style: const TextStyle(fontSize: 18),
          ),
          backgroundColor: AppTheme.success,
        ),
      );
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

  Future<void> _showProductDialog([ProductModel? existing]) async {
    final codeCtrl = TextEditingController(text: existing?.productCode ?? '');
    final bcCtrl = TextEditingController(text: existing?.barcode ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'Cái');
    final impCtrl = TextEditingController(
        text: existing != null ? existing.importPrice.round().toString() : '0');
    final sellCtrl = TextEditingController(
        text: existing != null ? existing.sellPrice.round().toString() : '0');
    final stockCtrl = TextEditingController(
        text: existing != null ? existing.currentStock.toString() : '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null ? 'Thêm sản phẩm mới' : 'Sửa: ${existing.name}',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: codeCtrl,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(labelText: 'Mã SP (VD: SP006)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(labelText: 'Tên sản phẩm'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unitCtrl,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(labelText: 'Đơn vị tính'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: impCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(labelText: 'Giá nhập (đ)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sellCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(labelText: 'Giá bán (đ)'),
              ),
              if (existing == null) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: stockCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 18),
                  decoration: const InputDecoration(labelText: 'Tồn kho ban đầu'),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(fontSize: 18)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final model = ProductModel(
      id: existing?.id ?? 0,
      productCode: codeCtrl.text.trim(),
      barcode: bcCtrl.text.trim(),
      name: nameCtrl.text.trim(),
      unit: unitCtrl.text.trim().isEmpty ? 'Cái' : unitCtrl.text.trim(),
      importPrice: double.tryParse(impCtrl.text.trim()) ?? 0,
      sellPrice: double.tryParse(sellCtrl.text.trim()) ?? 0,
      currentStock: int.tryParse(stockCtrl.text.trim()) ?? 0,
      minStockAlert: existing?.minStockAlert ?? 5,
      lastImportAt: existing?.lastImportAt ?? '',
      lastExportAt: existing?.lastExportAt ?? '',
    );

    final res = RustBridge.instance.upsertProduct(model);
    if (!mounted) return;
    if (res == 'OK') {
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res, style: const TextStyle(fontSize: 18)), backgroundColor: AppTheme.danger),
      );
    }
  }

  Widget _buildKpiCard(String title, String value, Color color, IconData icon) {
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
          Row(
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('HỆ THỐNG QUẢN LÝ KHO HÀNG',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('SQLite Offline • $_clock',
                style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _lockEdit = !_lockEdit),
            icon: Icon(_lockEdit ? Icons.lock : Icons.lock_open,
                color: Colors.white),
            label: Text(
              _lockEdit ? 'Đang Khóa Sửa' : 'Khóa Sửa',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            GridView.count(
              crossAxisCount: isWide ? 6 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: isWide ? 1.6 : 2.1,
              children: [
                _buildKpiCard('QUỸ TIỀN MẶT', formatVnd(_summary.cashBalance),
                    const Color(0xFF0284C7), Icons.account_balance_wallet),
                _buildKpiCard('TỔNG MẶT HÀNG', '${_summary.totalProducts} SP',
                    const Color(0xFF0D9488), Icons.inventory_2),
                _buildKpiCard('TỔNG TỒN KHO', '${_summary.totalStock} cái',
                    const Color(0xFFEA580C), Icons.warehouse),
                _buildKpiCard('SẮP HẾT HÀNG', '${_summary.lowStockCount} SP',
                    const Color(0xFFDC2626), Icons.warning_amber),
                if (isWide)
                  _buildKpiCard('NHẬP HÔM NAY', '${_summary.todayImport} cái',
                      const Color(0xFF7C3AED), Icons.login),
                if (isWide)
                  _buildKpiCard('XUẤT HÔM NAY', '${_summary.todayExport} cái',
                      const Color(0xFFD97706), Icons.logout),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    style: const TextStyle(fontSize: 18),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search, size: 26),
                      hintText: 'Tìm theo Mã SP, Tên sản phẩm...',
                    ),
                    onChanged: (v) {
                      _search = v;
                      _loadData();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showProductDialog(),
                  icon: const Icon(Icons.add, size: 24),
                  label: const Text('THÊM MỚI'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tất cả', style: TextStyle(fontSize: 16)),
                  selected: _filter == 0,
                  onSelected: (_) {
                    _filter = 0;
                    _loadData();
                  },
                ),
                ChoiceChip(
                  label: const Text('Còn hàng', style: TextStyle(fontSize: 16)),
                  selected: _filter == 1,
                  onSelected: (_) {
                    _filter = 1;
                    _loadData();
                  },
                ),
                ChoiceChip(
                  label: const Text('Sắp hết', style: TextStyle(fontSize: 16)),
                  selected: _filter == 2,
                  onSelected: (_) {
                    _filter = 2;
                    _loadData();
                  },
                ),
                ChoiceChip(
                  label: const Text('Hết hàng', style: TextStyle(fontSize: 16)),
                  selected: _filter == 3,
                  onSelected: (_) {
                    _filter = 3;
                    _loadData();
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            ..._products.map((p) => _buildProductCard(p)),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(ProductModel p) {
    final statusColor = p.isOutOfStock
        ? AppTheme.danger
        : (p.isLowStock ? AppTheme.warning : AppTheme.success);
    final statusText = p.isOutOfStock
        ? 'HẾT HÀNG'
        : (p.isLowStock ? 'SẮP HẾT' : 'CÒN HÀNG');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(p.productCode,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$statusText (${p.currentStock} ${p.unit})',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(p.name,
                style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 20,
              runSpacing: 4,
              children: [
                Text('Giá nhập: ${formatVnd(p.importPrice)}',
                    style: const TextStyle(fontSize: 17)),
                Text('Giá bán: ${formatVnd(p.sellPrice)}',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                Text('Lãi: ${formatVnd(p.profit)}',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: p.profit >= 0 ? AppTheme.success : AppTheme.danger)),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.success,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showStockTxDialog(p, 'IN'),
                  icon: const Icon(Icons.download),
                  label: const Text('NHẬP'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.warning,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showStockTxDialog(p, 'OUT'),
                  icon: const Icon(Icons.upload),
                  label: const Text('XUẤT'),
                ),
                if (!_lockEdit) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(100, 52),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                    onPressed: () => _showProductDialog(p),
                    icon: const Icon(Icons.edit),
                    label: const Text('Sửa'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(100, 52),
                      foregroundColor: AppTheme.danger,
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                    onPressed: () {
                      RustBridge.instance.deleteProduct(p.id);
                      _loadData();
                    },
                    icon: const Icon(Icons.delete),
                    label: const Text('Xóa'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
