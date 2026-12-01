# Place, split, view and measure one reference hair.   .\study_ref.ps1 <asset id> <short tag>
param([string]$Id, [string]$Tag)
Set-Location $PSScriptRoot
$B = "C:\Program Files\Blender Foundation\Blender 5.1\blender.exe"
$obj = Get-ChildItem "$Id`_*.obj" | Select-Object -First 1
$env:HAIR_REF = $obj.FullName
$env:TAG = $Tag
$o = & $B -b --python ..\..\..\.claude\skills\roblox-anime-hair\kit\run_hair.py -- analyze_ref.py "REF_$Tag" study 2>&1
$o | Select-String "PARTS|Traceback|Error"
Set-Location out
$o = & $B -b "REF_$Tag.blend" --python ..\view_ref.py 2>&1
$o | Select-String "Traceback|Error"
$env:PARTS_JSON = "$($obj.BaseName)_parts.json"
$o = & $B -b "REF_$Tag.blend" --python ..\measure_ref.py 2>&1
$o | Select-String "^(MAIN|OFFSET|WIDTH|LOOSE|RIBBON)|Traceback|Error"
python -c "from PIL import Image; ims=[Image.open('$Tag`_'+n+'.png') for n in ('front','34','side','back')]; s=Image.new('RGB',(1600,1600)); [s.paste(im,((i%2)*800,(i//2)*800)) for i,im in enumerate(ims)]; s.save('$Tag`_views.png')"
Set-Location ..
