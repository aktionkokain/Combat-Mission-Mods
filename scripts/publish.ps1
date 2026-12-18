param([Parameter(Mandatory)][string]$Tag,[switch]$VerifyOnly)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
Set-Location $root
$repo='aktionkokain/Combat-Mission-Mods'
if($Tag -notmatch '^v\d+\.\d+\.\d+$'){throw 'Expected vX.Y.Z'}
$inputs=@(Get-ChildItem core -File | Where-Object Name -in @('SHA256SUMS.txt','catalog.json','coke-mods.zip','PROFILES.zip'))
if($inputs.Count -ne 4){throw 'Rebuild core first'}
foreach($line in Get-Content core/SHA256SUMS.txt){
    $digest,$name=$line -split '  '
    if((Get-FileHash -LiteralPath (Join-Path core $name)).Hash -ne $digest){throw "Check index: $name"}
}
New-Item -ItemType Directory -Force assets | Out-Null
foreach($m in Get-Content core/catalog.json -Raw | ConvertFrom-Json){
    if($m.kind -eq 'native' -or $m.id -eq 'combat-mission-aio'){continue}
    $name=if($m.asset){$m.asset}else{$m.entry}
    if($name -notmatch '^[\w.-]+\.zip$'){throw 'Invalid asset name'}
    $file=Join-Path assets $name
    if(!(Test-Path -LiteralPath $file) -and $m.repository -in @('trainJapan/CMx1-REDUX','acssoftware/cmbs-roguelike')){
        Invoke-WebRequest "https://github.com/$($m.repository)/releases/download/v$($m.version)/$name" -OutFile "$file.part"
        if((Get-FileHash -LiteralPath "$file.part").Hash -ne $m.sha256){throw "Publisher checksum failed: $name"}
        Move-Item -LiteralPath "$file.part" -Destination $file
    }
    if((Get-FileHash -LiteralPath $file).Hash -ne $m.sha256){throw "Checksum failed: $name"}
    $inputs+=Get-Item -LiteralPath $file
}
if($VerifyOnly){Write-Host "Verified $($inputs.Count) assets";return}
$head=git rev-parse HEAD
if($LASTEXITCODE){throw 'Commit changes before publishing'}
$release=gh release view $Tag --repo $repo --json isDraft,assets 2>$null | ConvertFrom-Json
if(!$release){
    gh release create $Tag --draft --target $head --repo $repo --title $Tag --notes 'Combat Mission Mods catalog, profiles and packages'
    if($LASTEXITCODE){throw 'Draft creation failed'}
}elseif(!$release.isDraft){throw 'That version is already public'}
foreach($item in $inputs){
    $found=$release.assets | Where-Object name -eq $item.Name
    if($found -and $found.digest -eq "sha256:$((Get-FileHash $item.FullName).Hash)"){continue}
    gh release upload $Tag --repo $repo $item.FullName --clobber
    if($LASTEXITCODE){throw "Upload failed: $item"}
}
gh release edit $Tag --repo $repo --draft=false --latest
if($LASTEXITCODE){throw 'Publication failed'}
