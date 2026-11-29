@echo off
rem Importe KAGE depuis la forge du jeu JS (après chaque `npm run sprites` dans le clone).
set GODOT=C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe
cd /d "%~dp0.."
"%GODOT%" --headless --path . --script res://tools/import_kage.gd -- images || exit /b 1
"%GODOT%" --headless --path . --import || exit /b 1
"%GODOT%" --headless --path . --script res://tools/import_kage.gd -- frames || exit /b 1
