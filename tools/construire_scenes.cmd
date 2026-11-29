@echo off
rem Construit les scènes depuis les cartes exportées du jeu JS (node tools\export_cartes.mjs).
set GODOT=C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe
cd /d "%~dp0.."
"%GODOT%" --headless --path . --script res://tools/construire_scenes.gd -- images || exit /b 1
"%GODOT%" --headless --path . --import || exit /b 1
"%GODOT%" --headless --path . --script res://tools/construire_scenes.gd -- scenes || exit /b 1
