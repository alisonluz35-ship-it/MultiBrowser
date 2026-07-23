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
              Â· velocidade ${profile.speed}x
              Â· espelhamento
              ${profile.mirror ? "ativado" : "desativado"}
            </p>

            <p>
              ${isRunning ? "ðŸŸ¢ Aberto" : "âšª Fechado"}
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
