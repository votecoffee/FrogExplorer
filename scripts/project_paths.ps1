$FrogRoot=Split-Path -Parent $PSScriptRoot
$FrogSettings=@{}
$SettingsPath=Join-Path $FrogRoot '.local\settings.json'
if (Test-Path -LiteralPath $SettingsPath) {
 $LoadedSettings=Get-Content -LiteralPath $SettingsPath -Raw | ConvertFrom-Json
 foreach ($SettingProperty in $LoadedSettings.PSObject.Properties) { $FrogSettings[$SettingProperty.Name]=$SettingProperty.Value }
}
function Resolve-FrogGodot {
 $Configured=$FrogSettings['godot']
 $Source=$SettingsPath
 if ($env:GODOT_BIN) {
  $Configured=$env:GODOT_BIN
  $Source='GODOT_BIN'
 }
 if ($Configured) {
  if (![IO.Path]::IsPathRooted($Configured)) { $Configured=Join-Path $FrogRoot $Configured }
  if (!(Test-Path -LiteralPath $Configured -PathType Leaf)) {
   throw "Godot executable not found at '$Configured' (configured by $Source). Update that path or run scripts/install_windows.ps1."
  }
  return (Get-Item -LiteralPath $Configured).FullName
 }
 $FromPath=Get-Command godot4,godot -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
 if ($FromPath) { return $FromPath.Source }
 throw 'Run scripts/install_windows.ps1 first, or set GODOT_BIN to your Godot 4.7+ executable.'
}
function Resolve-FrogRosWorkspace {
 param([string]$Workspace=$FrogSettings['ros_workspace'])
 if (!$Workspace) { $Workspace='ros2_ws' }
 if (![IO.Path]::IsPathRooted($Workspace)) { $Workspace=Join-Path $FrogRoot $Workspace }
 return [IO.Path]::GetFullPath($Workspace)
}
