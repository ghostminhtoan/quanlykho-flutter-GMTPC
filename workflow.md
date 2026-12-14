# Workflow Chuẩn - Quản Lý Kho Flutter + Core Rust

Tài liệu quy tắc kỹ thuật, đóng gói và phát hành tự động cho dự án **Quản Lý Kho Flutter** (Windows Standalone EXE & Android Signed APK).

## 1. Quy tắc cốt lõi
- **Ngôn ngữ giao tiếp**: Luôn trả lời bằng **tiếng Việt**.
- **Kiến trúc**:
  - `lib/`: Giao diện Flutter (Light Theme chữ lớn dành cho người lớn tuổi, responsive Windows & Android).
  - `rust/`: Core Rust (`quan_ly_kho_core`) xử lý SQLite (`rusqlite` bundled), nghiệp vụ kho hàng, sổ thu chi, báo cáo.
- **Git**:
  - `user.name`: `GMTPC`
  - `user.email`: `ghostminhtoan@gmail.com`
  - Remote: `https://github.com/ghostminhtoan/quanlykho-flutter-GMTPC`
  - Chỉ push GitHub khi người dùng yêu cầu.

## 2. Quy trình Build (`build.bat`)
- Tự động dùng junction `C:\qlk_flutter` để tránh lỗi đường dẫn Unicode của MSBuild.
- Biên dịch Core Rust cho Windows (`quan_ly_kho_core.dll`) và Android (`arm64-v8a`, `x86_64` `.so`).
- Build `publish\QuanLyKho.Flutter.apk` (Signed APK).
- Build Windows Release và đóng gói thành 1 file duy nhất `publish\QuanLyKho.Flutter.exe` (Standalone SFX).

## 3. Quy trình Upload Beta (`upload beta.bat`)
- Upload lên GitHub Release tag `beta-flutter` (`https://github.com/ghostminhtoan/quanlykho-flutter-GMTPC/releases/tag/beta-flutter`), tự tạo release `"beta flutter"` nếu chưa có.
- Upload `publish\QuanLyKho.Flutter.exe` (full size) và `publish\QuanLyKho.Flutter.apk` qua Edge S3 (`uploads.github.com`).
- **Speed Guard**: Nếu trong 10 giây tốc độ upload `<= 7 Mbps` (`875,000 B/s`), tự động hủy và thử lại tối đa **20 lần**.
