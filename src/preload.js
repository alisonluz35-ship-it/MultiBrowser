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
