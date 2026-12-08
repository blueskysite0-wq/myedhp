@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update_manifest.ps1"
if %ERRORLEVEL% NEQ 0 (
    echo エラーが発生しました。
    pause
    exit /b %ERRORLEVEL%
)
echo.
echo 完了しました！変更をGitHubへプッシュすると反映されます。
pause
