#Requires -Version 7.4
$ErrorActionPreference = 'Stop'

$fixture = [IO.Directory]::CreateTempSubdirectory('filehue-ci-tools-')
try {
    $archives = Join-Path $fixture.FullName 'archives'
    $bin = Join-Path $fixture.FullName 'bin'
    New-Item -ItemType Directory -Path $archives | Out-Null
    $asset = 'just-1.43.0-x86_64-pc-windows-msvc.zip'
    $payload = Join-Path $fixture.FullName 'just.exe'
    Set-Content -LiteralPath $payload -Value 'fixture executable'
    # 展開可能でも正規の配布物と異なるキャッシュは拒否する。
    Compress-Archive -LiteralPath $payload -DestinationPath (Join-Path $archives $asset)

    $failure = try {
        & "$PSScriptRoot/../install-windows-ci-tools.ps1" -ArchiveDirectory $archives -BinDirectory $bin
    } catch { $_ }

    if ($failure.Exception.Message -cne "SHA-256が一致しません: $asset") {
        throw "改変したアーカイブをSHA-256で拒否できませんでした: $failure"
    }
    if (Test-Path -LiteralPath (Join-Path $bin 'just.exe')) {
        throw 'SHA-256の照合に失敗したアーカイブを展開しました'
    }
} finally {
    $fixture.Delete($true)
}

Write-Host '改変した検証ツールのアーカイブを展開前に拒否しました'
