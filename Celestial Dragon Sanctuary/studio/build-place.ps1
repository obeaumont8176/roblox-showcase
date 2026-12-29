# Writes "Celestial Dragon Sanctuary.rbxlx": a brand-new baseplate holding the sanctuary mesh data and the scripts that build it.
$here = Split-Path -Parent $MyInvocation.MyCommand.Path; $root = Split-Path -Parent $here
$utf8 = New-Object Text.UTF8Encoding $false; $x = 0; $n = 0
$scripts = foreach ($s in 'Build', 'Anim', 'Film') {
    $code = [IO.File]::ReadAllText("$here\$s.luau").Replace(']]>', ']] >')
    "<Item class=`"ModuleScript`" referent=`"M$s`"><Properties><string name=`"Name`">$s</string><ProtectedString name=`"Source`"><![CDATA[$code]]></ProtectedString></Properties></Item>"
}
$data = foreach ($c in 'dragon', 'island') {
    $b = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$root\blender\out\$c.bin")); $kids = New-Object Text.StringBuilder
    for ($k = 0; $k * 190000 -lt $b.Length; $k++) {
        $n++; [void]$kids.Append("<Item class=`"StringValue`" referent=`"V$n`"><Properties><string name=`"Name`">$k</string><string name=`"Value`">$($b.Substring($k * 190000, [Math]::Min(190000, $b.Length - $k * 190000)))</string></Properties></Item>")
    }
    "<Item class=`"Folder`" referent=`"F$c`"><Properties><string name=`"Name`">$c</string></Properties>$kids</Item>"
}
$place = @"
<roblox version="4">
<Item class="Workspace" referent="W"><Properties><string name="Name">Workspace</string></Properties>
<Item class="Part" referent="B"><Properties><string name="Name">Baseplate</string><bool name="Anchored">true</bool><bool name="Locked">true</bool><CoordinateFrame name="CFrame"><X>0</X><Y>-8</Y><Z>0</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame><Vector3 name="size"><X>2048</X><Y>16</Y><Z>2048</Z></Vector3><Color3uint8 name="Color3uint8">4284442997</Color3uint8><token name="Material">256</token><token name="TopSurface">0</token><token name="BottomSurface">0</token></Properties>
<Item class="Texture" referent="BT"><Properties><string name="Name">Texture</string><token name="Face">1</token><Content name="Texture"><url>rbxassetid://6372755229</url></Content><Color3 name="Color3"><R>0</R><G>0</G><B>0</B></Color3><float name="Transparency">0.8</float><float name="StudsPerTileU">8</float><float name="StudsPerTileV">8</float></Properties></Item></Item>
</Item>
<Item class="Lighting" referent="L"><Properties><string name="Name">Lighting</string><float name="Brightness">2.6</float><token name="Technology">4</token><token name="LightingStyle">0</token><bool name="PrioritizeLightingQuality">true</bool><float name="ShadowSoftness">0.08</float><Color3 name="Ambient"><R>0.47</R><G>0.49</G><B>0.56</B></Color3><Color3 name="OutdoorAmbient"><R>0.47</R><G>0.49</G><B>0.56</B></Color3><string name="TimeOfDay">09:36:00</string><float name="EnvironmentDiffuseScale">1</float><float name="EnvironmentSpecularScale">1</float><float name="GeographicLatitude">-8</float><bool name="GlobalShadows">true</bool></Properties>
<Item class="Sky" referent="LS"><Properties><string name="Name">Sky</string><Content name="SkyboxBk"><url>rbxassetid://6444884337</url></Content><Content name="SkyboxDn"><url>rbxassetid://6444884785</url></Content><Content name="SkyboxFt"><url>rbxassetid://6444884337</url></Content><Content name="SkyboxLf"><url>rbxassetid://6444884337</url></Content><Content name="SkyboxRt"><url>rbxassetid://6444884337</url></Content><Content name="SkyboxUp"><url>rbxassetid://6412503613</url></Content></Properties></Item>
<Item class="Atmosphere" referent="LA"><Properties><string name="Name">Atmosphere</string><float name="Density">0.28</float><Color3 name="Color"><R>0.647</R><G>0.804</G><B>1</B></Color3><Color3 name="Decay"><R>0.373</R><G>0.588</G><B>0.922</B></Color3><float name="Offset">0.25</float></Properties></Item>
<Item class="BloomEffect" referent="LB"><Properties><string name="Name">Bloom</string><float name="Intensity">0.45</float><float name="Size">18</float><float name="Threshold">1.4</float></Properties></Item><Item class="ColorCorrectionEffect" referent="CC"><Properties><string name="Name">Colour</string><float name="Saturation">0.18</float><float name="Contrast">0.08</float></Properties></Item>
</Item>
<Item class="ReplicatedStorage" referent="SS"><Properties><string name="Name">ReplicatedStorage</string></Properties>
<Item class="Folder" referent="CD"><Properties><string name="Name">Sanctuary</string></Properties>$($scripts -join '')$($data -join '')</Item></Item>
</roblox>
"@
[void][xml]$place
[IO.File]::WriteAllText("$root\Celestial Dragon Sanctuary.rbxlx", $place, $utf8)
"built Celestial Dragon Sanctuary.rbxlx, $([Math]::Round((Get-Item "$root\Celestial Dragon Sanctuary.rbxlx").Length / 1MB, 1)) MB, $n data chunks"
