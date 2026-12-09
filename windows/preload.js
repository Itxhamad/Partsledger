const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('shopFS', {
  pickSave: () => ipcRenderer.invoke('fs:pickSave'),
  pickOpen: () => ipcRenderer.invoke('fs:pickOpen'),
  write: (p, t) => ipcRenderer.invoke('fs:write', p, t),
  read: (p) => ipcRenderer.invoke('fs:read', p),
  openData: () => ipcRenderer.invoke('open:data')
});
