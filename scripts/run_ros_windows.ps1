param([int]$DomainId=79,[string]$RosPrefix="",[string]$RosOverlay="")
$ErrorActionPreference="Stop"
$ProgressPreference="SilentlyContinue"
Write-Output "Loading the ROS 2 environment."
. "$PSScriptRoot\environment.ps1" -DomainId $DomainId -RosPrefix $RosPrefix -RosOverlay $RosOverlay -SkipRosProbe
Write-Output "Starting the FrogExplorer ROS bridge."
& $RosPython -u -m frog_explorer.bridge
exit $LASTEXITCODE
