# Writes the offline test place: the baseplate from the dragon project plus these scripts.
$here = Split-Path -Parent $MyInvocation.MyCommand.Path; $root = Split-Path -Parent $here
$src = [IO.File]::ReadAllText((Join-Path (Split-Path -Parent $root) 'Celestial Dragon Sanctuary\studio\build-place.ps1'))
$start = $src.IndexOf('<roblox version'); $end = $src.IndexOf('<Item class="Folder" referent="CD">')
$items = foreach ($s in 'Build', 'AnimationController', 'CameraPath') {
    $f = Join-Path $here "$s.luau"
    if (Test-Path $f) { '<Item class="ModuleScript" referent="M' + $s + '"><Properties><string name="Name">' + $s + '</string><ProtectedString name="Source"><![CDATA[' + [IO.File]::ReadAllText($f) + ']]></ProtectedString></Properties></Item>' }
}
$place = $src.Substring($start, $end - $start) + '<Item class="Folder" referent="CD"><Properties><string name="Name">Clockwork</string></Properties>' + ($items -join '') + '</Item></Item></roblox>'
[void][xml]$place
[IO.File]::WriteAllText((Join-Path $root 'Scripts only place.rbxlx'), $place, (New-Object Text.UTF8Encoding $false))

