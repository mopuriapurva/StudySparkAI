# Complete StudySpark Automated Test & Report Pipeline
$ErrorActionPreference = "Continue"
$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
$env:Path = "C:\Users\adari\flutter\bin;C:\Users\adari\tools\k6;$env:LOCALAPPDATA\Android\Sdk\platform-tools;" + $env:Path

Write-Host "1. Running Dart Backend Tests..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "studyspark_backend")
dart analyze
dart test
Pop-Location

Write-Host "2. Running Flutter Tests..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "studyspark_flutter")
flutter analyze
flutter test
Pop-Location

Write-Host "3. Running Backend REST API Tests..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "StudySparkTesting\BackendAPITesting")
npm test
Pop-Location

Write-Host "4. Running k6 Load Test (100 VUs / 1m)..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "StudySparkTesting\K6LoadTesting")
k6 run load-test.js
npm run report
Pop-Location

Write-Host "5. Running Selenium Web Tests..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "StudySparkTesting\SeleniumWebTesting")
npm test
Pop-Location

Write-Host "6. Running Appium Android Tests..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "StudySparkTesting\AppiumMobileTesting")
npm test
Pop-Location

Write-Host "7. Generating Master Excel & HTML Dashboard..." -ForegroundColor Cyan
Push-Location (Join-Path $Root "StudySparkTesting\MasterReports")
npm run generate
Pop-Location
