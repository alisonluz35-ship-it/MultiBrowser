$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

Write-Host ""
Write-Host "Atualizando MultiBrowser para a Versao 2..." -ForegroundColor Cyan
Write-Host ""

if (!(Test-Path "src\renderer")) {
    Write-Host "Pasta src\renderer nao encontrada." -ForegroundColor Red
    Pause
    exit 1
}

$Backup = "backup-v1-" + (Get-Date -Format "yyyyMMdd-HHmmss")
New-Item -ItemType Directory -Force -Path $Backup | Out-Null

Copy-Item "src\renderer\index.html" "$Backup\index.html" -Force
Copy-Item "src\renderer\style.css" "$Backup\style.css" -Force
Copy-Item "src\renderer\app.js" "$Backup\app.js" -Force
Copy-Item "src\main.js" "$Backup\main.js" -Force
Copy-Item "src\preload.js" "$Backup\preload.js" -Force

@'
<!doctype html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">

  <meta
    name="viewport"
    content="width=device-width, initial-scale=1.0"
  >

  <title>MultiBrowser</title>

  <link
    rel="stylesheet"
    href="style.css"
  >
</head>

<body>
  <div class="app-shell">
    <aside class="sidebar">
      <div class="brand">
        <div class="brand-icon">M</div>

        <div>
          <strong>MultiBrowser</strong>
          <span>Gerenciador de perfis</span>
        </div>
      </div>

      <nav class="navigation">
        <button class="nav-item active">
          <span>▦</span>
          Perfis
        </button>

        <button class="nav-item" disabled>
          <span>◷</span>
          Histórico
        </button>

        <button class="nav-item" disabled>
          <span>⚙</span>
          Configurações
        </button>
      </nav>

      <div class="sidebar-footer">
        <div class="system-status">
          <span class="status-dot"></span>

          <div>
            <strong>Sistema operacional</strong>
            <small>MultiBrowser ativo</small>
          </div>
        </div>

        <span class="version">Versão 2.0</span>
      </div>
    </aside>

    <section class="workspace">
      <header class="topbar">
        <div>
          <h1>Perfis do navegador</h1>

          <p>
            Crie e administre ambientes independentes.
          </p>
        </div>

        <button
          id="new-profile"
          class="primary-button"
        >
          <span>＋</span>
          Novo perfil
        </button>
      </header>

      <main class="content">
        <section class="stats-grid">
          <article class="stat-card">
            <div class="stat-icon">▦</div>

            <div>
              <span>Total de perfis</span>
              <strong id="stat-total">0</strong>
            </div>
          </article>

          <article class="stat-card">
            <div class="stat-icon green">●</div>

            <div>
              <span>Perfis abertos</span>
              <strong id="stat-running">0</strong>
            </div>
          </article>

          <article class="stat-card">
            <div class="stat-icon purple">⌁</div>

            <div>
              <span>Total de páginas</span>
              <strong id="stat-pages">0</strong>
            </div>
          </article>
        </section>

        <section class="toolbar">
          <div class="search-box">
            <span>⌕</span>

            <input
              id="search"
              type="search"
              placeholder="Pesquisar perfis..."
            >
          </div>

          <button
            id="refresh"
            class="icon-button"
            title="Atualizar"
          >
            ↻
          </button>
        </section>

        <section class="profiles-panel">
          <div class="panel-heading">
            <div>
              <h2>Meus perfis</h2>
              <p id="profile-count">Nenhum perfil cadastrado</p>
            </div>
          </div>

          <div id="profiles"></div>
        </section>
      </main>
    </section>
  </div>

  <div
    id="modal"
    class="modal hidden"
  >
    <div class="modal-backdrop"></div>

    <section class="modal-card">
      <header class="modal-header">
        <div>
          <h2 id="modal-title">Criar perfil</h2>

          <p>
            Configure as páginas e preferências do perfil.
          </p>
        </div>

        <button
          id="close-modal"
          class="modal-close"
        >
          ×
        </button>
      </header>

      <form id="profile-form">
        <input
          id="profile-id"
          type="hidden"
        >

        <label>
          Nome do perfil

          <input
            id="name"
            maxlength="80"
            placeholder="Ex.: Perfil principal"
            required
          >
        </label>

        <label>
          Endereços das páginas

          <textarea
            id="urls"
            rows="6"
            placeholder="Digite uma URL por linha&#10;https://example.com&#10;https://www.google.com"
          ></textarea>

          <small>
            Cada endereço será aberto em uma página separada.
          </small>
        </label>

        <div class="form-grid">
          <label>
            Velocidade visual

            <select id="speed">
              <option value="1">Normal — 1x</option>
              <option value="2">Rápida — 2x</option>
              <option value="5">Muito rápida — 5x</option>
              <option value="10">Máxima — 10x</option>
            </select>
          </label>

          <label class="toggle-field">
            <span>Modo espelhado</span>

            <div class="toggle-row">
              <input
                type="checkbox"
                id="mirror"
              >

              <span>
                Reproduzir ações da primeira página
              </span>
            </div>
          </label>
        </div>

        <div
          id="form-message"
          class="form-message"
        ></div>

        <footer class="modal-actions">
          <button
            type="button"
            id="cancel-modal"
            class="secondary-button"
          >
            Cancelar
          </button>

          <button
            type="submit"
            class="primary-button"
          >
            Salvar perfil
          </button>
        </footer>
      </form>
    </section>
  </div>

  <div
    id="toast"
    class="toast"
  ></div>

  <script src="app.js"></script>
</body>
</html>
'@ | Set-Content -Encoding UTF8 "src\renderer\index.html"

@'
:root {
  font-family:
    Inter,
    "Segoe UI",
    Arial,
    sans-serif;

  color: #e8ecf5;
  background: #090d16;
  color-scheme: dark;
}

* {
  box-sizing: border-box;
}

body {
  margin: 0;
  min-width: 900px;
  min-height: 620px;
  background:
    radial-gradient(
      circle at 75% 0%,
      rgba(91, 99, 255, 0.12),
      transparent 32%
    ),
    #090d16;
}

button,
input,
textarea,
select {
  font: inherit;
}

button {
  cursor: pointer;
}

.app-shell {
  display: grid;
  grid-template-columns: 238px minmax(0, 1fr);
  min-height: 100vh;
}

.sidebar {
  position: fixed;
  inset: 0 auto 0 0;
  z-index: 10;
  width: 238px;
  display: flex;
  flex-direction: column;
  padding: 22px 15px;
  background: rgba(12, 17, 29, 0.97);
  border-right: 1px solid #20283a;
}

.brand {
  display: flex;
  align-items: center;
  gap: 11px;
  padding: 0 9px 26px;
}

.brand-icon {
  width: 39px;
  height: 39px;
  display: grid;
  place-items: center;
  border-radius: 11px;
  color: #ffffff;
  font-weight: 800;
  background: linear-gradient(
    135deg,
    #695cff,
    #3f7cff
  );
  box-shadow: 0 10px 28px rgba(80, 91, 255, 0.28);
}

.brand strong {
  display: block;
  font-size: 15px;
}

.brand span {
  display: block;
  margin-top: 3px;
  color: #7e899f;
  font-size: 11px;
}

.navigation {
  display: grid;
  gap: 6px;
}

.nav-item {
  width: 100%;
  display: flex;
  align-items: center;
  gap: 11px;
  padding: 11px 13px;
  border: 0;
  border-radius: 9px;
  color: #8995aa;
  background: transparent;
  text-align: left;
}

.nav-item.active {
  color: #ffffff;
  background: rgba(91, 99, 255, 0.16);
}

.nav-item:disabled {
  cursor: not-allowed;
  opacity: 0.45;
}

.sidebar-footer {
  margin-top: auto;
  padding: 14px 7px 0;
  border-top: 1px solid #20283a;
}

.system-status {
  display: flex;
  align-items: center;
  gap: 9px;
}

.status-dot {
  width: 9px;
  height: 9px;
  border-radius: 999px;
  background: #38d58a;
  box-shadow: 0 0 12px rgba(56, 213, 138, 0.7);
}

.system-status strong,
.system-status small {
  display: block;
}

.system-status strong {
  font-size: 11px;
}

.system-status small {
  margin-top: 2px;
  color: #738099;
  font-size: 10px;
}

.version {
  display: block;
  margin-top: 13px;
  color: #606d84;
  font-size: 10px;
}

.workspace {
  grid-column: 2;
  min-width: 0;
}

.topbar {
  position: sticky;
  top: 0;
  z-index: 5;
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 91px;
  padding: 20px 32px;
  background: rgba(9, 13, 22, 0.87);
  border-bottom: 1px solid #20283a;
  backdrop-filter: blur(16px);
}

.topbar h1 {
  margin: 0;
  font-size: 22px;
  letter-spacing: -0.4px;
}

.topbar p {
  margin: 5px 0 0;
  color: #7f8ba1;
  font-size: 12px;
}

.content {
  padding: 26px 32px 45px;
}

.stats-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(180px, 1fr));
  gap: 15px;
}

.stat-card {
  display: flex;
  align-items: center;
  gap: 13px;
  min-height: 91px;
  padding: 18px;
  border: 1px solid #20293c;
  border-radius: 13px;
  background: rgba(17, 23, 38, 0.82);
  box-shadow: 0 15px 45px rgba(0, 0, 0, 0.13);
}

.stat-icon {
  width: 42px;
  height: 42px;
  display: grid;
  place-items: center;
  border-radius: 11px;
  color: #8c92ff;
  font-size: 18px;
  background: rgba(92, 99, 255, 0.13);
}

.stat-icon.green {
  color: #44d99a;
  background: rgba(68, 217, 154, 0.12);
}

.stat-icon.purple {
  color: #ba8cff;
  background: rgba(186, 140, 255, 0.12);
}

.stat-card span,
.stat-card strong {
  display: block;
}

.stat-card span {
  color: #8591a6;
  font-size: 11px;
}

.stat-card strong {
  margin-top: 5px;
  font-size: 22px;
}

.toolbar {
  display: flex;
  align-items: center;
  gap: 10px;
  margin: 24px 0 14px;
}

.search-box {
  flex: 1;
  display: flex;
  align-items: center;
  gap: 9px;
  height: 43px;
  padding: 0 13px;
  border: 1px solid #273149;
  border-radius: 10px;
  background: rgba(13, 19, 32, 0.93);
}

.search-box span {
  color: #7e8aa0;
  font-size: 18px;
}

.search-box input {
  flex: 1;
  min-width: 0;
  border: 0;
  outline: 0;
  color: #e9edf7;
  background: transparent;
}

.search-box input::placeholder {
  color: #5d687c;
}

.icon-button,
.primary-button,
.secondary-button,
.action-button,
.menu-button,
.modal-close {
  border: 0;
}

.icon-button {
  width: 43px;
  height: 43px;
  border: 1px solid #273149;
  border-radius: 10px;
  color: #cbd3e3;
  background: #111828;
}

.primary-button {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 7px;
  padding: 11px 16px;
  border-radius: 9px;
  color: #ffffff;
  font-weight: 700;
  background: linear-gradient(
    135deg,
    #695cff,
    #4d73ff
  );
  box-shadow: 0 10px 25px rgba(79, 90, 255, 0.22);
}

.secondary-button {
  padding: 11px 16px;
  border-radius: 9px;
  color: #c6cede;
  background: #222b3e;
}

.profiles-panel {
  overflow: hidden;
  border: 1px solid #20293c;
  border-radius: 14px;
  background: rgba(16, 22, 36, 0.88);
}

.panel-heading {
  display: flex;
  justify-content: space-between;
  padding: 20px 21px;
  border-bottom: 1px solid #20293c;
}

.panel-heading h2 {
  margin: 0;
  font-size: 15px;
}

.panel-heading p {
  margin: 5px 0 0;
  color: #748198;
  font-size: 11px;
}

.profile-row {
  display: grid;
  grid-template-columns: minmax(210px, 1.2fr) minmax(170px, 0.8fr) 115px 245px;
  align-items: center;
  gap: 14px;
  min-height: 86px;
  padding: 15px 20px;
  border-bottom: 1px solid #20293c;
}

.profile-row:last-child {
  border-bottom: 0;
}

.profile-main {
  display: flex;
  align-items: center;
  gap: 12px;
  min-width: 0;
}

.profile-avatar {
  flex: 0 0 auto;
  width: 40px;
  height: 40px;
  display: grid;
  place-items: center;
  border-radius: 11px;
  color: #ffffff;
  font-weight: 800;
  background: linear-gradient(
    135deg,
    #5d57e8,
    #3f7fff
  );
}

.profile-name {
  overflow: hidden;
  margin: 0 0 5px;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 13px;
}

.profile-id {
  overflow: hidden;
  color: #6d7990;
  font-size: 10px;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.profile-details {
  display: grid;
  gap: 5px;
  color: #8793a8;
  font-size: 11px;
}

.profile-status {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  width: fit-content;
  padding: 6px 9px;
  border-radius: 999px;
  color: #9ca8bc;
  font-size: 10px;
  background: #20283a;
}

.profile-status.running {
  color: #5ee0a6;
  background: rgba(57, 211, 145, 0.11);
}

.profile-status-dot {
  width: 6px;
  height: 6px;
  border-radius: 999px;
  background: currentColor;
}

.profile-actions {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 7px;
}

.action-button {
  padding: 9px 12px;
  border-radius: 8px;
  color: #ffffff;
  font-weight: 650;
  font-size: 11px;
  background: #2b56d9;
}

.action-button.close-profile {
  background: #6948b8;
}

.menu-button {
  min-width: 36px;
  height: 34px;
  border-radius: 8px;
  color: #aeb8ca;
  background: #202a3d;
}

.action-button:disabled {
  cursor: not-allowed;
  opacity: 0.42;
}

.empty-state {
  display: grid;
  place-items: center;
  min-height: 270px;
  padding: 35px;
  text-align: center;
}

.empty-icon {
  width: 57px;
  height: 57px;
  display: grid;
  place-items: center;
  margin-bottom: 14px;
  border-radius: 15px;
  color: #868eff;
  font-size: 25px;
  background: rgba(91, 99, 255, 0.13);
}

.empty-state h3 {
  margin: 0;
  font-size: 15px;
}

.empty-state p {
  max-width: 360px;
  margin: 7px 0 17px;
  color: #728097;
  font-size: 11px;
  line-height: 1.6;
}

.modal {
  position: fixed;
  inset: 0;
  z-index: 100;
  display: grid;
  place-items: center;
  padding: 24px;
}

.modal.hidden {
  display: none;
}

.modal-backdrop {
  position: absolute;
  inset: 0;
  background: rgba(2, 5, 10, 0.78);
  backdrop-filter: blur(7px);
}

.modal-card {
  position: relative;
  z-index: 1;
  width: min(620px, 100%);
  max-height: calc(100vh - 48px);
  overflow-y: auto;
  border: 1px solid #2a344c;
  border-radius: 16px;
  background: #121827;
  box-shadow: 0 30px 100px rgba(0, 0, 0, 0.5);
}

.modal-header {
  display: flex;
  justify-content: space-between;
  padding: 21px 23px;
  border-bottom: 1px solid #252e42;
}

.modal-header h2 {
  margin: 0;
  font-size: 17px;
}

.modal-header p {
  margin: 5px 0 0;
  color: #748096;
  font-size: 11px;
}

.modal-close {
  width: 33px;
  height: 33px;
  border-radius: 8px;
  color: #aab4c7;
  font-size: 22px;
  background: #20293b;
}

#profile-form {
  padding: 22px 23px;
}

#profile-form label {
  display: block;
  margin-bottom: 17px;
  color: #abb5c7;
  font-size: 11px;
  font-weight: 650;
}

#profile-form input,
#profile-form textarea,
#profile-form select {
  width: 100%;
  margin-top: 7px;
  padding: 11px 12px;
  border: 1px solid #2b364e;
  border-radius: 9px;
  outline: none;
  color: #edf1f8;
  background: #0d1320;
}

#profile-form input:focus,
#profile-form textarea:focus,
#profile-form select:focus {
  border-color: #625eff;
  box-shadow: 0 0 0 3px rgba(98, 94, 255, 0.12);
}

#profile-form textarea {
  resize: vertical;
}

#profile-form small {
  display: block;
  margin-top: 6px;
  color: #657188;
  font-weight: 400;
}

.form-grid {
  display: grid;
  grid-template-columns: 1fr 1.25fr;
  gap: 15px;
}

.toggle-field {
  padding: 0;
}

.toggle-row {
  display: flex;
  align-items: center;
  gap: 9px;
  min-height: 42px;
  margin-top: 7px;
  padding: 0 11px;
  border: 1px solid #2b364e;
  border-radius: 9px;
  background: #0d1320;
}

.toggle-row input {
  width: auto !important;
  margin: 0 !important;
}

.toggle-row span {
  color: #7f8ba0;
  font-size: 10px;
  font-weight: 400;
}

.form-message {
  min-height: 18px;
  color: #ff818d;
  font-size: 11px;
}

.modal-actions {
  display: flex;
  justify-content: flex-end;
  gap: 9px;
  margin-top: 9px;
  padding-top: 18px;
  border-top: 1px solid #252e42;
}

.toast {
  position: fixed;
  right: 25px;
  bottom: 25px;
  z-index: 200;
  max-width: 360px;
  padding: 13px 16px;
  border: 1px solid #2d3a53;
  border-radius: 10px;
  color: #dce5f3;
  background: #172135;
  box-shadow: 0 16px 50px rgba(0, 0, 0, 0.35);
  opacity: 0;
  transform: translateY(16px);
  pointer-events: none;
  transition: 0.2s ease;
}

.toast.visible {
  opacity: 1;
  transform: translateY(0);
}

.toast.error {
  border-color: rgba(255, 100, 115, 0.35);
  color: #ff9ca6;
}

@media (max-width: 1050px) {
  .profile-row {
    grid-template-columns: minmax(190px, 1fr) minmax(140px, 0.7fr) 100px 210px;
  }
}
'@ | Set-Content -Encoding UTF8 "src\renderer\style.css"

@'
const byId = id => document.getElementById(id);

let allProfiles = [];
let runningProfileIds = [];
let toastTimer;

function escapeHtml(value) {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

function showToast(message, type = "success") {
  const toast = byId("toast");

  toast.textContent = message;
  toast.className = `toast visible ${type}`;

  clearTimeout(toastTimer);

  toastTimer = setTimeout(() => {
    toast.className = "toast";
  }, 3200);
}

function profileInitial(name) {
  const value = String(name || "P").trim();

  return value.charAt(0).toUpperCase() || "P";
}

function openModal(profile = null) {
  byId("profile-form").reset();
  byId("form-message").textContent = "";

  if (profile) {
    byId("modal-title").textContent = "Editar perfil";
    byId("profile-id").value = profile.id;
    byId("name").value = profile.name;
    byId("urls").value = (profile.urls || []).join("\n");
    byId("speed").value = String(profile.speed || 1);
    byId("mirror").checked = Boolean(profile.mirror);
  } else {
    byId("modal-title").textContent = "Criar perfil";
    byId("profile-id").value = "";
    byId("speed").value = "1";
  }

  byId("modal").classList.remove("hidden");

  setTimeout(() => {
    byId("name").focus();
  }, 80);
}

function closeModal() {
  byId("modal").classList.add("hidden");
}

function updateStatistics(profiles) {
  const totalPages = profiles.reduce(
    (sum, profile) => sum + (profile.urls || []).length,
    0
  );

  byId("stat-total").textContent = profiles.length;
  byId("stat-running").textContent =
    runningProfileIds.length;
  byId("stat-pages").textContent = totalPages;

  byId("profile-count").textContent =
    profiles.length === 1
      ? "1 perfil cadastrado"
      : `${profiles.length} perfis cadastrados`;
}

function filteredProfiles() {
  const query = byId("search")
    .value
    .trim()
    .toLowerCase();

  if (!query) {
    return allProfiles;
  }

  return allProfiles.filter(profile => {
    const content = [
      profile.name,
      ...(profile.urls || [])
    ]
      .join(" ")
      .toLowerCase();

    return content.includes(query);
  });
}

function renderProfiles() {
  const profiles = filteredProfiles();
  const container = byId("profiles");

  updateStatistics(allProfiles);

  if (!profiles.length) {
    const searching = byId("search").value.trim();

    container.innerHTML = `
      <div class="empty-state">
        <div class="empty-icon">▦</div>

        <h3>
          ${
            searching
              ? "Nenhum perfil encontrado"
              : "Nenhum perfil criado"
          }
        </h3>

        <p>
          ${
            searching
              ? "Tente pesquisar utilizando outro nome ou endereço."
              : "Crie seu primeiro perfil para abrir páginas em um ambiente persistente e separado."
          }
        </p>

        ${
          searching
            ? ""
            : `
              <button
                id="empty-new-profile"
                class="primary-button"
              >
                ＋ Criar primeiro perfil
              </button>
            `
        }
      </div>
    `;

    const emptyButton = byId("empty-new-profile");

    if (emptyButton) {
      emptyButton.onclick = () => openModal();
    }

    return;
  }

  container.innerHTML = profiles
    .map(profile => {
      const running = runningProfileIds.includes(profile.id);
      const pageCount = (profile.urls || []).length;

      return `
        <article class="profile-row">
          <div class="profile-main">
            <div class="profile-avatar">
              ${escapeHtml(profileInitial(profile.name))}
            </div>

            <div>
              <h3 class="profile-name">
                ${escapeHtml(profile.name)}
              </h3>

              <div class="profile-id">
                ID: ${escapeHtml(profile.id.slice(0, 13))}
              </div>
            </div>
          </div>

          <div class="profile-details">
            <span>
              ${pageCount}
              ${pageCount === 1 ? "página" : "páginas"}
            </span>

            <span>
              Velocidade ${escapeHtml(profile.speed)}x
              · Espelho ${profile.mirror ? "ativo" : "desativado"}
            </span>
          </div>

          <div>
            <span class="profile-status ${running ? "running" : ""}">
              <span class="profile-status-dot"></span>
              ${running ? "Aberto" : "Fechado"}
            </span>
          </div>

          <div class="profile-actions">
            <button
              class="action-button"
              data-open="${profile.id}"
              ${running ? "disabled" : ""}
            >
              Abrir perfil
            </button>

            <button
              class="action-button close-profile"
              data-close="${profile.id}"
              ${running ? "" : "disabled"}
            >
              Fechar
            </button>

            <button
              class="menu-button"
              data-edit="${profile.id}"
              title="Editar perfil"
            >
              ✎
            </button>

            <button
              class="menu-button"
              data-delete="${profile.id}"
              title="Excluir perfil"
            >
              ⋮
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
        button.disabled = true;
        button.textContent = "Abrindo...";

        try {
          await window.api.openProfile(
            button.dataset.open
          );

          showToast("Perfil aberto com sucesso.");
        } catch (error) {
          showToast(
            error.message || "Não foi possível abrir o perfil.",
            "error"
          );
        }

        await loadProfiles();
      };
    });

  document
    .querySelectorAll("[data-close]")
    .forEach(button => {
      button.onclick = async () => {
        button.disabled = true;

        try {
          await window.api.closeProfile(
            button.dataset.close
          );

          showToast("Perfil fechado.");
        } catch (error) {
          showToast(
            error.message || "Não foi possível fechar o perfil.",
            "error"
          );
        }

        await loadProfiles();
      };
    });

  document
    .querySelectorAll("[data-edit]")
    .forEach(button => {
      button.onclick = () => {
        const profile = allProfiles.find(
          item => item.id === button.dataset.edit
        );

        if (profile) {
          openModal(profile);
        }
      };
    });

  document
    .querySelectorAll("[data-delete]")
    .forEach(button => {
      button.onclick = async () => {
        const profile = allProfiles.find(
          item => item.id === button.dataset.delete
        );

        const confirmed = confirm(
          `Excluir o perfil "${profile?.name || "selecionado"}" e seus dados locais?`
        );

        if (!confirmed) {
          return;
        }

        try {
          await window.api.deleteProfile(
            button.dataset.delete
          );

          showToast("Perfil excluído.");
          await loadProfiles();
        } catch (error) {
          showToast(
            error.message || "Não foi possível excluir o perfil.",
            "error"
          );
        }
      };
    });
}

async function loadProfiles() {
  try {
    const [profiles, running] = await Promise.all([
      window.api.listProfiles(),
      window.api.getRunning()
    ]);

    allProfiles = Array.isArray(profiles)
      ? profiles
      : [];

    runningProfileIds = Array.isArray(running)
      ? running
      : [];

    renderProfiles();
  } catch (error) {
    showToast(
      "Não foi possível carregar os perfis.",
      "error"
    );
  }
}

byId("new-profile").onclick = () => openModal();

byId("close-modal").onclick = closeModal;
byId("cancel-modal").onclick = closeModal;

document.querySelector(".modal-backdrop").onclick =
  closeModal;

byId("refresh").onclick = async () => {
  await loadProfiles();
  showToast("Lista atualizada.");
};

byId("search").oninput = renderProfiles;

byId("profile-form").onsubmit = async event => {
  event.preventDefault();

  const profileId = byId("profile-id").value;

  const urls = byId("urls")
    .value
    .split(/\r?\n/)
    .map(value => value.trim())
    .filter(Boolean);

  const data = {
    name: byId("name").value.trim(),
    urls,
    speed: Number(byId("speed").value),
    mirror: byId("mirror").checked
  };

  if (!data.name) {
    byId("form-message").textContent =
      "Informe um nome para o perfil.";

    return;
  }

  try {
    if (profileId) {
      await window.api.updateProfile(
        profileId,
        data
      );

      showToast("Perfil atualizado.");
    } else {
      await window.api.createProfile(data);
      showToast("Perfil criado.");
    }

    closeModal();
    await loadProfiles();
  } catch (error) {
    byId("form-message").textContent =
      error.message || "Não foi possível salvar o perfil.";
  }
};

document.addEventListener("keydown", event => {
  if (event.key === "Escape") {
    closeModal();
  }

  if (
    event.ctrlKey &&
    event.key.toLowerCase() === "n"
  ) {
    event.preventDefault();
    openModal();
  }
});

loadProfiles();

setInterval(loadProfiles, 5000);
'@ | Set-Content -Encoding UTF8 "src\renderer\app.js"

@'
const { contextBridge, ipcRenderer } = require("electron");

contextBridge.exposeInMainWorld("api", {
  listProfiles: () =>
    ipcRenderer.invoke("profiles:list"),

  createProfile: data =>
    ipcRenderer.invoke("profiles:create", data),

  updateProfile: (id, data) =>
    ipcRenderer.invoke("profiles:update", id, data),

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

$MainFile = "src\main.js"
$MainContent = Get-Content $MainFile -Raw

$UpdateHandler = @'

  ipcMain.handle("profiles:update", (_event, id, input) => {
    const profiles = readProfiles();
    const index = profiles.findIndex(profile => profile.id === id);

    if (index === -1) {
      throw new Error("Perfil não encontrado.");
    }

    if (runningProfiles.has(id)) {
      throw new Error(
        "Feche o perfil antes de editar suas configurações."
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

'@

$Marker = '  ipcMain.handle("profiles:delete"'

if ($MainContent.Contains('ipcMain.handle("profiles:update"')) {
    Write-Host "Funcao de edicao ja existe no main.js." -ForegroundColor Yellow
}
elseif ($MainContent.Contains($Marker)) {
    $MainContent = $MainContent.Replace(
        $Marker,
        $UpdateHandler + $Marker
    )

    Set-Content -Encoding UTF8 $MainFile $MainContent
}
else {
    Write-Host "Nao foi possivel localizar o ponto de edicao no main.js." -ForegroundColor Red
    Write-Host "O backup foi criado em: $Backup" -ForegroundColor Yellow
    Pause
    exit 1
}

Write-Host ""
Write-Host "Versao 2 instalada com sucesso!" -ForegroundColor Green
Write-Host "Backup da versao anterior: $Backup" -ForegroundColor DarkGray
Write-Host ""
Write-Host "Agora execute INICIAR.bat." -ForegroundColor Yellow
Write-Host ""

Pause