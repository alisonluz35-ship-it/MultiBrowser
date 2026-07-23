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
    throw new Error("Este perfil jÃ¡ estÃ¡ aberto.");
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


  ipcMain.handle("profiles:update", (_event, id, input) => {
    const profiles = readProfiles();
    const index = profiles.findIndex(profile => profile.id === id);

    if (index === -1) {
      throw new Error("Perfil nÃ£o encontrado.");
    }

    if (runningProfiles.has(id)) {
      throw new Error(
        "Feche o perfil antes de editar suas configuraÃ§Ãµes."
      );
    }

    profiles[index] = {
      ...profiles[index],
      name:
        String(input.name || "").trim() ||
        profiles[index].name,
      urls: Array.isArray(input.urls)
        ? input.urls
        : profiles[index].urls,
      speed: Math.min(
        Math.max(Number(input.speed) || 1, 0.25),
        10
      ),
      mirror: Boolean(input.mirror),
      updatedAt: new Date().toISOString()
    };

    writeProfiles(profiles);

    return profiles[index];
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
      throw new Error("Perfil nÃ£o encontrado.");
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

