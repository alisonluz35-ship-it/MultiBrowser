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
        <div class="empty-icon"></div>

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
              ? "Tente pesquisar utilizando outro nome ou endereco."
              : "Crie seu primeiro perfil para abrir paginas em um ambiente persistente e separado."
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
                 Criar primeiro perfil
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
              ${pageCount === 1 ? "pagina" : "paginas"}
            </span>

            <span>
              Velocidade ${escapeHtml(profile.speed)}x
               Espelho ${profile.mirror ? "ativo" : "desativado"}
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
              
            </button>

            <button
              class="menu-button"
              data-delete="${profile.id}"
              title="Excluir perfil"
            >
              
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
            error.message || "Nao foi possvel abrir o perfil.",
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
            error.message || "Nao foi possvel fechar o perfil.",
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

          showToast("Perfil excludo.");
          await loadProfiles();
        } catch (error) {
          showToast(
            error.message || "Nao foi possvel excluir o perfil.",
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
      "Nao foi possvel carregar os perfis.",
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
      error.message || "Nao foi possvel salvar o perfil.";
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
