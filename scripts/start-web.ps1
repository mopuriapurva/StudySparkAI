# Build and Serve StudySpark Flutter Web
param([int]$Port = 8085)
$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
$env:Path = "C:\Users\adari\flutter\bin;" + $env:Path
Push-Location (Join-Path $Root "studyspark_flutter")
try {
    flutter build web
    Write-Host "Serving Flutter Web on http://localhost:$Port" -ForegroundColor Green
    npx --yes serve -s build/web -l $Port
} finally {
    Pop-Location
}
