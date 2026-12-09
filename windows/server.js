// Tiny local server used by the desktop (Electron) version.
// Serves the app and keeps the database in <dataDir>/shop_data.json.
const http = require('http'), fs = require('fs'), path = require('path'), cp = require('child_process');
const MIME = { '.html': 'text/html; charset=utf-8', '.js': 'application/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.ico': 'image/x-icon', '.svg': 'image/svg+xml' };

const run = (cmd, args, t) => new Promise(res => {
  cp.execFile(cmd, args, { timeout: t, windowsHide: true }, (e, so, se) => res({ code: e ? (e.code || 1) : 0, out: so || '', err: se || '' }));
});

// Is the WhatsApp desktop app installed? (classic installer or Microsoft Store version)
async function waInstalled() {
  if ((await run('reg', ['query', 'HKCR\\whatsapp'], 4000)).code === 0) return 'registry';
  if (fs.existsSync(path.join(process.env.LOCALAPPDATA || '', 'WhatsApp', 'WhatsApp.exe'))) return 'exe';
  const r = await run('powershell.exe', ['-NoProfile', '-Command', "if(Get-AppxPackage -Name '*WhatsApp*'){'yes'}"], 12000);
  if (r.out.indexOf('yes') >= 0) return 'store';
  return '';
}

// PowerShell that puts the PDF on the clipboard and pastes it once the WhatsApp window is in front.
const PS_PASTE = [
  "$ErrorActionPreference = 'Stop'",
  "Add-Type -AssemblyName System.Windows.Forms",
  'Add-Type @"',
  "using System;",
  "using System.Runtime.InteropServices;",
  "using System.Text;",
  "public class FG {",
  '  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();',
  '  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);',
  "}",
  '"@',
  "$files = New-Object System.Collections.Specialized.StringCollection",
  "[void]$files.Add($env:WA_PDF)",
  "[System.Windows.Forms.Clipboard]::SetFileDropList($files)",
  "Write-Output 'PDF copied to the clipboard'",
  "$done = $false",
  "for ($i = 0; $i -lt 48; $i++) {",
  "  Start-Sleep -Milliseconds 250",
  "  $sb = New-Object System.Text.StringBuilder 256",
  "  [void][FG]::GetWindowText([FG]::GetForegroundWindow(), $sb, 256)",
  "  if ($sb.ToString() -like '*WhatsApp*') {",
  "    Start-Sleep -Milliseconds 1500",
  "    [System.Windows.Forms.SendKeys]::SendWait('^v')",
  "    Write-Output 'Ctrl+V sent to the WhatsApp window'",
  "    $done = $true",
  "    break",
  "  }",
  "}",
  "if (-not $done) { Write-Output 'WhatsApp window was not in front - press Ctrl+V in the chat to attach the PDF' }"
].join('\r\n');

function startServer(appDir, dataDir, port, hooks) {
  hooks = hooks || {};
  fs.mkdirSync(dataDir, { recursive: true });
  const logFile = path.join(dataDir, 'whatsapp-log.txt');
  const log = m => { try { fs.appendFileSync(logFile, new Date().toISOString().replace('T', ' ').slice(0, 19) + '  ' + m + '\r\n'); } catch (e) {} };
  const db = path.join(dataDir, 'shop_data.json');
  const backup = () => {
    try {
      const d = new Date(), stamp = d.getFullYear() + String(d.getMonth() + 1).padStart(2, '0') + String(d.getDate()).padStart(2, '0');
      const bk = path.join(dataDir, 'backup_' + stamp + '.json');
      if (fs.existsSync(db) && !fs.existsSync(bk)) fs.copyFileSync(db, bk);
      fs.readdirSync(dataDir).filter(n => /^backup_\d+\.json$/.test(n)).sort().reverse().slice(14).forEach(n => fs.unlinkSync(path.join(dataDir, n)));
    } catch (e) {}
  };
  const srv = http.createServer((req, res) => {
    const p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    if (p === '/api/ping') { res.writeHead(204); return res.end(); }
    if (p === '/api/db') {
      if (req.method === 'PUT') {
        const chunks = [];
        req.on('data', c => chunks.push(c));
        req.on('end', () => {
          try {
            const text = Buffer.concat(chunks).toString('utf8');
            JSON.parse(text);
            backup();
            const tmp = db + '.tmp';
            fs.writeFileSync(tmp, text);
            fs.renameSync(tmp, db);
            res.writeHead(204); res.end();
          } catch (e) { res.writeHead(400); res.end(); }
        });
        return;
      }
      if (fs.existsSync(db)) { res.writeHead(200, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' }); return res.end(fs.readFileSync(db)); }
      res.writeHead(404); return res.end();
    }
    if (p === '/api/info') {
      res.writeHead(200, { 'content-type': 'application/json' });
      return res.end(JSON.stringify({ dataDir }));
    }
    if (p === '/api/whatsapp' && req.method === 'POST') {
      const chunks = [];
      req.on('data', c => chunks.push(c));
      req.on('end', async () => {
        let out = { ok: false, error: 'unknown error' };
        try {
          const j = JSON.parse(Buffer.concat(chunks).toString('utf8'));
          log('WhatsApp request received (number ' + String(j.phone).length + ' digits)');
          if (process.platform !== 'win32') throw new Error('this feature needs Windows');
          if (!/^\d{8,15}$/.test(String(j.phone))) throw new Error('the customer phone number is not valid');
          const dir = path.join(dataDir, 'statements');
          fs.mkdirSync(dir, { recursive: true });
          const pdf = path.join(dir, String(j.name).replace(/[^A-Za-z0-9_.-]/g, '_'));
          fs.writeFileSync(pdf, Buffer.from(String(j.pdf), 'base64'));
          log('Statement saved: ' + pdf);
          const open = hooks.openExternal || (u => Promise.reject(new Error('no way to open links')));
          const found = await waInstalled();
          log('WhatsApp app: ' + (found || 'NOT found'));
          if (found) {
            await open('whatsapp://send?phone=' + j.phone + '&text=' + encodeURIComponent(String(j.text)));
            log('whatsapp:// link opened');
            const child = cp.spawn('powershell.exe', ['-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-EncodedCommand', Buffer.from(PS_PASTE, 'utf16le').toString('base64')], { env: Object.assign({}, process.env, { WA_PDF: pdf }), windowsHide: true });
            child.stdout.on('data', d => log('paste: ' + d.toString().trim()));
            child.stderr.on('data', d => log('paste ERROR: ' + d.toString().trim()));
            child.on('error', e => log('paste could not start: ' + e.message));
            child.on('close', c => log('paste script finished (code ' + c + ')'));
            out = { ok: true };
          } else {
            await open('https://wa.me/' + j.phone + '?text=' + encodeURIComponent(String(j.text)));
            if (hooks.showItem) hooks.showItem(pdf);
            log('WhatsApp app not found: opened WhatsApp Web and showed the PDF');
            out = { ok: true, web: true };
          }
        } catch (e) { log('ERROR: ' + e.message); out = { ok: false, error: e.message }; }
        res.writeHead(200, { 'content-type': 'application/json' });
        res.end(JSON.stringify(out));
      });
      return;
    }
    const f = path.join(appDir, p === '/' ? 'index.html' : p.slice(1));
    if (!f.startsWith(appDir)) { res.writeHead(403); return res.end(); }
    fs.readFile(f, (e, d) => {
      if (e) { res.writeHead(404); return res.end(); }
      res.writeHead(200, { 'content-type': MIME[path.extname(f).toLowerCase()] || 'application/octet-stream', 'cache-control': 'no-store' });
      res.end(d);
    });
  });
  srv.listen(port, '127.0.0.1');
  return srv;
}
module.exports = { startServer };
