# MultiBrowser MVP

Aplicativo desktop construído com Electron e Playwright.

## Recursos

- Perfis de navegador persistentes
- Cookies e sessões separados
- Várias abas por perfil
- Velocidade visual para animações e mídia
- Espelhamento básico de cliques, textos e rolagem
- Painel para criar, abrir, fechar e excluir perfis

## Instalação

1. Instale o Node.js LTS.
2. Execute `INSTALAR.bat`.
3. Aguarde a instalação.
4. Execute `INICIAR.bat`.

## Espelhamento

A primeira URL funciona como aba principal.

O espelhamento funciona melhor quando as páginas possuem
estruturas semelhantes.

Ele pode falhar em:

- CAPTCHA
- canvas
- iframes
- páginas dinâmicas
- elementos com seletores diferentes
- pop-ups

## Segurança

Este projeto não inclui falsificação de fingerprint,
evasão antifraude, contorno de bloqueios ou mecanismos
de ocultação de identidade.
