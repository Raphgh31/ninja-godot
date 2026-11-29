# Planches 3e (la matière) : pour chaque matière, A = le JS, puis B, C, D ; en GIF (3 s à 24 images/s).
#   végétation : de jour, le ninja court dans les herbes depuis x = 20 ;
#   brume      : le matin (la plus dense), ninja immobile devant la maison (x = 400) ;
#   rais       : de jour et le soir, ninja immobile (x = 400).
#   powershell -File tools\planche_3e.ps1 [dossier de travail]
param([string]$travail = "$env:TEMP\planche_3e")
$g = "C:\Users\Raphael\Desktop\Godot_v4.7.2-stable_win64.exe"
$p = Split-Path $PSScriptRoot
$o = Join-Path $p "docs\etape3e"
New-Item -ItemType Directory -Force $o | Out-Null
$cas = @(
	@{ nom = "vegetation"; opt = "--vegetation"; heure = "jour"; pilote = @("--demo", "--pilote-droite"); depart = 20 },
	@{ nom = "brume"; opt = "--brume"; heure = "matin"; pilote = @("--demo", "--pilote-immobile"); depart = 400 },
	@{ nom = "rais_jour"; opt = "--rais"; heure = "jour"; pilote = @("--demo", "--pilote-immobile"); depart = 400 },
	@{ nom = "rais_soir"; opt = "--rais"; heure = "soir"; pilote = @("--demo", "--pilote-immobile"); depart = 400 }
)
foreach ($c in $cas) {
	$etiq = @()
	foreach ($v in "A", "B", "C", "D") {
		$d = Join-Path $travail "$($c.nom)_$v"
		if (Test-Path $d) { Remove-Item -Recurse -Force $d }
		$pil = $c.pilote
		& $g --path $p -- --gif $d 72 @pil --depart $c.depart --heure $c.heure $c.opt $v | Out-Null
		$etiq += "$v=$d"
	}
	$etiq[0] = "A JS=" + (Join-Path $travail "$($c.nom)_A")
	node (Join-Path $p "tools\gif.mjs") (Join-Path $o "planche_3e_$($c.nom).gif") 1 2 - 4 @etiq
}
