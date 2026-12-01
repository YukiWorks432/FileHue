#Requires -Version 7.4
param(
    [Parameter(Mandatory)][string]$ArchiveDirectory,
    [Parameter(Mandatory)][string]$BinDirectory
)

$ErrorActionPreference = 'Stop'

$tools = @(
    @{
        Name = 'just'
        Version = '1.43.0'
        Repository = 'casey/just'
        Extension = 'zip'
        Sha256 = '04be7b6d7f8419288ce75532f1962cee1756992e494e6c8063bb3ab8db21b52c'
    }
    @{
        Name = 'cargo-deny'
        Version = '0.20.2'
        Repository = 'EmbarkStudios/cargo-deny'
        Extension = 'tar.gz'
        Sha256 = '975a22143262fd27476d19ee00c7af67978426e40e1dee94eed6bbade1cf87dc'
    }
    @{
        Name = 'cargo-about'
        Version = '0.9.2'
        Repository = 'EmbarkStudios/cargo-about'
        Extension = 'tar.gz'
        Sha256 = '1c03e5890238562497c2d89a3b75b02560af349c1fc3e713d3284f532a5cd748'
    }
)

New-Item -ItemType Directory -Path $ArchiveDirectory, $BinDirectory -Force | Out-Null

foreach ($tool in $tools) {
    $stem = "$($tool.Name)-$($tool.Version)-x86_64-pc-windows-msvc"
    $asset = "$stem.$($tool.Extension)"
    $archive = Join-Path $ArchiveDirectory $asset
    if (!(Test-Path -LiteralPath $archive -PathType Leaf)) {
        $url = "https://github.com/$($tool.Repository)/releases/download/$($tool.Version)/$asset"
        Invoke-WebRequest -Uri $url -OutFile $archive -MaximumRetryCount 2 -RetryIntervalSec 2 -TimeoutSec 60
    }

    # キャッシュから復元した場合も、展開と実行の前に公式配布物と照合する。
    if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $tool.Sha256) {
        throw "SHA-256が一致しません: $asset"
    }

    $exe = "$($tool.Name).exe"
    [string[]]$tarOptions = if ($tool.Extension -eq 'zip') { $exe } else { '--strip-components', '1', "$stem/$exe" }
    & tar -xf $archive -C $BinDirectory @tarOptions
    if ($LASTEXITCODE -ne 0) { throw "実行ファイルを展開できません: $asset" }

    $version = & (Join-Path $BinDirectory $exe) --version
    if ($LASTEXITCODE -ne 0 -or $version -cne "$($tool.Name) $($tool.Version)") {
        throw "固定版のCLIを使用できません: $asset"
    }
    Write-Host $version
}
