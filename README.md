# PartsLedger

Stock, customers, credit, returns and sales for a mobile spare parts shop.
Single-file app (`index.html`), works offline, no server needed.

## Folders

| Folder | What it is |
|---|---|
| `windows/` | Windows app: launcher (`PartsLedger.exe` / `PartsLedger.vbs`) and the Electron project that builds a real installer |
| `android/` | Installable web app (PWA) for Android phones; host it on any HTTPS static site |
| `browser/` | Just `index.html` for use in Chrome or Edge |

## Windows

- Quick start: extract `windows/` and double-click `PartsLedger.exe` (see `windows/START-HERE.txt`).
- Installer: install Node.js, then run `windows/build-installer.bat`. The installer is created in `windows/dist/`.
  The installer asks for a password; it is set in `windows/build/installer.nsh`.
- Your data is stored in a `data` folder (never commit it; it is in `.gitignore`).

## Android

See `android/README-ANDROID.txt`: upload the folder to a static host (GitHub Pages works), open the address in Chrome and choose **Install app**.

## Notes

- Do not commit shop data (`shop_data.json`) or build output (`dist/`).
- Distribute the Windows installer through GitHub **Releases**, not by committing it to the repository.
