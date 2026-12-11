# Start StudySpark Dart Backend
$Root = Resolve-Path (Join-Path $PSScriptRoot "..")
$env:Path = "C:\Users\adari\flutter\bin;" + $env:Path
Push-Location (Join-Path $Root "studyspark_backend")
try {
    dart pub get
    dart run bin/server.dart
} finally {
    Pop-Location
}
