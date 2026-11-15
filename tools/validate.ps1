# Lightweight project checks.
#   powershell -ExecutionPolicy Bypass -File tools/validate.ps1
#   powershell -ExecutionPolicy Bypass -File tools/validate.ps1 -Build
param([switch]$Build)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$lua = $env:DEFOLD_LUAJIT
if (-not $lua) {
    $candidate = Get-ChildItem "$env:LOCALAPPDATA\Defold\unpack" -Recurse -Filter luajit-64.exe -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($candidate) { $lua = $candidate.FullName }
}
if (-not $lua) { throw "luajit-64.exe not found; set DEFOLD_LUAJIT" }

$bad = @()
$files = Get-ChildItem modules, data, gui, scenes, main, render, entities -Recurse -File -Include *.lua, *.script, *.gui_script, *.render_script
foreach ($f in $files) {
    $path = $f.FullName.Replace('\', '/')
    & $lua -e "local f,e=loadfile([[$path]]); if not f then io.stderr:write(tostring(e)..'\n'); os.exit(1) end"
    if ($LASTEXITCODE -ne 0) { $bad += $f.FullName }
}
if ($bad.Count -gt 0) {
    $bad | ForEach-Object { Write-Error "Lua syntax: $_" }
    exit 1
}
Write-Host "Lua syntax OK ($($files.Count) files)"

& $lua -e "package.path='./?.lua;'..package.path" tools/test_content.lua
if ($LASTEXITCODE -ne 0) { exit 1 }

& $lua -e "package.path='./?.lua;'..package.path" tools/test_combat.lua
if ($LASTEXITCODE -ne 0) { exit 1 }

& $lua -e "package.path='./?.lua;'..package.path" tools/test_i18n.lua
if ($LASTEXITCODE -ne 0) { exit 1 }

$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
if ($python) {
    & $python.Source tools/update_font_chars.py --check
    if ($LASTEXITCODE -ne 0) { throw "Font charset is missing localization glyphs; run: python tools/update_font_chars.py" }
} else {
    Write-Warning "python not found; skipping font charset check"
}

if ($Build) {
    $jar = $env:DEFOLD_JAR
    if (-not $jar) {
        $candidate = Get-ChildItem "D:\Programs\Defold\packages" -Filter "defold-*.jar" -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($candidate) { $jar = $candidate.FullName }
    }
    if (-not $jar) { throw "Defold editor jar not found; set DEFOLD_JAR" }
    $java = $env:DEFOLD_JAVA
    if (-not $java) {
        $candidateJava = Get-ChildItem "D:\Programs\Defold\packages" -Recurse -Filter "java.exe" -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($candidateJava) { $java = $candidateJava.FullName } else { $java = "java" }
    }
    & $java --enable-native-access=ALL-UNNAMED -Xmx2g -cp $jar com.dynamo.bob.Bob --root . --platform x86_64-win32 --variant debug --archive --output build/validate
    if ($LASTEXITCODE -ne 0) { throw "Bob build failed" }
    Write-Host "Bob build OK (build/validate)"
}
exit 0
