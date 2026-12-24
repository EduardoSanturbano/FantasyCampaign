# Rebuilds, renders and exports every casual outfit headless.
# Usage: powershell -File art\clothes\rebuild_all.ps1
$blender = "C:\Program Files\Blender Foundation\Blender 5.1\blender.exe"
$dir = $PSScriptRoot
$outfits = @(
    @('outfit_M1', 'M1_Worker'), @('outfit_M2', 'M2_Shepherd'), @('outfit_M3', 'M3_Veteran'), @('outfit_M4', 'M4_Pilgrim'), @('outfit_M5', 'M5_Woodcutter'),
    @('outfit_F1', 'F1_Miller'), @('outfit_F2', 'F2_Scout'), @('outfit_F3', 'F3_Brawler'), @('outfit_F4', 'F4_Healer'), @('outfit_F5', 'F5_Huntress')
)
foreach ($o in $outfits) {
    & $blender -b "$dir\casual_outfits.blend" --python "$dir\run_outfit.py" -- $o[0] $o[1] 2>&1 | Select-String "DONE|LIFTED|Traceback|Error"
    python "$dir\make_sheet.py" $o[1] | Out-Null
    & $blender -b "$dir\casual_outfits.blend" --python "$dir\export_outfit.py" -- $o[1] 2>&1 | Select-String "EXPORTED|Traceback"
}
