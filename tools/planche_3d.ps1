# Planche 3d (particules) : A = effets du JS, B sobre, C vivant, D généreux ; de jour et de nuit, en GIF.
# Le ninja court, saute, dashe et sprinte (pilote automatique) : de jour depuis x = 400 (maison, cerisiers), de nuit
# depuis x = 1250 (jusqu'à la lanterne de sauvegarde) ; 4 s à 24 images/s.
#   powershell -File tools\planche_3d.ps1 [dossier de travail] [--particules-cpu]
param([string]$travail = "$env:TEMP\planche_3d", [string]$cpu = "")
$g = "C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe"
$p = Split-Path $PSScriptRoot
$o = Join-Path $p "docs\etape3d"
New-Item -ItemType Directory -Force $o | Out-Null
foreach ($h in "jour", "nuit") {
	foreach ($v in "A", "B", "C", "D") {
		$d = Join-Path $travail "${v}_$h"
		if (Test-Path $d) { Remove-Item -Recurse -Force $d }
		$extra = @()
		if ($cpu) { $extra += "--particules-cpu" }
		& $g --path $p -- --gif $d 96 --demo --pilote-droite --depart $(if ($h -eq "jour") { 400 } else { 1250 }) --heure $h --lanterne --particules $v @extra | Out-Null
	}
	node (Join-Path $p "tools\gif.mjs") (Join-Path $o "planche_3d_$h.gif") 1 2 - 4 "A JS=$travail\A_$h" "B SOBRE=$travail\B_$h" "C VIVANT=$travail\C_$h" "D GENEREUX=$travail\D_$h"
}
