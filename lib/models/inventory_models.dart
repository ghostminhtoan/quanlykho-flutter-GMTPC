class DashboardSummary {
  final double cashBalance;
  final int totalProducts;
  final int totalStock;
  final int lowStockCount;
  final int todayImport;
  final int todayExport;

  DashboardSummary({
    required this.cashBalance,
    required this.totalProducts,
    required this.totalStock,
    required this.lowStockCount,
    required this.todayImport,
    required this.todayExport,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      cashBalance: (json['cash_balance'] as num?)?.toDouble() ?? 0,
      totalProducts: (json['total_products'] as num?)?.toInt() ?? 0,
      totalStock: (json['total_stock'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['low_stock_count'] as num?)?.toInt() ?? 0,
      todayImport: (json['today_import'] as num?)?.toInt() ?? 0,
      todayExport: (json['today_export'] as num?)?.toInt() ?? 0,
    );
  }
}

class ProductModel {
  final int id;
  final String productCode;
  final String barcode;
  final String name;
  final String unit;
  final double importPrice;
  final double sellPrice;
  final int currentStock;
  final int minStockAlert;
  final String lastImportAt;
  final String lastExportAt;

  ProductModel({
    required this.id,
    required this.productCode,
    required this.barcode,
    required this.name,
    required this.unit,
    required this.importPrice,
    required this.sellPrice,
    required this.currentStock,
    required this.minStockAlert,
    required this.lastImportAt,
    required this.lastExportAt,
  });

  double get profit => sellPrice - importPrice;

  bool get isOutOfStock => currentStock <= 0;
  bool get isLowStock => currentStock > 0 && currentStock <= minStockAlert;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productCode: json['product_code']?.toString() ?? '',
      barcode: json['barcode']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'Cái',
      importPrice: (json['import_price'] as num?)?.toDouble() ?? 0,
      sellPrice: (json['sell_price'] as num?)?.toDouble() ?? 0,
      currentStock: (json['current_stock'] as num?)?.toInt() ?? 0,
      minStockAlert: (json['min_stock_alert'] as num?)?.toInt() ?? 5,
      lastImportAt: json['last_import_at']?.toString() ?? '',
      lastExportAt: json['last_export_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'product_code': productCode,
        'barcode': barcode,
        'name': name,
        'unit': unit,
        'import_price': importPrice,
        'sell_price': sellPrice,
        'current_stock': currentStock,
        'min_stock_alert': minStockAlert,
        'last_import_at': lastImportAt,
        'last_export_at': lastExportAt,
      };
}

String formatVnd(num amount) {
  final isNeg = amount < 0;
  final absVal = amount.abs().round().toString();
  final buf = StringBuffer();
  for (int i = 0; i < absVal.length; i++) {
    if (i > 0 && (absVal.length - i) % 3 == 0) {
      buf.write('.');
    }
    buf.write(absVal[i]);
  }
  return '${isNeg ? '-' : ''}$buf đ';
}

class CashSummaryModel {
  final double totalIn;
  final double totalOut;
  final double diff;
  final double cashBalance;
  final int openShiftId;
  final String openShiftTime;
  final double openingCash;

  CashSummaryModel({
    required this.totalIn,
    required this.totalOut,
    required this.diff,
    required this.cashBalance,
    required this.openShiftId,
    required this.openShiftTime,
    required this.openingCash,
  });

  factory CashSummaryModel.fromJson(Map<String, dynamic> json) {
    return CashSummaryModel(
      totalIn: (json['total_in'] as num?)?.toDouble() ?? 0,
      totalOut: (json['total_out'] as num?)?.toDouble() ?? 0,
      diff: (json['diff'] as num?)?.toDouble() ?? 0,
      cashBalance: (json['cash_balance'] as num?)?.toDouble() ?? 0,
      openShiftId: (json['open_shift_id'] as num?)?.toInt() ?? 0,
      openShiftTime: json['open_shift_time']?.toString() ?? '',
      openingCash: (json['opening_cash'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CashTransactionModel {
  final int id;
  final int shiftId;
  final String txType;
  final double amount;
  final String category;
  final String note;
  final String createdAt;

  CashTransactionModel({
    required this.id,
    required this.shiftId,
    required this.txType,
    required this.amount,
    required this.category,
    required this.note,
    required this.createdAt,
  });

  factory CashTransactionModel.fromJson(Map<String, dynamic> json) {
    return CashTransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      shiftId: (json['shift_id'] as num?)?.toInt() ?? 0,
      txType: json['tx_type']?.toString() ?? 'IN',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      category: json['category']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class StockReportItem {
  final String productCode;
  final String productName;
  final String unit;
  final String txType;
  final int quantity;
  final double unitPrice;
  final String note;
  final String createdAt;

  StockReportItem({
    required this.productCode,
    required this.productName,
    required this.unit,
    required this.txType,
    required this.quantity,
    required this.unitPrice,
    required this.note,
    required this.createdAt,
  });

  factory StockReportItem.fromJson(Map<String, dynamic> json) {
    return StockReportItem(
      productCode: json['product_code']?.toString() ?? '',
      productName: json['product_name']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'Cái',
      txType: json['tx_type']?.toString() ?? 'IN',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      note: json['note']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}
