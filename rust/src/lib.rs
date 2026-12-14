use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::sync::Mutex;

static DB_PATH: Mutex<Option<String>> = Mutex::new(None);

#[derive(Serialize)]
struct DashboardSummary {
    cash_balance: f64,
    total_products: i64,
    total_stock: i64,
    low_stock_count: i64,
    today_import: i64,
    today_export: i64,
}

#[derive(Serialize, Deserialize)]
struct ProductDto {
    id: i64,
    product_code: String,
    barcode: String,
    name: String,
    unit: String,
    import_price: f64,
    sell_price: f64,
    current_stock: i64,
    min_stock_alert: i64,
    last_import_at: String,
    last_export_at: String,
}

fn to_c_string(s: String) -> *mut c_char {
    CString::new(s).unwrap_or_else(|_| CString::new("").unwrap()).into_raw()
}

fn open_conn() -> Result<Connection, String> {
    let guard = DB_PATH.lock().map_err(|_| "Lock error".to_string())?;
    let path = guard.as_ref().ok_or_else(|| "DB chưa được khởi tạo".to_string())?;
    Connection::open(path).map_err(|e| e.to_string())
}

#[no_mangle]
pub extern "C" fn rust_ping() -> *mut c_char {
    to_c_string("Core Rust + SQLite sẵn sàng!".to_string())
}

#[no_mangle]
pub extern "C" fn rust_free_string(s: *mut c_char) {
    if s.is_null() {
        return;
    }
    unsafe {
        let _ = CString::from_raw(s);
    }
}

#[no_mangle]
pub extern "C" fn rust_init_db(db_path: *const c_char) -> i32 {
    if db_path.is_null() {
        return -1;
    }
    let c_str = unsafe { CStr::from_ptr(db_path) };
    let path_str = match c_str.to_str() {
        Ok(s) => s.to_string(),
        Err(_) => return -2,
    };

    match Connection::open(&path_str) {
        Ok(conn) => {
            let sql = "
                CREATE TABLE IF NOT EXISTS products (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    product_code TEXT NOT NULL UNIQUE,
                    barcode TEXT DEFAULT '',
                    name TEXT NOT NULL,
                    unit TEXT NOT NULL DEFAULT 'Cái',
                    import_price REAL NOT NULL DEFAULT 0,
                    sell_price REAL NOT NULL DEFAULT 0,
                    current_stock INTEGER NOT NULL DEFAULT 0,
                    min_stock_alert INTEGER NOT NULL DEFAULT 5,
                    last_import_at TEXT DEFAULT '',
                    last_export_at TEXT DEFAULT ''
                );
                CREATE TABLE IF NOT EXISTS stock_transactions (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    product_id INTEGER NOT NULL,
                    tx_type TEXT NOT NULL,
                    quantity INTEGER NOT NULL,
                    unit_price REAL NOT NULL DEFAULT 0,
                    note TEXT DEFAULT '',
                    created_at TEXT NOT NULL
                );
                CREATE TABLE IF NOT EXISTS cash_shifts (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    opened_at TEXT NOT NULL,
                    closed_at TEXT DEFAULT '',
                    opening_cash REAL NOT NULL DEFAULT 0,
                    closing_cash REAL NOT NULL DEFAULT 0,
                    is_open INTEGER NOT NULL DEFAULT 1,
                    note TEXT DEFAULT ''
                );
                CREATE TABLE IF NOT EXISTS cash_transactions (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    shift_id INTEGER DEFAULT 0,
                    tx_type TEXT NOT NULL,
                    amount REAL NOT NULL DEFAULT 0,
                    category TEXT DEFAULT '',
                    note TEXT DEFAULT '',
                    created_at TEXT NOT NULL
                );
            ";
            if conn.execute_batch(sql).is_err() {
                return -4;
            }
            if let Ok(mut guard) = DB_PATH.lock() {
                *guard = Some(path_str);
            }
            0
        }
        Err(_) => -3,
    }
}

#[no_mangle]
pub extern "C" fn rust_seed_sample_if_empty() -> i32 {
    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return -1,
    };
    let count: i64 = conn
        .query_row("SELECT COUNT(*) FROM products", [], |r| r.get(0))
        .unwrap_or(0);
    if count > 0 {
        return 0;
    }

    let samples = [
        ("SP001", "8938500123456", "Laptop Dell Latitude 5420", "Máy", 18500000.0, 26885000.0, 25, 5),
        ("SP002", "8938500234567", "Bàn phím cơ Akko 3087", "Chiếc", 1250000.0, 1500000.0, 27, 5),
        ("SP003", "8938500345678", "Chuột không dây Logitech M331", "Con", 320000.0, 409000.0, 6, 8),
        ("SP004", "8938500456789", "Màn hình Dell UltraSharp 24 inch", "Chiếc", 7900000.0, 8950000.0, 5, 5),
        ("SP005", "8938500567890", "Tai nghe Sony WH-CH520", "Hộp", 1190000.0, 1450000.0, 38, 5),
    ];

    for (code, bc, name, unit, imp, sell, stock, min_al) in samples {
        let _ = conn.execute(
            "INSERT INTO products (product_code, barcode, name, unit, import_price, sell_price, current_stock, min_stock_alert)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params![code, bc, name, unit, imp, sell, stock, min_al],
        );
    }
    1
}

#[no_mangle]
pub extern "C" fn rust_get_dashboard_summary(today_prefix: *const c_char) -> *mut c_char {
    let prefix = if today_prefix.is_null() {
        "".to_string()
    } else {
        unsafe { CStr::from_ptr(today_prefix) }
            .to_str()
            .unwrap_or("")
            .to_string()
    };

    let conn = match open_conn() {
        Ok(c) => c,
        Err(e) => return to_c_string(format!(r#"{{"error":"{}"}}"#, e)),
    };

    let total_products: i64 = conn
        .query_row("SELECT COUNT(*) FROM products", [], |r| r.get(0))
        .unwrap_or(0);
    let total_stock: i64 = conn
        .query_row("SELECT COALESCE(SUM(current_stock), 0) FROM products", [], |r| r.get(0))
        .unwrap_or(0);
    let low_stock_count: i64 = conn
        .query_row(
            "SELECT COUNT(*) FROM products WHERE current_stock > 0 AND current_stock <= min_stock_alert",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0);

    let like_pat = format!("{}%", prefix);
    let today_import: i64 = conn
        .query_row(
            "SELECT COALESCE(SUM(quantity), 0) FROM stock_transactions WHERE tx_type = 'IN' AND created_at LIKE ?1",
            params![like_pat],
            |r| r.get(0),
        )
        .unwrap_or(0);
    let today_export: i64 = conn
        .query_row(
            "SELECT COALESCE(SUM(quantity), 0) FROM stock_transactions WHERE tx_type = 'OUT' AND created_at LIKE ?1",
            params![like_pat],
            |r| r.get(0),
        )
        .unwrap_or(0);

    let cash_in: f64 = conn
        .query_row(
            "SELECT COALESCE(SUM(amount), 0) FROM cash_transactions WHERE tx_type = 'IN'",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0.0);
    let cash_out: f64 = conn
        .query_row(
            "SELECT COALESCE(SUM(amount), 0) FROM cash_transactions WHERE tx_type = 'OUT'",
            [],
            |r| r.get(0),
        )
        .unwrap_or(0.0);

    let summary = DashboardSummary {
        cash_balance: cash_in - cash_out,
        total_products,
        total_stock,
        low_stock_count,
        today_import,
        today_export,
    };

    to_c_string(serde_json::to_string(&summary).unwrap_or_else(|_| "{}".to_string()))
}

#[no_mangle]
pub extern "C" fn rust_get_products(search: *const c_char, filter: i32) -> *mut c_char {
    let q = if search.is_null() {
        "".to_string()
    } else {
        unsafe { CStr::from_ptr(search) }
            .to_str()
            .unwrap_or("")
            .trim()
            .to_lowercase()
    };

    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return to_c_string("[]".to_string()),
    };

    let mut stmt = match conn.prepare(
        "SELECT id, product_code, barcode, name, unit, import_price, sell_price, current_stock, min_stock_alert, last_import_at, last_export_at
         FROM products ORDER BY name ASC",
    ) {
        Ok(s) => s,
        Err(_) => return to_c_string("[]".to_string()),
    };

    let rows = stmt.query_map([], |row| {
        Ok(ProductDto {
            id: row.get(0)?,
            product_code: row.get(1)?,
            barcode: row.get(2)?,
            name: row.get(3)?,
            unit: row.get(4)?,
            import_price: row.get(5)?,
            sell_price: row.get(6)?,
            current_stock: row.get(7)?,
            min_stock_alert: row.get(8)?,
            last_import_at: row.get(9)?,
            last_export_at: row.get(10)?,
        })
    });

    let mut list = Vec::new();
    if let Ok(iter) = rows {
        for item in iter.flatten() {
            let match_filter = match filter {
                1 => item.current_stock > item.min_stock_alert,
                2 => item.current_stock > 0 && item.current_stock <= item.min_stock_alert,
                3 => item.current_stock <= 0,
                _ => true,
            };
            if !match_filter {
                continue;
            }
            if !q.is_empty() {
                let hit = item.product_code.to_lowercase().contains(&q)
                    || item.name.to_lowercase().contains(&q)
                    || item.barcode.to_lowercase().contains(&q);
                if !hit {
                    continue;
                }
            }
            list.push(item);
        }
    }

    to_c_string(serde_json::to_string(&list).unwrap_or_else(|_| "[]".to_string()))
}

#[no_mangle]
pub extern "C" fn rust_upsert_product(json_ptr: *const c_char) -> *mut c_char {
    if json_ptr.is_null() {
        return to_c_string("Dữ liệu trống".to_string());
    }
    let json_str = unsafe { CStr::from_ptr(json_ptr) }.to_str().unwrap_or("");
    let dto: ProductDto = match serde_json::from_str(json_str) {
        Ok(d) => d,
        Err(e) => return to_c_string(format!("Lỗi dữ liệu: {}", e)),
    };

    let conn = match open_conn() {
        Ok(c) => c,
        Err(e) => return to_c_string(e),
    };

    let res = if dto.id <= 0 {
        conn.execute(
            "INSERT INTO products (product_code, barcode, name, unit, import_price, sell_price, current_stock, min_stock_alert)
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)",
            params![
                dto.product_code.trim(),
                dto.barcode.trim(),
                dto.name.trim(),
                dto.unit.trim(),
                dto.import_price,
                dto.sell_price,
                dto.current_stock,
                dto.min_stock_alert
            ],
        )
    } else {
        conn.execute(
            "UPDATE products SET product_code=?1, barcode=?2, name=?3, unit=?4, import_price=?5, sell_price=?6, min_stock_alert=?7
             WHERE id=?8",
            params![
                dto.product_code.trim(),
                dto.barcode.trim(),
                dto.name.trim(),
                dto.unit.trim(),
                dto.import_price,
                dto.sell_price,
                dto.min_stock_alert,
                dto.id
            ],
        )
    };

    match res {
        Ok(_) => to_c_string("OK".to_string()),
        Err(e) => to_c_string(format!("Lỗi lưu sản phẩm: {}", e)),
    }
}

#[no_mangle]
pub extern "C" fn rust_stock_tx(
    product_id: i64,
    tx_type: *const c_char,
    quantity: i64,
    unit_price: f64,
    note: *const c_char,
    created_at: *const c_char,
) -> *mut c_char {
    if quantity <= 0 {
        return to_c_string("Số lượng phải lớn hơn 0".to_string());
    }
    let t_type = unsafe { CStr::from_ptr(tx_type) }.to_str().unwrap_or("IN");
    let note_str = if note.is_null() {
        ""
    } else {
        unsafe { CStr::from_ptr(note) }.to_str().unwrap_or("")
    };
    let time_str = unsafe { CStr::from_ptr(created_at) }.to_str().unwrap_or("");

    let conn = match open_conn() {
        Ok(c) => c,
        Err(e) => return to_c_string(e),
    };

    let current_stock: i64 = match conn.query_row(
        "SELECT current_stock FROM products WHERE id = ?1",
        params![product_id],
        |r| r.get(0),
    ) {
        Ok(s) => s,
        Err(_) => return to_c_string("Không tìm thấy sản phẩm".to_string()),
    };

    if t_type == "OUT" && quantity > current_stock {
        return to_c_string(format!(
            "Không thể xuất {} vì tồn kho chỉ còn {}",
            quantity, current_stock
        ));
    }

    let new_stock = if t_type == "IN" {
        current_stock + quantity
    } else {
        current_stock - quantity
    };

    let update_sql = if t_type == "IN" {
        "UPDATE products SET current_stock = ?1, last_import_at = ?2 WHERE id = ?3"
    } else {
        "UPDATE products SET current_stock = ?1, last_export_at = ?2 WHERE id = ?3"
    };

    if let Err(e) = conn.execute(update_sql, params![new_stock, time_str, product_id]) {
        return to_c_string(format!("Lỗi cập nhật kho: {}", e));
    }

    if let Err(e) = conn.execute(
        "INSERT INTO stock_transactions (product_id, tx_type, quantity, unit_price, note, created_at)
         VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
        params![product_id, t_type, quantity, unit_price, note_str, time_str],
    ) {
        return to_c_string(format!("Lỗi ghi lịch sử kho: {}", e));
    }

    to_c_string("OK".to_string())
}

#[no_mangle]
pub extern "C" fn rust_delete_product(product_id: i64) -> i32 {
    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return -1,
    };
    match conn.execute("DELETE FROM products WHERE id = ?1", params![product_id]) {
        Ok(_) => 0,
        Err(_) => -2,
    }
}

#[derive(Serialize)]
struct CashSummaryDto {
    total_in: f64,
    total_out: f64,
    diff: f64,
    cash_balance: f64,
    open_shift_id: i64,
    open_shift_time: String,
    opening_cash: f64,
}

#[derive(Serialize)]
struct CashTxDto {
    id: i64,
    shift_id: i64,
    tx_type: String,
    amount: f64,
    category: String,
    note: String,
    created_at: String,
}

#[derive(Serialize)]
struct StockReportDto {
    product_code: String,
    product_name: String,
    unit: String,
    tx_type: String,
    quantity: i64,
    unit_price: f64,
    note: String,
    created_at: String,
}

#[no_mangle]
pub extern "C" fn rust_get_cash_summary() -> *mut c_char {
    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return to_c_string("{}".to_string()),
    };

    let total_in: f64 = conn
        .query_row("SELECT COALESCE(SUM(amount), 0) FROM cash_transactions WHERE tx_type='IN'", [], |r| r.get(0))
        .unwrap_or(0.0);
    let total_out: f64 = conn
        .query_row("SELECT COALESCE(SUM(amount), 0) FROM cash_transactions WHERE tx_type='OUT'", [], |r| r.get(0))
        .unwrap_or(0.0);

    let shift_res: Result<(i64, String, f64), _> = conn.query_row(
        "SELECT id, opened_at, opening_cash FROM cash_shifts WHERE is_open = 1 ORDER BY id DESC LIMIT 1",
        [],
        |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)),
    );
    let (open_shift_id, open_shift_time, opening_cash) = shift_res.unwrap_or((0, "".to_string(), 0.0));

    let dto = CashSummaryDto {
        total_in,
        total_out,
        diff: total_in - total_out,
        cash_balance: opening_cash + (total_in - total_out),
        open_shift_id,
        open_shift_time,
        opening_cash,
    };
    to_c_string(serde_json::to_string(&dto).unwrap_or_else(|_| "{}".to_string()))
}

#[no_mangle]
pub extern "C" fn rust_get_cash_transactions(search: *const c_char, filter_type: i32) -> *mut c_char {
    let q = if search.is_null() {
        "".to_string()
    } else {
        unsafe { CStr::from_ptr(search) }.to_str().unwrap_or("").trim().to_lowercase()
    };

    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return to_c_string("[]".to_string()),
    };

    let mut stmt = match conn.prepare(
        "SELECT id, shift_id, tx_type, amount, category, note, created_at FROM cash_transactions ORDER BY id DESC",
    ) {
        Ok(s) => s,
        Err(_) => return to_c_string("[]".to_string()),
    };

    let rows = stmt.query_map([], |r| {
        Ok(CashTxDto {
            id: r.get(0)?,
            shift_id: r.get(1)?,
            tx_type: r.get(2)?,
            amount: r.get(3)?,
            category: r.get(4)?,
            note: r.get(5)?,
            created_at: r.get(6)?,
        })
    });

    let mut list = Vec::new();
    if let Ok(iter) = rows {
        for item in iter.flatten() {
            let match_type = match filter_type {
                1 => item.tx_type == "IN",
                2 => item.tx_type == "OUT",
                _ => true,
            };
            if !match_type {
                continue;
            }
            if !q.is_empty() {
                let hit = item.category.to_lowercase().contains(&q) || item.note.to_lowercase().contains(&q);
                if !hit {
                    continue;
                }
            }
            list.push(item);
        }
    }
    to_c_string(serde_json::to_string(&list).unwrap_or_else(|_| "[]".to_string()))
}

#[no_mangle]
pub extern "C" fn rust_add_cash_tx(
    tx_type: *const c_char,
    amount: f64,
    category: *const c_char,
    note: *const c_char,
    created_at: *const c_char,
) -> *mut c_char {
    if amount <= 0.0 {
        return to_c_string("Số tiền phải lớn hơn 0".to_string());
    }
    let t_type = unsafe { CStr::from_ptr(tx_type) }.to_str().unwrap_or("IN");
    let cat = unsafe { CStr::from_ptr(category) }.to_str().unwrap_or("");
    let n = unsafe { CStr::from_ptr(note) }.to_str().unwrap_or("");
    let c_at = unsafe { CStr::from_ptr(created_at) }.to_str().unwrap_or("");

    let conn = match open_conn() {
        Ok(c) => c,
        Err(e) => return to_c_string(e),
    };

    let shift_id: i64 = conn
        .query_row("SELECT id FROM cash_shifts WHERE is_open = 1 ORDER BY id DESC LIMIT 1", [], |r| r.get(0))
        .unwrap_or(0);

    match conn.execute(
        "INSERT INTO cash_transactions (shift_id, tx_type, amount, category, note, created_at) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
        params![shift_id, t_type, amount, cat, n, c_at],
    ) {
        Ok(_) => to_c_string("OK".to_string()),
        Err(e) => to_c_string(format!("Lỗi lưu thu chi: {}", e)),
    }
}

#[no_mangle]
pub extern "C" fn rust_delete_cash_tx(id: i64) -> i32 {
    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return -1,
    };
    match conn.execute("DELETE FROM cash_transactions WHERE id = ?1", params![id]) {
        Ok(_) => 0,
        Err(_) => -2,
    }
}

#[no_mangle]
pub extern "C" fn rust_open_shift(opening_cash: f64, opened_at: *const c_char) -> i32 {
    let t = unsafe { CStr::from_ptr(opened_at) }.to_str().unwrap_or("");
    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return -1,
    };
    let _ = conn.execute("UPDATE cash_shifts SET is_open = 0 WHERE is_open = 1", []);
    match conn.execute(
        "INSERT INTO cash_shifts (opened_at, opening_cash, is_open) VALUES (?1, ?2, 1)",
        params![t, opening_cash],
    ) {
        Ok(_) => 0,
        Err(_) => -2,
    }
}

#[no_mangle]
pub extern "C" fn rust_close_shift(shift_id: i64, closing_cash: f64, closed_at: *const c_char) -> i32 {
    let t = unsafe { CStr::from_ptr(closed_at) }.to_str().unwrap_or("");
    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return -1,
    };
    match conn.execute(
        "UPDATE cash_shifts SET is_open = 0, closing_cash = ?1, closed_at = ?2 WHERE id = ?3",
        params![closing_cash, t, shift_id],
    ) {
        Ok(_) => 0,
        Err(_) => -2,
    }
}

#[no_mangle]
pub extern "C" fn rust_get_stock_report(date_prefix: *const c_char) -> *mut c_char {
    let prefix = if date_prefix.is_null() {
        "".to_string()
    } else {
        unsafe { CStr::from_ptr(date_prefix) }.to_str().unwrap_or("").to_string()
    };
    let like_pat = format!("{}%", prefix);

    let conn = match open_conn() {
        Ok(c) => c,
        Err(_) => return to_c_string("[]".to_string()),
    };

    let mut stmt = match conn.prepare(
        "SELECT p.product_code, p.name, p.unit, t.tx_type, t.quantity, t.unit_price, t.note, t.created_at
         FROM stock_transactions t
         JOIN products p ON p.id = t.product_id
         WHERE t.created_at LIKE ?1
         ORDER BY t.id DESC",
    ) {
        Ok(s) => s,
        Err(_) => return to_c_string("[]".to_string()),
    };

    let rows = stmt.query_map(params![like_pat], |r| {
        Ok(StockReportDto {
            product_code: r.get(0)?,
            product_name: r.get(1)?,
            unit: r.get(2)?,
            tx_type: r.get(3)?,
            quantity: r.get(4)?,
            unit_price: r.get(5)?,
            note: r.get(6)?,
            created_at: r.get(7)?,
        })
    });

    let mut list = Vec::new();
    if let Ok(iter) = rows {
        for item in iter.flatten() {
            list.push(item);
        }
    }
    to_c_string(serde_json::to_string(&list).unwrap_or_else(|_| "[]".to_string()))
}
