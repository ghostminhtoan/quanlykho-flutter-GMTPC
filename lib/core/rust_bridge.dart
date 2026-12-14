import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:path_provider/path_provider.dart';
import '../models/inventory_models.dart';

typedef _PingNative = Pointer<Utf8> Function();
typedef _PingDart = Pointer<Utf8> Function();

typedef _FreeStringNative = Void Function(Pointer<Utf8>);
typedef _FreeStringDart = void Function(Pointer<Utf8>);

typedef _InitDbNative = Int32 Function(Pointer<Utf8>);
typedef _InitDbDart = int Function(Pointer<Utf8>);

typedef _SeedNative = Int32 Function();
typedef _SeedDart = int Function();

typedef _GetSummaryNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _GetSummaryDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef _GetProductsNative = Pointer<Utf8> Function(Pointer<Utf8>, Int32);
typedef _GetProductsDart = Pointer<Utf8> Function(Pointer<Utf8>, int);

typedef _UpsertProductNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _UpsertProductDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef _StockTxNative = Pointer<Utf8> Function(
    Int64, Pointer<Utf8>, Int64, Double, Pointer<Utf8>, Pointer<Utf8>);
typedef _StockTxDart = Pointer<Utf8> Function(
    int, Pointer<Utf8>, int, double, Pointer<Utf8>, Pointer<Utf8>);

typedef _DeleteProductNative = Int32 Function(Int64);
typedef _DeleteProductDart = int Function(int);

typedef _GetCashSummaryNative = Pointer<Utf8> Function();
typedef _GetCashSummaryDart = Pointer<Utf8> Function();

typedef _GetCashTxNative = Pointer<Utf8> Function(Pointer<Utf8>, Int32);
typedef _GetCashTxDart = Pointer<Utf8> Function(Pointer<Utf8>, int);

typedef _AddCashTxNative = Pointer<Utf8> Function(
    Pointer<Utf8>, Double, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);
typedef _AddCashTxDart = Pointer<Utf8> Function(
    Pointer<Utf8>, double, Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);

typedef _DeleteCashTxNative = Int32 Function(Int64);
typedef _DeleteCashTxDart = int Function(int);

typedef _OpenShiftNative = Int32 Function(Double, Pointer<Utf8>);
typedef _OpenShiftDart = int Function(double, Pointer<Utf8>);

typedef _CloseShiftNative = Int32 Function(Int64, Double, Pointer<Utf8>);
typedef _CloseShiftDart = int Function(int, double, Pointer<Utf8>);

typedef _GetStockReportNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _GetStockReportDart = Pointer<Utf8> Function(Pointer<Utf8>);

class RustBridge {
  static final RustBridge instance = RustBridge._internal();
  late final DynamicLibrary _lib;
  late final _PingDart _ping;
  late final _FreeStringDart _freeString;
  late final _InitDbDart _initDb;
  late final _SeedDart _seedSample;
  late final _GetSummaryDart _getSummary;
  late final _GetProductsDart _getProducts;
  late final _UpsertProductDart _upsertProduct;
  late final _StockTxDart _stockTx;
  late final _DeleteProductDart _deleteProduct;
  late final _GetCashSummaryDart _getCashSummary;
  late final _GetCashTxDart _getCashTx;
  late final _AddCashTxDart _addCashTx;
  late final _DeleteCashTxDart _deleteCashTx;
  late final _OpenShiftDart _openShift;
  late final _CloseShiftDart _closeShift;
  late final _GetStockReportDart _getStockReport;

  bool _initialized = false;

  RustBridge._internal() {
    if (Platform.isWindows) {
      _lib = DynamicLibrary.open('quan_ly_kho_core.dll');
    } else if (Platform.isAndroid) {
      _lib = DynamicLibrary.open('libquan_ly_kho_core.so');
    } else {
      throw UnsupportedError('Nền tảng chưa được hỗ trợ');
    }

    _ping = _lib.lookupFunction<_PingNative, _PingDart>('rust_ping');
    _freeString =
        _lib.lookupFunction<_FreeStringNative, _FreeStringDart>('rust_free_string');
    _initDb = _lib.lookupFunction<_InitDbNative, _InitDbDart>('rust_init_db');
    _seedSample =
        _lib.lookupFunction<_SeedNative, _SeedDart>('rust_seed_sample_if_empty');
    _getSummary = _lib.lookupFunction<_GetSummaryNative, _GetSummaryDart>(
        'rust_get_dashboard_summary');
    _getProducts = _lib.lookupFunction<_GetProductsNative, _GetProductsDart>(
        'rust_get_products');
    _upsertProduct = _lib.lookupFunction<_UpsertProductNative, _UpsertProductDart>(
        'rust_upsert_product');
    _stockTx =
        _lib.lookupFunction<_StockTxNative, _StockTxDart>('rust_stock_tx');
    _deleteProduct = _lib.lookupFunction<_DeleteProductNative, _DeleteProductDart>(
        'rust_delete_product');
    _getCashSummary = _lib.lookupFunction<_GetCashSummaryNative, _GetCashSummaryDart>(
        'rust_get_cash_summary');
    _getCashTx = _lib.lookupFunction<_GetCashTxNative, _GetCashTxDart>(
        'rust_get_cash_transactions');
    _addCashTx = _lib.lookupFunction<_AddCashTxNative, _AddCashTxDart>(
        'rust_add_cash_tx');
    _deleteCashTx = _lib.lookupFunction<_DeleteCashTxNative, _DeleteCashTxDart>(
        'rust_delete_cash_tx');
    _openShift = _lib.lookupFunction<_OpenShiftNative, _OpenShiftDart>(
        'rust_open_shift');
    _closeShift = _lib.lookupFunction<_CloseShiftNative, _CloseShiftDart>(
        'rust_close_shift');
    _getStockReport = _lib.lookupFunction<_GetStockReportNative, _GetStockReportDart>(
        'rust_get_stock_report');
  }

  String _takeString(Pointer<Utf8> ptr) {
    final s = ptr.toDartString();
    _freeString(ptr);
    return s;
  }

  String ping() => _takeString(_ping());

  Future<int> initDatabase() async {
    if (_initialized) return 0;
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final dbPath = '${dir.path}${Platform.pathSeparator}quanlykho.db';
    final pathPtr = dbPath.toNativeUtf8();
    try {
      final res = _initDb(pathPtr);
      if (res == 0) {
        _initialized = true;
        _seedSample();
      }
      return res;
    } finally {
      calloc.free(pathPtr);
    }
  }

  DashboardSummary getDashboardSummary() {
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final ptr = today.toNativeUtf8();
    try {
      final raw = _takeString(_getSummary(ptr));
      return DashboardSummary.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } finally {
      calloc.free(ptr);
    }
  }

  List<ProductModel> getProducts({String search = '', int filter = 0}) {
    final ptr = search.toNativeUtf8();
    try {
      final raw = _takeString(_getProducts(ptr, filter));
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } finally {
      calloc.free(ptr);
    }
  }

  String upsertProduct(ProductModel product) {
    final ptr = jsonEncode(product.toJson()).toNativeUtf8();
    try {
      return _takeString(_upsertProduct(ptr));
    } finally {
      calloc.free(ptr);
    }
  }

  String stockTransaction({
    required int productId,
    required String txType,
    required int quantity,
    required double unitPrice,
    String note = '',
  }) {
    final now = DateTime.now();
    final timeStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    final tPtr = txType.toNativeUtf8();
    final nPtr = note.toNativeUtf8();
    final cPtr = timeStr.toNativeUtf8();
    try {
      return _takeString(
          _stockTx(productId, tPtr, quantity, unitPrice, nPtr, cPtr));
    } finally {
      calloc.free(tPtr);
      calloc.free(nPtr);
      calloc.free(cPtr);
    }
  }

  int deleteProduct(int productId) => _deleteProduct(productId);

  String _nowString() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  CashSummaryModel getCashSummary() {
    final raw = _takeString(_getCashSummary());
    return CashSummaryModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  List<CashTransactionModel> getCashTransactions({String search = '', int filterType = 0}) {
    final ptr = search.toNativeUtf8();
    try {
      final raw = _takeString(_getCashTx(ptr, filterType));
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => CashTransactionModel.fromJson(e as Map<String, dynamic>)).toList();
    } finally {
      calloc.free(ptr);
    }
  }

  String addCashTransaction({
    required String txType,
    required double amount,
    required String category,
    String note = '',
  }) {
    final tPtr = txType.toNativeUtf8();
    final cPtr = category.toNativeUtf8();
    final nPtr = note.toNativeUtf8();
    final timePtr = _nowString().toNativeUtf8();
    try {
      return _takeString(_addCashTx(tPtr, amount, cPtr, nPtr, timePtr));
    } finally {
      calloc.free(tPtr);
      calloc.free(cPtr);
      calloc.free(nPtr);
      calloc.free(timePtr);
    }
  }

  int deleteCashTransaction(int id) => _deleteCashTx(id);

  int openShift(double openingCash) {
    final ptr = _nowString().toNativeUtf8();
    try {
      return _openShift(openingCash, ptr);
    } finally {
      calloc.free(ptr);
    }
  }

  int closeShift(int shiftId, double closingCash) {
    final ptr = _nowString().toNativeUtf8();
    try {
      return _closeShift(shiftId, closingCash, ptr);
    } finally {
      calloc.free(ptr);
    }
  }

  List<StockReportItem> getStockReport({String datePrefix = ''}) {
    final ptr = datePrefix.toNativeUtf8();
    try {
      final raw = _takeString(_getStockReport(ptr));
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => StockReportItem.fromJson(e as Map<String, dynamic>)).toList();
    } finally {
      calloc.free(ptr);
    }
  }
}
