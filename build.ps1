[CmdletBinding()]
param(
    [ValidatePattern('^[a-z][a-z0-9-]*$')]
    [string]$ModId = 'starter-command',
    [string]$BitwigRoot = (Join-Path $env:ProgramFiles 'Bitwig Studio'),
    [string]$PatchbayRoot,
    [string]$JdkRoot,
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Invoke-BuildTool([string]$Tool, [string[]]$Arguments) {
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Tool exited with $LASTEXITCODE." }
}

if (!$PatchbayRoot) {
    $launcher = Join-Path $env:LOCALAPPDATA 'PatchbayLauncher'
    $version = (Get-Content (Join-Path $launcher 'current.txt') -Raw).Trim()
    $PatchbayRoot = Join-Path $launcher "installs/BML-$version-windows"
}
if (!$JdkRoot) {
    $portable = Get-ChildItem (Join-Path $PSScriptRoot '.tools') -Directory -Filter 'jdk-25*' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($portable) { $JdkRoot = $portable.FullName } else { $JdkRoot = $env:JAVA_HOME }
}
if (!$JdkRoot -or !(Test-Path (Join-Path $JdkRoot 'bin/javac.exe'))) {
    throw 'A JDK is required. Pass -JdkRoot pointing to JDK 25 or set JAVA_HOME.'
}
$java = Join-Path $JdkRoot 'bin/java.exe'
$javac = Join-Path $JdkRoot 'bin/javac.exe'
$jar = Join-Path $JdkRoot 'bin/jar.exe'
$bitwigBin = Join-Path $BitwigRoot 'bin'
$bitwig = Join-Path $bitwigBin 'bitwig.jar'
$libs = Join-Path $bitwigBin 'libs.jar'
$kit = Join-Path $PatchbayRoot 'modkit/bml-modkit.jar'
$api = Join-Path $PatchbayRoot 'modkit/bml-api.jar'
foreach ($inputFile in $bitwig, $libs, $kit, $api) {
    if (!(Test-Path -LiteralPath $inputFile -PathType Leaf)) { throw "Missing build input: $inputFile" }
}

$mod = Join-Path $PSScriptRoot $ModId
$manifestPath = Join-Path $mod 'mod.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$config = Get-Content (Join-Path $mod 'build.json') -Raw | ConvertFrom-Json -AsHashtable
$version = $manifest.mod.version
if ($manifest.mod.id -cne $ModId -or $version -notmatch '^\d+\.\d+\.\d+(-dev\.\d+)?$') {
    throw 'The mod ID must match its folder and the version must be MAJOR.MINOR.PATCH or MAJOR.MINOR.PATCH-dev.N.'
}

$bitwigHash = (Get-FileHash -LiteralPath $bitwig).Hash
$knownBuilds = Get-ChildItem (Join-Path $PatchbayRoot 'maps') -Filter builds.json -Recurse -File |
    ForEach-Object { (Get-Content $_.FullName -Raw | ConvertFrom-Json).builds }
$matchingBuild = $knownBuilds | Where-Object {
    $_.bitwig_jar_sha256 -eq $bitwigHash -and
    $_.bitwig_version -eq $manifest.built_against.bitwig_version -and
    $_.platform -eq $manifest.built_against.platform -and
    $_.architecture -eq $manifest.built_against.architecture
} | Select-Object -First 1
if (!$matchingBuild) { throw 'The Bitwig JAR does not match built_against and a map in this Patchbay installation.' }

$dependencies = foreach ($entry in $config['classpath_mods']) {
    $id, $expectedVersion = $entry.Split('@', 2)
    if ($id -notmatch '^[a-z][a-z0-9-]*$' -or !$expectedVersion) { throw "Invalid dependency: $entry" }
    $dir = Join-Path $PatchbayRoot "mods/$id"
    $dependency = Get-Content (Join-Path $dir 'mod.json') -Raw | ConvertFrom-Json
    if ($dependency.mod.version -cne $expectedVersion) { throw "Expected $entry, found $($dependency.mod.version)." }
    $dependencyJar = Join-Path $dir 'helper.jar'
    if (!(Test-Path $dependencyJar)) { throw "Missing framework JAR: $dependencyJar" }
    $dependencyJar
}

$work = Join-Path $PSScriptRoot ('build/' + [guid]::NewGuid())
$classes = Join-Path $work 'classes'
$checkMods = Join-Path $work 'mods'
$payload = Join-Path $checkMods $ModId
$dist = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Force $classes, $payload, $dist | Out-Null

$compileJar = Join-Path $work 'bitwig-compile.jar'
Invoke-BuildTool $java @('-jar', $kit, 'compile-jar', $bitwig, $compileJar)
$src = Join-Path $mod 'src'
$sources = @(Get-ChildItem $src -Filter '*.java' -Recurse -File | ForEach-Object FullName)
if (!$sources.Count) { throw "No Java sources under $src." }
$classpath = (@($compileJar, $libs, $api) + @($dependencies)) -join ';'
Invoke-BuildTool $javac (@('--release', [string]$config['release'], '-proc:none', '-encoding', 'UTF-8', '-implicit:none', '-sourcepath', $src, '-cp', $classpath, '-d', $classes) + $sources)
$hooks = Join-Path $work 'hooks.json'
Invoke-BuildTool $java (@('-jar', $kit, 'finish', $classes, $hooks, $bitwig, $libs) + @($dependencies))
$finished = Get-Content -LiteralPath $hooks -Raw | ConvertFrom-Json -AsHashtable
foreach ($key in 'hooks','access','fields') {
    if ($finished[$key]) { throw 'This starter packs framework registrations. For direct Bitwig hooks or access changes, use the manifest generation workflow in the Patchbay SDK.' }
}

Get-ChildItem $src -Recurse -File | Where-Object Extension -ne '.java' | ForEach-Object {
    $dest = Join-Path $classes ([IO.Path]::GetRelativePath($src, $_.FullName))
    New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
    Copy-Item -LiteralPath $_.FullName -Destination $dest
}
$package = Join-Path $mod 'package'
if (Test-Path $package) {
    Get-ChildItem -LiteralPath $package -Force | ForEach-Object {
        if ($_.Name -in 'mod.json','helper.jar','README.md') { throw "Reserved package path: $($_.Name)" }
        Copy-Item -LiteralPath $_.FullName -Destination $payload -Recurse
    }
}
Copy-Item -LiteralPath $manifestPath, (Join-Path $mod 'README.md') -Destination $payload
Invoke-BuildTool $jar @('--create', '--file', (Join-Path $payload 'helper.jar'), '-C', $classes, '.')

if ($Check) {
    $pending = [Collections.Generic.Queue[string]]::new()
    foreach ($requirement in $manifest.requires) { $pending.Enqueue($requirement.id) }
    $seen = [Collections.Generic.HashSet[string]]::new()
    while ($pending.Count) {
        $id = $pending.Dequeue()
        if ($id -notmatch '^[a-z][a-z0-9-]*$' -or $id -eq $ModId) { throw "Invalid framework ID: $id" }
        if (!$seen.Add($id)) { continue }
        $framework = Join-Path $PatchbayRoot "mods/$id"
        $dependency = Get-Content (Join-Path $framework 'mod.json') -Raw | ConvertFrom-Json -AsHashtable
        Copy-Item -LiteralPath $framework -Destination $checkMods -Recurse
        foreach ($requirement in $dependency['requires']) { $pending.Enqueue($requirement.id) }
    }
    $loader = Join-Path $work 'loader'
    Copy-Item -LiteralPath (Join-Path $PatchbayRoot 'loader') -Destination $loader -Recurse
    Copy-Item -LiteralPath (Join-Path $PatchbayRoot 'maps') -Destination $work -Recurse
    Invoke-BuildTool $java @('-cp', (Join-Path $loader 'app/bml-control.jar'), 'dev.bitwigre.bml.JavaPreparer', '--loader-root', $loader, '--bitwig-bin', $bitwigBin, '--mods-root', $checkMods)
}

$archive = Join-Path $dist "$ModId-$version.zip"
Compress-Archive -LiteralPath $payload -DestinationPath $archive -Force
Write-Output "Built $archive"
