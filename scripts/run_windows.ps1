param([switch]$WithoutRos,[switch]$WithRos,[switch]$Editor,[switch]$Smoke,[switch]$TravelSmoke,[switch]$SizeSmoke,[switch]$RideSmoke,[string]$Place="",[switch]$HostLan,[string]$JoinLan="",[int]$LanPort=24970,[int]$DomainId=79,[string]$RosPrefix="",[switch]$ImportAssets)
$ErrorActionPreference="Stop"
. "$PSScriptRoot\project_paths.ps1"
if (!$env:FROG_SPEECH_PYTHON -and $FrogSettings["speech_python"]) { $env:FROG_SPEECH_PYTHON = $FrogSettings["speech_python"] }
if (!$env:FROG_SPEECH_MODEL -and $FrogSettings["speech_model"]) { $env:FROG_SPEECH_MODEL = $FrogSettings["speech_model"] }
if (!$env:FROG_SPEECH_OPENPRONOUNCE_MODEL -and $FrogSettings["speech_openpronounce_model"]) { $env:FROG_SPEECH_OPENPRONOUNCE_MODEL = $FrogSettings["speech_openpronounce_model"] }
$Godot=Resolve-FrogGodot
$EnginePython=(Get-Command python -ErrorAction Stop).Source
if ($WithRos -and $WithoutRos) { throw "Choose WithRos or WithoutRos." }
$UseRos=(!$WithoutRos -and !$JoinLan -and ($WithRos -or $FrogSettings['use_ros']))
$RequireRos=$UseRos -and $WithRos
$Bridge=$null
$RosLease=$null
$HaveRosLease=$false
New-Item -ItemType Directory -Path "$FrogRoot\state" -Force | Out-Null
if (!(Test-Path -LiteralPath $Godot)) { throw "Set GODOT_BIN to a Godot 4 executable." }
if ($HostLan -and $JoinLan) { throw "Choose HostLan or JoinLan." }
if (($HostLan -or $JoinLan) -and ($Smoke -or $SizeSmoke -or $TravelSmoke -or $RideSmoke)) { throw "Run acceptance checks without HostLan or JoinLan." }
if ($LanPort -lt 1024 -or $LanPort -gt 65535) { throw "LanPort must be 1024-65535." }
$RunSmoke=$Smoke -or $TravelSmoke -or $SizeSmoke -or $RideSmoke
if ($Place -and !$RunSmoke -and $Place -notmatch '^[a-z][a-z0-9_]{0,79}$') { throw "Use an installed place ID for -Place." }
$GamePath=Join-Path $FrogRoot 'game'
$RosOverlay=""
if ($FrogSettings['ros_workspace'] -and !$Editor) {
 $RosOverlay=Join-Path (Resolve-FrogRosWorkspace) 'install'
 $GamePath=Join-Path $RosOverlay 'share\frog_explorer\game'
 if (!(Test-Path -LiteralPath (Join-Path $GamePath 'project.godot') -PathType Leaf)) {
  throw "Build the configured ROS workspace before launching its installed game: $RosOverlay"
 }
 New-Item -ItemType Directory -Path (Join-Path (Split-Path -Parent $GamePath) 'state') -Force | Out-Null
}
$StatePath=Join-Path $FrogRoot 'state'
Write-Host "Checking FrogExplorer assets..."
$PrepareArgs=@($Godot,$GamePath,(Join-Path $StatePath 'import.log'))
if ($ImportAssets) { $PrepareArgs+='--import-assets' }
& $EnginePython "$PSScriptRoot\prepare_windows_game.py" @PrepareArgs
if ($LASTEXITCODE -ne 0) { throw "Game asset import failed. See $StatePath\import.log" }
try {
 if ($UseRos) {
  try {
   # Reserve the local bridge and game ports while the worker is still starting.
   $RosLease=[Threading.Mutex]::new($false,'Local\FrogExplorerRosPorts')
   try { $HaveRosLease=$RosLease.WaitOne(0) } catch [Threading.AbandonedMutexException] { $HaveRosLease=$true }
   if (!$HaveRosLease) { throw "Another FrogExplorer launcher is using ROS." }
   $Busy=Get-NetUDPEndpoint -LocalPort 17776,17777 -ErrorAction SilentlyContinue | Where-Object { $_.LocalAddress -in '127.0.0.1','0.0.0.0','::' } | Select-Object -First 1
   if ($Busy) {
    throw "FrogExplorer UDP port $($Busy.LocalPort) is already in use."
   }
   $BridgeOutput=Join-Path $StatePath 'bridge.log'
   $BridgeErrors=Join-Path $StatePath 'bridge_errors.log'
   $Worker=(Join-Path $PSScriptRoot 'run_ros_windows.ps1').Replace("'", "''")
   $PrefixArg=$RosPrefix.Replace("'", "''")
   $OverlayArg=$RosOverlay.Replace("'", "''")
   $Command="& '$Worker' -DomainId $DomainId -RosPrefix '$PrefixArg' -RosOverlay '$OverlayArg'"
   $Encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command))
   $Shell=(Get-Process -Id $PID).Path
   $Bridge=Start-Process -FilePath $Shell -ArgumentList @('-NoProfile','-NonInteractive','-ExecutionPolicy','Bypass','-EncodedCommand',$Encoded) -WorkingDirectory $FrogRoot -PassThru -WindowStyle Hidden -RedirectStandardOutput $BridgeOutput -RedirectStandardError $BridgeErrors
  } catch {
   if ($RequireRos) { throw }
   if ($HaveRosLease) { $RosLease.ReleaseMutex(); $HaveRosLease=$false }
   $UseRos=$false
   Write-Warning "Starting without ROS. $($_.Exception.Message)"
  }
  if ($RequireRos) {
   Write-Host "Waiting for the ROS bridge. See $BridgeOutput for progress."
   $Waiting=[Diagnostics.Stopwatch]::StartNew()
   do {
    if ($Bridge.HasExited) { throw "ROS bridge stopped during startup. See $BridgeErrors" }
    if ($Waiting.Elapsed.TotalMinutes -ge 15) { throw "ROS setup or bridge startup timed out. See $BridgeOutput and $BridgeErrors" }
    $Ready=Select-String -LiteralPath $BridgeErrors,$BridgeOutput -SimpleMatch 'FrogExplorer bridge ready' -Quiet
    if (!$Ready) { Start-Sleep -Milliseconds 200 }
   } until ($Ready)
  } elseif ($Bridge) {
   Write-Host "ROS is starting in the background. See $BridgeOutput for progress."
  }
 }
 $GameArgs=@('--path',$GamePath)
 $UserArgs=@()
 if ($Editor) { $GameArgs+=@('--editor') }
 if ($RunSmoke) {
  $CheckMode=if ($RideSmoke) { '--ride-smoke' } elseif ($SizeSmoke) { '--size-smoke' } elseif ($TravelSmoke) { '--travel-smoke' } else { '--smoke' }
  $GameArgs+=@('--headless');$UserArgs+=@($CheckMode,'--test-session')
  if ($RequireRos) { $UserArgs+=@('--require-ros') }
 }
 if ($Place -and !$RunSmoke) {
  $UserArgs+="--place=$Place"
 }
 if ($HostLan) { $UserArgs+="--host=$LanPort" }
 if ($JoinLan) { $UserArgs+=@("--join=$JoinLan",'--no-ros') }
 if (!$UseRos) { $UserArgs+='--no-ros' }
 if ($UserArgs.Count) { $GameArgs+=@('--')+$UserArgs }
 Write-Host "Starting FrogExplorer."
 $GameLog=Join-Path $StatePath 'game.log'
 & $EnginePython "$PSScriptRoot\wait_engine.py" --log $GameLog -- $Godot @GameArgs
 if ($LASTEXITCODE -ne 0) { throw "Game exited with an error. See $GameLog" }
} finally {
 try {
  if ($Bridge -and !$Bridge.HasExited) {
   # The worker can be in setup, running the bridge, or exiting on its own.
   Start-Process -FilePath "$env:SystemRoot\System32\taskkill.exe" -ArgumentList @('/PID',$Bridge.Id,'/T','/F') -Wait -WindowStyle Hidden
  }
 } finally {
  if ($HaveRosLease) { $RosLease.ReleaseMutex() }
  if ($RosLease) { $RosLease.Dispose() }
 }
}
