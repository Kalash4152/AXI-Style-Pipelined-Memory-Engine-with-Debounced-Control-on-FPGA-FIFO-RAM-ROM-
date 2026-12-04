param([string]$Vivado = 'vivado.bat', [string]$ImageDirectory = (Join-Path $PSScriptRoot 'programming'))
$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
$folder = Join-Path $PSScriptRoot "memory_live/$stamp"
New-Item -ItemType Directory -Path $folder | Out-Null
$impl = (Resolve-Path -LiteralPath $ImageDirectory).Path
Get-FileHash (Join-Path $impl 'fpga_top.bit'), (Join-Path $impl 'fpga_top.ltx') |
    Export-Csv -NoTypeInformation (Join-Path $folder 'local-build-hashes.csv')
Write-Host "Live capture folder $folder"
& $vivado -mode batch -nojournal -log "$folder/vivado.log" -source "$PSScriptRoot/memory_live.tcl" -tclargs $folder live $impl |
    Tee-Object -FilePath "$folder/console.txt"
if ($LASTEXITCODE) {throw "Vivado capture failed. See $folder/console.txt"}
& python "$PSScriptRoot/check_memory_live.py" $folder
if ($LASTEXITCODE) {throw "memory verification failed. Captures saved in $folder"}
Write-Host "Both memory board runs passed. Captures saved in $folder"

