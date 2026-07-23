$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

Write-Host ""
Write-Host "Limpando caracteres corrompidos..." -ForegroundColor Cyan
Write-Host ""

$Files = @(
    "src\renderer\index.html",
    "src\renderer\app.js"
)

$Utf8 = New-Object System.Text.UTF8Encoding($false)

foreach ($File in $Files) {

    if (!(Test-Path $File)) {
        Write-Host "Arquivo nao encontrado: $File" -ForegroundColor Yellow
        continue
    }

    $Content = [System.IO.File]::ReadAllText($File)

    # Remove todos os caracteres fora do padrao ASCII.
    $Content = [System.Text.RegularExpressions.Regex]::Replace(
        $Content,
        "[^\x00-\x7F]",
        ""
    )

    # Corrige palavras que podem ficar incompletas depois da limpeza.
    $Content = $Content.Replace("Histrico", "Historico")
    $Content = $Content.Replace("Configuraes", "Configuracoes")
    $Content = $Content.Replace("Configurao", "Configuracao")
    $Content = $Content.Replace("pginas", "paginas")
    $Content = $Content.Replace("pgina", "pagina")
    $Content = $Content.Replace("Verso", "Versao")
    $Content = $Content.Replace("No foi", "Nao foi")
    $Content = $Content.Replace("no foi", "nao foi")
    $Content = $Content.Replace("edio", "edicao")
    $Content = $Content.Replace("excluso", "exclusao")
    $Content = $Content.Replace("aes", "acoes")
    $Content = $Content.Replace("endereo", "endereco")

    [System.IO.File]::WriteAllText(
        $File,
        $Content,
        $Utf8
    )

    Write-Host "Corrigido: $File" -ForegroundColor Green
}

Write-Host ""
Write-Host "Correcao concluida." -ForegroundColor Green
Write-Host "Agora execute novamente o INICIAR.bat." -ForegroundColor Yellow
Write-Host ""

Pause