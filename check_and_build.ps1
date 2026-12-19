$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
function Invoke-FlutterStep([string[]]$Arguments) {
    & flutter @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Failed: flutter $Arguments" }
}
Invoke-FlutterStep @("--version")
Invoke-FlutterStep @("pub","get")
Invoke-FlutterStep @("analyze","--no-fatal-infos")
Invoke-FlutterStep @("test","--coverage")
$included = $false
$total = 0
$hit = 0
foreach ($line in Get-Content "coverage/lcov.info") {
    if ($line -like "SF:*") {
        $path = $line.Replace('\','/')
        $included = ($path -match '(^SF:|/)lib/(data|domain)/') -and ($path -notmatch '\.g\.dart$')
    }
    if ($included -and $line -match '^DA:\d+,(\d+)') {
        $total++
        if ([int]$Matches[1] -gt 0) { $hit++ }
    }
}
if ($total -gt 0) {
    Write-Host ("Data/domain line coverage (reported files): {0:P1} ({1}/{2})" -f ($hit / $total),$hit,$total)
}
Invoke-FlutterStep @("build","apk","--debug")
Write-Host "APK: $PSScriptRoot\build\app\outputs\flutter-apk\app-debug.apk"
