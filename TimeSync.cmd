@echo off
setlocal

:: 偵測管理員權限
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [錯誤] 請按右鍵選擇「以系統管理員身分執行」！
    pause
    exit /b
)

echo ==================================================
echo   Windows 時間同步設定與檢查工具
echo ==================================================

:: 1. 檢查 Windows Time 服務狀態
echo [項目 1/4] 檢查 Windows Time 服務...
sc query W32Time | find "RUNNING" >nul
if %errorlevel% neq 0 (
    echo    - 服務未啟動，正在啟動服務並設定為自動啟動...
    sc config W32Time start= auto >nul
    net start W32Time >nul
) else (
    w32tm /resync
	if %errorLevel% neq 0 (
		echo    - 校時作動不正常，重新進行服務註冊
		net stop W32Time >nul 2>&1
		w32tm /unregister >nul 2>&1
		w32tm /register >nul 2>&1
		timeout /t 2 >nul
		net start W32Time >nul
	)

)

timeout /t 2

:: 2. 檢查 NTP 伺服器設定
echo [項目 2/4] 檢查 NTP 伺服器來源...
w32tm /config /manualpeerlist:"tock.stdtime.gov.tw,0x8 time.ncut.edu.tw,0x8" /syncfromflags:manual /reliable:yes /update >nul
w32tm /config /update >nul
echo    - 時間伺服器已指定為 time.ncut.edu.tw 與 tock.stdtime.gov.tw。

:: 3. 建立每日自動同步排程任務 (中午 12:30)
echo [項目 3/4] 設定每日中午 12:30 自動同步排程任務...
schtasks /create /tn "DailyTimeSync" /tr "cmd /c net start w32time & w32tm /resync /force" /sc daily /st 12:30:00 /rl HIGHEST /F >nul

if %errorlevel% equ 0 (
    echo    - [成功] 排程任務 DailyTimeSync 已建立。
) else (
    echo    - [失敗] 無法建立排程任務，請手動檢查。
)

:: 4. 執行立即同步
echo [項目 4/4] 正在執行強制時間同步...
w32tm /resync /force >nul 2>&1

if %errorlevel% equ 0 (
    echo    - [成功] 時間已成功同步。
) else (
    echo    - [失敗] 無法同步時間。
    echo      若仍失敗，請檢查該電腦是否安裝第三方防毒軟體
    echo      需手動在該防毒防火牆中放行 UDP 123。
)

echo.
echo ==================================================
echo   目前詳細狀態：
w32tm /query /status | findstr /I /C:"來源:" /C:"上次成功"
echo ==================================================

:END
echo.
echo 設定完成。
timeout 6