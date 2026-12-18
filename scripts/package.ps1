# Sources migrated from aktionkokain/coke at a6024aa3ae0d40a3a2aab140c2b371d133544695 (mods/, profiles/, dist/).
# Requires a sibling CokeRepo checkout and the i686-pc-windows-msvc Rust target.
# Run the catalog generator after packaging to refresh the distribution hashes.
param([string]$OutputDirectory = (Join-Path $PSScriptRoot '..\core'))
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'mods.ps1')
$names = Get-CokeNames
$root = Split-Path -Parent $PSScriptRoot
$proxy = (Resolve-Path (Join-Path $root '..\CokeRepo')).ProviderPath
$target = Join-Path $proxy 'target\mods'
$previous = $env:COKE_VALIDATE_PROFILES
Push-Location $proxy
try {
    $env:COKE_VALIDATE_PROFILES = Join-Path $root $names.profile_dir
    cargo test --locked profile::tests:: -- --ignored
    if ($LASTEXITCODE) { throw 'Profile validation failed' }
    foreach ($mod in Get-CokeMods) {
        $manifest = Join-Path $root "mods\$($mod.Name)\Cargo.toml"
        cargo build --locked --release --target i686-pc-windows-msvc --target-dir $target --manifest-path $manifest
        if ($LASTEXITCODE) { throw "Failed to build $manifest" }
    }
} finally {
    $env:COKE_VALIDATE_PROFILES = $previous
    Pop-Location
}

$work = Join-Path $target ("stage-" + [guid]::NewGuid().ToString("N"))
$dist = Join-Path $work 'release'
Add-Type -AssemblyName System.IO.Compression.FileSystem
New-Item -ItemType Directory -Path $dist -Force | Out-Null
try {
    function Assert-CokeZip {
        param([string]$Path, [string[]]$Expected)
        $zip = [IO.Compression.ZipFile]::OpenRead($Path)
        try {
            $actual = @($zip.Entries | Where-Object Name | ForEach-Object { $_.FullName.Replace('\', '/') })
            if ($actual.Count -ne $Expected.Count -or (Compare-Object $Expected $actual -CaseSensitive)) {
                throw "Unexpected contents in $Path"
            }
        } finally {
            $zip.Dispose()
        }
    }

    $modsOut = Join-Path $dist "mods"
    Copy-CokeMods -Destination $modsOut
    $expected = @(
        foreach ($mod in Get-CokeMods) {
            "$($mod.Stem).dll"
            if ($mod.Config) { $mod.Config }
            if ($mod.ShipConsent) { "$($names.consent_prefix)$($mod.Stem)$($names.consent_suffix)" }
        }
    )
    $modsZip = Join-Path $dist "coke-mods.zip"
    Compress-Archive -Path (Join-Path $modsOut "*") -DestinationPath $modsZip
    Assert-CokeZip $modsZip $expected

    # One zip for every profile folder. The folders sit at the zip root, so the
    # proxy's installer can drop them straight into profiles\.
    $profiles = Join-Path $root $names.profile_dir
    $staging = Join-Path $work "profiles"
    New-Item -ItemType Directory -Path $staging | Out-Null
    foreach ($file in Get-ChildItem -LiteralPath $profiles -Filter "*.ini" -File -Recurse) {
        $relative = $file.FullName.Substring($profiles.Length + 1)
        if ($relative -notmatch '[\\/]') { continue }
        $destination = Join-Path $staging $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $destination
    }

    $profilesZip = Join-Path $dist $names.profiles_zip
    Compress-Archive -Path (Join-Path $staging "*") -DestinationPath $profilesZip -Force
    Assert-CokeZip $profilesZip @(Get-ChildItem -LiteralPath $staging -File -Recurse | ForEach-Object {
        $_.FullName.Substring($staging.Length + 1).Replace('\', '/')
    })

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    Copy-Item -Path (Join-Path $dist '*') -Destination $OutputDirectory -Recurse -Force
} finally {
    $resolved = (Resolve-Path -LiteralPath $work).ProviderPath
    if ((Split-Path $resolved) -eq $target -and (Split-Path $resolved -Leaf) -match '^stage-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $resolved -Force -Recurse
    }
}
