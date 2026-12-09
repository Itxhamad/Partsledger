const { app, BrowserWindow, ipcMain, dialog, shell } = require('electron');
const path = require('path');
const fs = require('fs');
const { startServer } = require('./server');

const FILTERS = [{ name: 'Shop data (JSON)', extensions: ['json'] }];
const PORT = 47813;
let win;

// Where the database lives: next to the portable .exe, or in AppData for the installed version.
function dataDir() {
  if (process.env.PORTABLE_EXECUTABLE_DIR) return path.join(process.env.PORTABLE_EXECUTABLE_DIR, 'data');
  return app.isPackaged ? path.join(app.getPath('userData'), 'data') : path.join(__dirname, 'data');
}

// Earlier builds were called "Shop Manager" and kept their data in %APPDATA%\Shop Manager\data.
// If the new data folder is empty, copy the old data over so nothing is lost.
function migrateLegacy(dir) {
  try {
    const legacy = path.join(app.getPath('appData'), 'Shop Manager', 'data');
    if (fs.existsSync(path.join(dir, 'shop_data.json')) || !fs.existsSync(path.join(legacy, 'shop_data.json'))) return;
    fs.mkdirSync(dir, { recursive: true });
    for (const f of fs.readdirSync(legacy)) {
      const src = path.join(legacy, f);
      if (fs.statSync(src).isFile()) fs.copyFileSync(src, path.join(dir, f));
    }
  } catch (e) {}
}

function createWindow(url) {
  win = new BrowserWindow({
    width: 1400, height: 900, minWidth: 1000, minHeight: 650,
    backgroundColor: '#0B1220', title: 'PartsLedger', autoHideMenuBar: true,
    icon: path.join(__dirname, 'icon.ico'),
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true, nodeIntegration: false }
  });
  win.loadURL(url);
  win.webContents.setWindowOpenHandler(({ url }) => { shell.openExternal(url); return { action: 'deny' }; });
}

function launch() {
  const appDir = path.join(__dirname, 'app');
  if (app.isPackaged && !process.env.PORTABLE_EXECUTABLE_DIR) migrateLegacy(dataDir());
  let srv = startServer(appDir, dataDir(), PORT, { openExternal: u => shell.openExternal(u), showItem: p => shell.showItemInFolder(p) });
  srv.on('listening', () => createWindow('http://localhost:' + PORT + '/'));
  srv.on('error', (e) => {
    if (e.code === 'EADDRINUSE') {           // port taken by another program: use any free port
      srv = startServer(appDir, dataDir(), 0, { openExternal: u => shell.openExternal(u), showItem: p => shell.showItemInFolder(p) });
      srv.on('listening', () => createWindow('http://localhost:' + srv.address().port + '/'));
    } else { dialog.showErrorBox('PartsLedger', String(e)); app.quit(); }
  });
}

ipcMain.handle('fs:pickSave', async () => {
  const r = await dialog.showSaveDialog(win, { title: 'Save a copy of your shop data', defaultPath: 'shop_data.json', filters: FILTERS });
  return r.canceled ? null : r.filePath;
});
ipcMain.handle('fs:pickOpen', async () => {
  const r = await dialog.showOpenDialog(win, { title: 'Open a shop data file', properties: ['openFile'], filters: FILTERS });
  return r.canceled ? null : r.filePaths[0];
});
ipcMain.handle('fs:write', async (_e, p, text) => { const tmp = p + '.tmp'; fs.writeFileSync(tmp, text, 'utf8'); fs.renameSync(tmp, p); return true; });
ipcMain.handle('open:data', async () => shell.openPath(dataDir()));
ipcMain.handle('fs:read', async (_e, p) => fs.readFileSync(p, 'utf8'));

if (!app.requestSingleInstanceLock()) { app.quit(); }
else {
  app.on('second-instance', () => { if (win) { if (win.isMinimized()) win.restore(); win.focus(); } });
  app.whenReady().then(launch);
  app.on('window-all-closed', () => app.quit());
}
