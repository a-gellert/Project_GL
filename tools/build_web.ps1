# Build the release-ready HTML5 / Poki bundle.
#   powershell -ExecutionPolicy Bypass -File tools/build_web.ps1
#   powershell -ExecutionPolicy Bypass -File tools/build_web.ps1 -Debug -SkipTests
param(
    [switch]$Debug,
    [switch]$SkipTests,
    [switch]$NoZip
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$java = $env:DEFOLD_JAVA
if (-not $java) {
    $candidate = Get-ChildItem "D:\Programs\Defold\packages" -Recurse -Filter java.exe -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($candidate) { $java = $candidate.FullName } else { $java = "java" }
}

$jar = $env:DEFOLD_JAR
if (-not $jar) {
    $candidate = Get-ChildItem "D:\Programs\Defold\packages" -Filter "defold-*.jar" -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($candidate) { $jar = $candidate.FullName }
}
if (-not $jar) { throw "Defold editor jar not found; set DEFOLD_JAR" }

$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCmd) { $pythonCmd = Get-Command py -ErrorAction SilentlyContinue }
if (-not $pythonCmd) { throw "Python 3 not found on PATH" }
$python = $pythonCmd.Source

Write-Host "Syncing font glyphs with translations..."
& $python tools/update_font_chars.py
if ($LASTEXITCODE -ne 0) { throw "Font charset update failed" }

if (-not $SkipTests) {
    & powershell -ExecutionPolicy Bypass -File tools/validate.ps1
    if ($LASTEXITCODE -ne 0) { throw "Project checks failed" }
}

$variant = if ($Debug) { "debug" } else { "release" }
$bundle = Join-Path $root "dist\html5bundle"
$web = Join-Path $root "dist\web"
$archive = Join-Path $root "dist\scrap_pit_html5.zip"

Remove-Item -Recurse -Force $bundle -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force $web -ErrorAction SilentlyContinue
Remove-Item -Force $archive -ErrorAction SilentlyContinue

Write-Host "Building wasm-web ($variant)..."
$previous = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& $java --enable-native-access=ALL-UNNAMED -Xmx3g -cp $jar com.dynamo.bob.Bob `
    --root . --platform wasm-web --architectures wasm-web --variant $variant `
    --archive --output build/web-build --bundle-output $bundle --max-cpu-threads 6 `
    resolve build bundle 2>&1 | Out-Host
$code = $LASTEXITCODE
$ErrorActionPreference = $previous
if ($code -ne 0) { throw "Bob web build failed with exit code $code" }

& $python tools/make_web_bundle.py $bundle $web
if ($LASTEXITCODE -ne 0) { throw "Bundle assembly failed" }

if (-not $NoZip) {
    Compress-Archive -Path (Join-Path $web "*") -DestinationPath $archive -Force
    Write-Host "Poki upload archive: $archive"
}

Write-Host "HTML5 build ready: $web"
exit 0
