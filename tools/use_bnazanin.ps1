# Switches the app font to "B Nazanin" (the font of the design), using the
# copy already installed on your Windows. Run from the project root.
$ErrorActionPreference = 'Stop'
if (-not (Test-Path '.\pubspec.yaml')) { throw 'Run this from the project root (where pubspec.yaml is).' }

$dirs = @("$env:WINDIR\Fonts", "$env:LOCALAPPDATA\Microsoft\Windows\Fonts")
$fonts = Get-ChildItem $dirs -Filter '*.ttf' -ErrorAction SilentlyContinue
$regular = $fonts | Where-Object { $_.BaseName -match '^B[ _-]?Nazanin$' } | Select-Object -First 1
$bold = $fonts | Where-Object { $_.BaseName -match '^B[ _-]?Nazanin[ _-]?(Bold|Bd)$' } | Select-Object -First 1
if (-not $regular -or -not $bold) {
    throw 'B Nazanin (regular + bold .ttf) was not found. Install it first, then run this again.'
}

Copy-Item $regular.FullName '.\assets\fonts\BNazanin.ttf' -Force
Copy-Item $bold.FullName '.\assets\fonts\BNazanin-Bold.ttf' -Force

$utf8 = New-Object System.Text.UTF8Encoding($false)
$pub = (Resolve-Path '.\pubspec.yaml').Path
$text = [IO.File]::ReadAllText($pub)
if ($text -notmatch 'family: BNazanin') {
    $text = $text.TrimEnd() + "`n    - family: BNazanin`n      fonts:`n        - asset: assets/fonts/BNazanin.ttf`n          weight: 400`n        - asset: assets/fonts/BNazanin-Bold.ttf`n          weight: 700`n"
    [IO.File]::WriteAllText($pub, $text, $utf8)
}
$theme = (Resolve-Path '.\lib\core\theme\app_theme.dart').Path
$code = [IO.File]::ReadAllText($theme) -replace "family = 'Vazirmatn'", "family = 'BNazanin'"
[IO.File]::WriteAllText($theme, $code, $utf8)
Write-Host '[ok] Font switched to B Nazanin. Now run: flutter pub get ; flutter run'
