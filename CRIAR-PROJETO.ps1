</> PowerShell

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "Criando MultiBrowser MVP..." -ForegroundColor Cyan
Write-Host ""

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

New-Item -ItemType Directory -Force -Path "src\renderer" | Out-Null

@'
{
  "name": "multibrowser-mvp",
  "version": "1.0.0",
  "description": "Gerenciador de perfis persistentes com Electron e Playwright",
  "main": "src/main.js",
  "scripts": {
    "start": "electron .",
    "build:win": "electron-builder --win"
  },
  "license": "MIT",
  "build": {
    "appId": "com.multibrowser.mvp",
    "productName": "MultiBrowser MVP",
    "directories": {
      "output": "dist"
    },
    "files": [
      "src/**/*",
      "package.json"
    ],
    "win": {
      "target": [
        "nsis",
        "portable"
      ]
    }
  }
}
'@ | Set-Content -Encoding UTF8 "package.json"

@'
node_modules/
dist/
*.log
'@ | Set-Content -Encoding UTF8 ".gitignore"

@'
const { app, BrowserWindow, ipcMain } = require("electron");
const path = require("node:path");
const fs = require("node:fs");
const crypto = require("node:crypto");
const { chromium } = require("playwright");

let mainWindow;
const runningProfiles = new Map();

function dataDirectory() {
  return path.join(app.getPath("userData"), "multibrowser-data");
}

function databaseFile() {
  return path.join(dataDirectory(), "profiles.json");
}

function profilesDirectory() {
  return path.join(dataDirectory(), "profiles");
}

function ensureStorage() {
  fs.mkdirSync(dataDirectory(), { recursive: true });
  fs.mkdirSync(profilesDirectory(), { recursive: true });

  if (!fs.existsSync(databaseFile())) {
    fs.writeFileSync(databaseFile(), "[]", "utf8");
  }
}

function readProfiles() {
  ensureStorage();

  try {
    const content = fs.readFileSync(databaseFile(), "utf8");
    const profiles = JSON.parse(content);

    return Array.isArray(profiles) ? profiles : [];
  } catch {
    return [];
  }
}

function writeProfiles(profiles) {
  fs.writeFileSync(
    databaseFile(),
    JSON.stringify(profiles, null, 2),
    "utf8"
  );
}

function normalizeUrl(url) {
  const value = String(url || "").trim();

  if (!value) {
    return null;
  }

  if (/^https?:\/\//i.test(value)) {
    return value;
  }

  return `https://${value}`;
}

function visualSpeedScript(speed) {
  const safeSpeed = Math.min(Math.max(Number(speed) || 1, 0.25), 10);

  return `
    (() => {
      const SPEED = ${safeSpeed};

      const applySpeed = () => {
        try {
          document.getAnimations().forEach(animation => {
            animation.playbackRate = SPEED;
          });

          document.querySelectorAll("video, audio").forEach(media => {
            try {
              media.playbackRate = SPEED;
            } catch {}
          });
        } catch {}
      };

      window.addEventListener("DOMContentLoaded", applySpeed);
      setInterval(applySpeed, 1200);
    })();
  `;
}

async function configureMirror(masterPage, followerPages) {
  await masterPage.exposeFunction("__sendMirrorEvent", async event => {
    await Promise.allSettled(
      followerPages.map(async page => {
        if (page.isClosed()) {
          return;
        }

        try {
          if (event.type === "scroll") {
            await page.evaluate(({ x, y }) => {
              window.scrollTo(x, y);
            }, event);
          }

          if (event.type === "click") {
            await page
              .locator(event.selector)
              .first()
              .click({ timeout: 1500 });
          }

          if (event.type === "input") {
            await page
              .locator(event.selector)
              .first()
              .fill(event.value, { timeout: 1500 });
          }
        } catch {}
      })
    );
  });

  await masterPage.addInitScript(() => {
    function selectorFor(element) {
      if (!element || !(element instanceof Element)) {
        return null;
      }

      if (element.id) {
        return `#${CSS.escape(element.id)}`;
      }

      const testId = element.getAttribute("data-testid");

      if (testId) {
        return `[data-testid="${CSS.escape(testId)}"]`;
      }

      const name = element.getAttribute("name");

      if (name) {
        return `${element.tagName.toLowerCase()}[name="${CSS.escape(name)}"]`;
      }

      const parts = [];
      let current = element;

      while (current && current !== document.documentElement) {
        const parent = current.parentElement;

        if (!parent) {
          break;
        }

        const index = Array.from(parent.children).indexOf(current) + 1;

        parts.unshift(
          `${current.tagName.toLowerCase()}:nth-child(${index})`
        );

        current = parent;
      }

      return parts.join(" > ");
    }

    document.addEventListener(
      "click",
      event => {
        const selector = selectorFor(event.target);

        if (selector) {
          window.__sendMirrorEvent({
            type: "click",
            selector
          });
        }
      },
      true
    );

    document.addEventListener(
      "input",
      event => {
        const target = event.target;

        if (
          !(
            target instanceof HTMLInputElement ||
            target instanceof HTMLTextAreaElement ||
            target instanceof HTMLSelectElement
          )
        ) {
          return;
        }

        const selector = selectorFor(target);

        if (selector) {
          window.__sendMirrorEvent({
            type: "input",
            selector,
            value: target.value
          });
        }
      },
      true
    );

    let scrollTimer;

    window.addEventListener(
      "scroll",
      () => {
        clearTimeout(scrollTimer);

        scrollTimer = setTimeout(() => {
          window.__sendMirrorEvent({
            type: "scroll",
            x: window.scrollX,
            y: window.scrollY
          });
        }, 80);
      },
      true
    );
  });

  await masterPage
    .reload({ waitUntil: "domcontentloaded" })
    .catch(() => {});
}

async function openProfile(profile) {
  if (runningProfiles.has(profile.id)) {
    throw new Error("Este perfil já está aberto.");
  }

  const profileDirectory = path.join(
    profilesDirectory(),
    profile.id
  );

  fs.mkdirSync(profileDirectory, { recursive: true });

  const context = await chromium.launchPersistentContext(
    profileDirectory,
    {
      headless: false,
      viewport: null,
      locale: "pt-BR",
      timezoneId: "America/Sao_Paulo",
      args: ["--start-maximized"]
    }
  );

  runningProfiles.set(profile.id, context);

  context.on("close", () => {
    runningProfiles.delete(profile.id);
  });

  await context.addInitScript(
    visualSpeedScript(profile.speed)
  );

  const urls = (profile.urls || [])
    .map(normalizeUrl)
    .filter(Boolean);

  if (!urls.length) {
    urls.push("https://example.com");
  }

  const pages = [];

  const firstPage =
    context.pages()[0] || (await context.newPage());

  await firstPage
    .goto(urls[0], {
      waitUntil: "domcontentloaded",
      timeout: 30000
    })
    .catch(() => {});

  pages.push(firstPage);

  for (const url of urls.slice(1)) {
    const page = await context.newPage();

    await page
      .goto(url, {
        waitUntil: "domcontentloaded",
        timeout: 30000
      })
      .catch(() => {});

    pages.push(page);
  }

  if (profile.mirror && pages.length > 1) {
    await configureMirror(
      pages[0],
      pages.slice(1)
    );
  }
}

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1100,
    height: 760,
    minWidth: 900,
    minHeight: 620,
    title: "MultiBrowser MVP",
    webPreferences: {
      preload: path.join(__dirname, "preload.js"),
      contextIsolation: true,
      nodeIntegration: false
    }
  });

  mainWindow.loadFile(
    path.join(__dirname, "renderer", "index.html")
  );
}

app.whenReady().then(() => {
  ensureStorage();

  ipcMain.handle("profiles:list", () => {
    return readProfiles();
  });

  ipcMain.handle("profiles:create", (_event, input) => {
    const profiles = readProfiles();

    const profile = {
      id: crypto.randomUUID(),
      name:
        String(input.name || "").trim() ||
        "Novo perfil",
      urls: Array.isArray(input.urls)
        ? input.urls
        : [],
      speed: Math.min(
        Math.max(Number(input.speed) || 1, 0.25),
        10
      ),
      mirror: Boolean(input.mirror),
      createdAt: new Date().toISOString()
    };

    profiles.push(profile);
    writeProfiles(profiles);

    return profile;
  });

  ipcMain.handle("profiles:delete", async (_event, id) => {
    const context = runningProfiles.get(id);

    if (context) {
      await context.close().catch(() => {});
      runningProfiles.delete(id);
    }

    const profiles = readProfiles().filter(
      profile => profile.id !== id
    );

    writeProfiles(profiles);

    fs.rmSync(
      path.join(profilesDirectory(), id),
      {
        recursive: true,
        force: true
      }
    );

    return true;
  });

  ipcMain.handle("profiles:open", async (_event, id) => {
    const profile = readProfiles().find(
      item => item.id === id
    );

    if (!profile) {
      throw new Error("Perfil não encontrado.");
    }

    await openProfile(profile);

    return true;
  });

  ipcMain.handle("profiles:close", async (_event, id) => {
    const context = runningProfiles.get(id);

    if (context) {
      await context.close().catch(() => {});
    }

    runningProfiles.delete(id);

    return true;
  });

  ipcMain.handle("profiles:status", () => {
    return Array.from(runningProfiles.keys());
  });

  createWindow();
});

app.on("window-all-closed", async () => {
  await Promise.allSettled(
    Array.from(runningProfiles.values()).map(
      context => context.close()
    )
  );

  if (process.platform !== "darwin") {
    app.quit();
  }
});
'@ | Set-Content -Encoding UTF8 "src\main.js"

@'
const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("api", {
  listProfiles: () =>
    ipcRenderer.invoke("profiles:list"),

  createProfile: data =>
    ipcRenderer.invoke("profiles:create", data),

  deleteProfile: id =>
    ipcRenderer.invoke("profiles:delete", id),

  openProfile: id =>
    ipcRenderer.invoke("profiles:open", id),

  closeProfile: id =>
    ipcRenderer.invoke("profiles:close", id),

  getRunning: () =>
    ipcRenderer.invoke("profiles:status")
});
'@ | Set-Content -Encoding UTF8 "src\preload.js"

@'
<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">

  <meta
    name="viewport"
    content="width=device-width, initial-scale=1.0"
  >

  <title>MultiBrowser MVP</title>

  <link
    rel="stylesheet"
    href="style.css"
  >
</head>

<body>
  <header>
    <h1>MultiBrowser MVP</h1>

    <p>
      Perfis persistentes, múltiplas abas e
      espelhamento básico.
    </p>
  </header>

  <main>
    <section class="card">
      <h2>Novo perfil</h2>

      <div class="grid">
        <label>
          Nome do perfil

          <input
            id="name"
            placeholder="Ex.: Perfil de teste"
          >
        </label>

        <label>
          Velocidade visual

          <select id="speed">
            <option value="1">1x</option>
            <option value="2">2x</option>
            <option value="5">5x</option>
            <option value="10">10x</option>
          </select>
        </label>
      </div>

      <label>
        URLs — uma por linha

        <textarea
          id="urls"
          rows="6"
          placeholder="https://example.com&#10;https://example.org"
        ></textarea>
      </label>

      <label class="check">
        <input
          type="checkbox"
          id="mirror"
        >

        Ativar modo espelhado. A primeira aba
        tenta controlar as demais.
      </label>

      <button id="create">
        Criar perfil
      </button>

      <p id="message"></p>
    </section>

    <section class="card">
      <div class="section-title">
        <h2>Perfis</h2>

        <button
          class="secondary"
          id="refresh"
        >
          Atualizar
        </button>
      </div>

      <div id="profiles"></div>
    </section>

    <section class="notice">
      O espelhamento deve ser utilizado somente
      em páginas próprias, ambientes de teste ou
      operações autorizadas.
    </section>
  </main>

  <script src="app.js"></script>
</body>
</html>
'@ | Set-Content -Encoding UTF8 "src\renderer\index.html"

@'
:root {
  font-family: Arial, sans-serif;
  color: #e8eefc;
  background: #0d1220;
}

* {
  box-sizing: border-box;
}

body {
  margin: 0;
  background: #0d1220;
}

header {
  padding: 28px 40px;
  background: #151d31;
  border-bottom: 1px solid #263250;
}

header h1 {
  margin: 0 0 6px;
}

header p {
  margin: 0;
  color: #9eabc4;
}

main {
  max-width: 1050px;
  margin: 28px auto;
  padding: 0 20px 40px;
}

.card {
  background: #151d31;
  border: 1px solid #263250;
  border-radius: 14px;
  padding: 22px;
  margin-bottom: 20px;
}

.grid {
  display: grid;
  grid-template-columns: 2fr 1fr;
  gap: 16px;
}

label {
  display: block;
  margin-bottom: 15px;
  color: #b9c4d9;
}

input,
textarea,
select {
  width: 100%;
  margin-top: 7px;
  border: 1px solid #34425f;
  border-radius: 9px;
  padding: 11px 12px;
  background: #0e1525;
  color: #ffffff;
}

textarea {
  resize: vertical;
}

.check {
  display: flex;
  align-items: center;
  gap: 9px;
}

.check input {
  width: auto;
  margin: 0;
}

button {
  border: 0;
  border-radius: 9px;
  padding: 11px 16px;
  cursor: pointer;
  background: #5c7cfa;
  color: white;
  font-weight: 700;
}

button.secondary {
  background: #2a3856;
}

button.danger {
  background: #b23b4a;
}

button.close {
  background: #6c4db2;
}

button:disabled {
  opacity: 0.5;
  cursor: default;
}

.section-title {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.profile {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 16px;
  padding: 16px 0;
  border-top: 1px solid #263250;
}

.profile:first-child {
  border-top: 0;
}

.profile h3 {
  margin: 0 0 6px;
}

.profile p {
  margin: 3px 0;
  color: #9eabc4;
}

.actions {
  display: flex;
  gap: 8px;
  align-items: center;
  flex-wrap: wrap;
}

.notice {
  color: #aeb9cd;
  background: #11192b;
  border-left: 4px solid #5c7cfa;
  padding: 14px 16px;
  border-radius: 8px;
}

#message {
  min-height: 20px;
  color: #9fd3a8;
}

.empty {
  color: #9eabc4;
  padding: 12px 0;
}

@media (max-width: 700px) {
  .grid {
    grid-template-columns: 1fr;
  }

  .profile {
    grid-template-columns: 1fr;
  }
}
'@ | Set-Content -Encoding UTF8 "src\renderer\style.css"

@'
const element = id => document.getElementById(id);

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

async function renderProfiles() {
  const [profiles, runningProfiles] =
    await Promise.all([
      window.api.listProfiles(),
      window.api.getRunning()
    ]);

  const container = element("profiles");

  if (!profiles.length) {
    container.innerHTML =
      '<div class="empty">Nenhum perfil criado.</div>';

    return;
  }

  container.innerHTML = profiles
    .map(profile => {
      const isRunning =
        runningProfiles.includes(profile.id);

      return `
        <article class="profile">
          <div>
            <h3>${escapeHtml(profile.name)}</h3>

            <p>
              ${profile.urls.length} URL(s)
              · velocidade ${profile.speed}x
              · espelhamento
              ${profile.mirror ? "ativado" : "desativado"}
            </p>

            <p>
              ${isRunning ? "🟢 Aberto" : "⚪ Fechado"}
            </p>
          </div>

          <div class="actions">
            <button
              data-open="${profile.id}"
              ${isRunning ? "disabled" : ""}
            >
              Abrir
            </button>

            <button
              class="close"
              data-close="${profile.id}"
              ${!isRunning ? "disabled" : ""}
            >
              Fechar
            </button>

            <button
              class="danger"
              data-delete="${profile.id}"
            >
              Excluir
            </button>
          </div>
        </article>
      `;
    })
    .join("");

  document
    .querySelectorAll("[data-open]")
    .forEach(button => {
      button.onclick = async () => {
        try {
          element("message").textContent =
            "Abrindo perfil...";

          await window.api.openProfile(
            button.dataset.open
          );

          element("message").textContent =
            "Perfil aberto.";
        } catch (error) {
          element("message").textContent =
            `Erro: ${error.message}`;
        }

        await renderProfiles();
      };
    });

  document
    .querySelectorAll("[data-close]")
    .forEach(button => {
      button.onclick = async () => {
        await window.api.closeProfile(
          button.dataset.close
        );

        await renderProfiles();
      };
    });

  document
    .querySelectorAll("[data-delete]")
    .forEach(button => {
      button.onclick = async () => {
        const confirmed = confirm(
          "Excluir este perfil e os dados locais?"
        );

        if (!confirmed) {
          return;
        }

        await window.api.deleteProfile(
          button.dataset.delete
        );

        await renderProfiles();
      };
    });
}

element("create").onclick = async () => {
  const urls = element("urls")
    .value
    .split(/\r?\n/)
    .map(value => value.trim())
    .filter(Boolean);

  try {
    await window.api.createProfile({
      name: element("name").value,
      urls,
      speed: Number(element("speed").value),
      mirror: element("mirror").checked
    });

    element("name").value = "";
    element("urls").value = "";
    element("mirror").checked = false;

    element("message").textContent =
      "Perfil criado com sucesso.";

    await renderProfiles();
  } catch (error) {
    element("message").textContent =
      `Erro: ${error.message}`;
  }
};

element("refresh").onclick = renderProfiles;

renderProfiles();
'@ | Set-Content -Encoding UTF8 "src\renderer\app.js"

@'
@echo off
title Instalacao MultiBrowser MVP
cd /d "%~dp0"

echo.
echo Instalando Electron, Playwright e Electron Builder...
echo.

call npm install electron playwright electron-builder

if errorlevel 1 goto erro

echo.
echo Instalando Chromium do Playwright...
echo.

call npx playwright install chromium

if errorlevel 1 goto erro

echo.
echo Instalacao concluida.
echo Agora execute INICIAR.bat
echo.

pause
exit /b 0

:erro

echo.
echo Ocorreu um erro durante a instalacao.
echo Confirme se o Node.js LTS esta instalado.
echo.

pause
exit /b 1
'@ | Set-Content -Encoding ASCII "INSTALAR.bat"

@'
@echo off
title MultiBrowser MVP
cd /d "%~dp0"

if not exist node_modules (
  echo As dependencias ainda nao foram instaladas.
  echo Execute primeiro o arquivo INSTALAR.bat
  pause
  exit /b 1
)

call npm start

pause
'@ | Set-Content -Encoding ASCII "INICIAR.bat"

@'
@echo off
title Gerar instalador MultiBrowser MVP
cd /d "%~dp0"

call npm run build:win

echo.
echo Verifique o resultado dentro da pasta dist.
echo.

pause
'@ | Set-Content -Encoding ASCII "GERAR-EXE.bat"

@'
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
'@ | Set-Content -Encoding UTF8 "README.md"

Write-Host ""
Write-Host "Arquivos criados com sucesso." -ForegroundColor Green
Write-Host ""
Write-Host "Agora execute o arquivo INSTALAR.bat." -ForegroundColor Yellow
Write-Host ""

Pause