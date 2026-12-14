@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

title Quan Ly Kho Flutter - Build APK ^& Standalone EXE

echo ==========================================================
echo    QUAN LY KHO FLUTTER - MULTI-PLATFORM BUILD SYSTEM
echo    Target: Windows Standalone EXE + Android APK -^> publish\
echo ==========================================================
echo.

set "ROOT=%~dp0"
set "PUBLISH_DIR=%ROOT%publish"
set "WIN_RELEASE=%ROOT%build\windows\x64\runner\Release"
set "APK_OUT=%ROOT%build\app\outputs\flutter-apk\app-release.apk"
set "SFX_DIR=%ROOT%tools\sfx_launcher"

if not exist "C:\qlk_flutter" (
    mklink /J "C:\qlk_flutter" "%ROOT:~0,-1%" > nul
)

set "CMAKE_EXE=cmake"
where cmake >nul 2>nul
if errorlevel 1 (
    if exist "C:\Program Files\Microsoft Visual Studio\18\Insiders\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe" (
        set "CMAKE_EXE=C:\Program Files\Microsoft Visual Studio\18\Insiders\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
    )
)

if not exist "%PUBLISH_DIR%" mkdir "%PUBLISH_DIR%"

echo [1/5] Dang build Core Rust (Windows DLL ^& Android .so)...
pushd "%ROOT%rust"
call cargo build --release
if errorlevel 1 ( popd & exit /b 1 )
call cargo ndk -t arm64-v8a -t x86_64 -o ../android/app/src/main/jniLibs build --release
if errorlevel 1 ( popd & exit /b 1 )
popd

echo.
echo [2/5] Kiem tra ma nguon (flutter test)...
pushd "C:\qlk_flutter"
call flutter test
if errorlevel 1 ( popd & exit /b 1 )

echo.
echo [3/5] Dang build Android Release APK...
call flutter build apk --release
if errorlevel 1 ( popd & exit /b 1 )
if exist "%APK_OUT%" (
    copy /y "%APK_OUT%" "%PUBLISH_DIR%\QuanLyKho.Flutter.apk" > nul
    echo [OK] Da xuat APK: %PUBLISH_DIR%\QuanLyKho.Flutter.apk
) else (
    echo [LOI] Khong tim thay file APK!
    popd & exit /b 1
)

echo.
echo [4/5] Dang build Windows Release...
call flutter build windows --release
if errorlevel 1 ( popd & exit /b 1 )
popd

copy /y "%ROOT%rust\target\release\quan_ly_kho_core.dll" "%WIN_RELEASE%\" > nul

echo.
echo [5/5] Dang dong goi Windows Standalone Single-File EXE...
if exist "%SFX_DIR%\payload.zip" del /f /q "%SFX_DIR%\payload.zip"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Compress-Archive -Path '%WIN_RELEASE%\*' -DestinationPath '%SFX_DIR%\payload.zip' -CompressionLevel Optimal -Force"
if errorlevel 1 ( exit /b 1 )

if exist "%SFX_DIR%\build" rmdir /s /q "%SFX_DIR%\build"
"%CMAKE_EXE%" -S "%SFX_DIR%" -B "%SFX_DIR%\build"
if errorlevel 1 ( exit /b 1 )
"%CMAKE_EXE%" --build "%SFX_DIR%\build" --config Release
if errorlevel 1 ( exit /b 1 )

for %%f in ("%SFX_DIR%\build\Release\*.exe") do (
    copy /y "%%f" "%PUBLISH_DIR%\QuanLyKho.Flutter.exe" > nul
)
if exist "%PUBLISH_DIR%\QuanLyKho.Flutter.exe" (
    echo [OK] Da xuat Standalone EXE: %PUBLISH_DIR%\QuanLyKho.Flutter.exe
) else (
    echo [LOI] Khong tim thay file EXE sau khi dong goi!
    exit /b 1
)

if exist "%SFX_DIR%\payload.zip" del /f /q "%SFX_DIR%\payload.zip"
if exist "%SFX_DIR%\build" rmdir /s /q "%SFX_DIR%\build"

echo.
echo ==========================================================
echo    HOAN TAT BUILD
echo    - %PUBLISH_DIR%\QuanLyKho.Flutter.exe (Standalone)
echo    - %PUBLISH_DIR%\QuanLyKho.Flutter.apk (Android)
echo ==========================================================
