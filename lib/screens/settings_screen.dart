import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../core/rust_bridge.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _statusMsg = '';

  Future<String> _getDbPath() async {
    final dir = await getApplicationSupportDirectory();
    return '${dir.path}${Platform.pathSeparator}quanlykho.db';
  }

  Future<void> _backupDatabase() async {
    try {
      final dbPath = await _getDbPath();
      final dbFile = File(dbPath);
      if (!await dbFile.exists()) {
        setState(() => _statusMsg = 'Chưa tìm thấy file dữ liệu để sao lưu.');
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final now = DateTime.now();
      final name =
          'quanlykho_backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}.db';
      final dest = '${dir.path}${Platform.pathSeparator}$name';
      await dbFile.copy(dest);
      setState(() => _statusMsg = 'Đã sao lưu thành công tại:\n$dest');
    } catch (e) {
      setState(() => _statusMsg = 'Lỗi sao lưu: $e');
    }
  }

  Future<void> _exportCsv() async {
    try {
      await RustBridge.instance.initDatabase();
      final products = RustBridge.instance.getProducts();
      final buf = StringBuffer();
      buf.writeln('Ma SP,Ma Vach,Ten San Pham,Don Vi,Gia Nhap,Gia Ban,Ton Kho');
      for (final p in products) {
        buf.writeln(
            '"${p.productCode}","${p.barcode}","${p.name}","${p.unit}",${p.importPrice.round()},${p.sellPrice.round()},${p.currentStock}');
      }
      final dir = await getApplicationDocumentsDirectory();
      final dest =
          '${dir.path}${Platform.pathSeparator}baocao_kho_${DateTime.now().millisecondsSinceEpoch}.csv';
      // Thêm UTF-8 BOM để Excel Windows đọc tiếng Việt không lỗi font
      final bytes = [0xEF, 0xBB, 0xBF, ...buf.toString().codeUnits];
      await File(dest).writeAsBytes(bytes);
      setState(() => _statusMsg = 'Đã xuất file Excel (CSV) tại:\n$dest');
    } catch (e) {
      setState(() => _statusMsg = 'Lỗi xuất file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        title: const Text('CÀI ĐẶT • SAO LƯU • XUẤT FILE',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const Icon(Icons.backup, size: 36, color: AppTheme.primary),
              title: const Text('Sao lưu dữ liệu (SQLite)',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              subtitle: const Text('Lưu bản dự phòng toàn bộ kho & thu chi',
                  style: TextStyle(fontSize: 16)),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: _backupDatabase,
                child: const Text('SAO LƯU'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const Icon(Icons.table_view, size: 36, color: AppTheme.success),
              title: const Text('Xuất danh sách kho ra Excel (CSV)',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              subtitle: const Text('Mở trực tiếp bằng Microsoft Excel',
                  style: TextStyle(fontSize: 16)),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.success,
                  foregroundColor: Colors.white,
                ),
                onPressed: _exportCsv,
                child: const Text('XUẤT FILE'),
              ),
            ),
          ),
          if (_statusMsg.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primary),
              ),
              child: Text(
                _statusMsg,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
