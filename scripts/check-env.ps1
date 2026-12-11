# StudySpark Environment Check & Setup Script
$ErrorActionPreference = "Stop"

$FlutterBin = "C:\Users\adari\flutter\bin"
$K6Bin = "C:\Users\adari\tools\k6"
$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk"

$env:Path = "$FlutterBin;$K6Bin;$AndroidSdk\platform-tools;$AndroidSdk\cmdline-tools\latest\bin;" + $env:Path
$env:ANDROID_HOME = $AndroidSdk

Write-Host "=== StudySpark Environment Check ===" -ForegroundColor Cyan
foreach ($cmd in @("git", "flutter", "dart", "node", "npm", "k6", "psql", "adb", "java")) {
    $found = Get-Command $cmd -ErrorAction SilentlyContinue
    if ($found) {
        Write-Host "[OK] $cmd -> $($found.Source)" -ForegroundColor Green
    } else {
        Write-Host "[MISSING] $cmd" -ForegroundColor Yellow
    }
}
