$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

Write-Host ""
Write-Host "Corrigindo a codificacao dos arquivos..." -ForegroundColor Cyan
Write-Host ""

$Arquivos = @(
    "src\renderer\index.html",
    "src\renderer\app.js",
    "src\renderer\style.css",
    "src\main.js",
    "src\preload.js",
    "README.md"
)

$Windows1252 = [System.Text.Encoding]::GetEncoding(1252)
$Utf8 = New-Object System.Text.UTF8Encoding($false)

foreach ($Arquivo in $Arquivos) {
    if (!(Test-Path $Arquivo)) {
        Write-Host "Arquivo nao encontrado: $Arquivo" -ForegroundColor Yellow
        continue
    }

    $Conteudo = [System.IO.File]::ReadAllText(
        $Arquivo,
        [System.Text.Encoding]::UTF8
    )

    if ($Conteudo -match "Ã|Â|â|ðŸ|ï¿½") {
        $Bytes = $Windows1252.GetBytes($Conteudo)
        $ConteudoCorrigido = [System.Text.Encoding]::UTF8.GetString($Bytes)

        [System.IO.File]::WriteAllText(
            $Arquivo,
            $ConteudoCorrigido,
            $Utf8
        )

        Write-Host "Corrigido: $Arquivo" -ForegroundColor Green
    }
    else {
        [System.IO.File]::WriteAllText(
            $Arquivo,
            $Conteudo,
            $Utf8
        )

        Write-Host "Codificacao confirmada: $Arquivo" -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "Correcao concluida!" -ForegroundColor Green
Write-Host "Agora execute novamente o INICIAR.bat." -ForegroundColor Yellow
Write-Host ""

Pause