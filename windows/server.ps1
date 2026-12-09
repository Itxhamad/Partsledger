# PartsLedger local server (started automatically by PartsLedger.vbs).
# Serves the app and keeps your database in the "data" folder next to this file.
$ErrorActionPreference = 'Stop'
$port = 47813
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir = [System.IO.Path]::GetFullPath((Join-Path $root 'app'))
$dataDir = Join-Path $root 'data'
New-Item -ItemType Directory -Force -Path $dataDir | Out-Null
$db = Join-Path $dataDir 'shop_data.json'
$mime = @{ '.html'='text/html; charset=utf-8'; '.js'='application/javascript'; '.css'='text/css'; '.json'='application/json'; '.png'='image/png'; '.ico'='image/x-icon'; '.svg'='image/svg+xml' }

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try { $listener.Start() } catch { exit 2 }   # port busy: another copy is already running

$started = Get-Date; $last = $started; $tick = $started; $seen = $false
$ar = $listener.BeginGetContext($null, $null)
while ($true) {
  if ($ar.AsyncWaitHandle.WaitOne(1000)) {
    $ctx = $listener.EndGetContext($ar)
    $ar = $listener.BeginGetContext($null, $null)
    $res = $ctx.Response
    try {
      $req = $ctx.Request
      $last = Get-Date
      $path = [System.Uri]::UnescapeDataString($req.Url.AbsolutePath)
      if ($path -eq '/api/ping') {
        $seen = $true
        $res.StatusCode = 204
      }
      elseif ($path -eq '/api/db') {
        if ($req.HttpMethod -eq 'PUT') {
          $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $text = $reader.ReadToEnd()
          $reader.Close()
          if (-not $text.TrimStart().StartsWith('{')) {
            $res.StatusCode = 400
          } else {
            # one backup per day, keep the last 14
            $bk = Join-Path $dataDir ('backup_' + (Get-Date -Format 'yyyyMMdd') + '.json')
            if ((Test-Path $db) -and (-not (Test-Path $bk))) { Copy-Item $db $bk }
            Get-ChildItem $dataDir -Filter 'backup_*.json' | Sort-Object Name -Descending | Select-Object -Skip 14 | Remove-Item -Force
            $tmp = $db + '.tmp'
            [System.IO.File]::WriteAllText($tmp, $text, (New-Object System.Text.UTF8Encoding($false)))
            Move-Item -Force $tmp $db
            $res.StatusCode = 204
          }
        }
        elseif (Test-Path $db) {
          $bytes = [System.IO.File]::ReadAllBytes($db)
          $res.ContentType = 'application/json; charset=utf-8'
          $res.ContentLength64 = $bytes.Length
          $res.OutputStream.Write($bytes, 0, $bytes.Length)
        }
        else { $res.StatusCode = 404 }
      }
      elseif ($path -eq '/api/info') {
        $o = [System.Text.Encoding]::UTF8.GetBytes('{"dataDir":"' + ($dataDir -replace '\\', '\\') + '"}')
        $res.ContentType = 'application/json'
        $res.ContentLength64 = $o.Length
        $res.OutputStream.Write($o, 0, $o.Length)
      }
      elseif ($path -eq '/api/whatsapp' -and $req.HttpMethod -eq 'POST') {
        # open the WhatsApp desktop app on the customer's chat and attach the statement PDF
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $text = $reader.ReadToEnd()
        $reader.Close()
        $j = $text | ConvertFrom-Json
        $ok = $false
        if ([string]$j.phone -match '^\d{8,15}$') {
          $stDir = Join-Path $dataDir 'statements'
          New-Item -ItemType Directory -Force -Path $stDir | Out-Null
          $safe = ([string]$j.name) -replace '[^A-Za-z0-9_.-]', '_'
          $pdfPath = Join-Path $stDir $safe
          [System.IO.File]::WriteAllBytes($pdfPath, [System.Convert]::FromBase64String([string]$j.pdf))
          $msgFile = Join-Path $stDir 'message.txt'
          [System.IO.File]::WriteAllText($msgFile, [string]$j.text, (New-Object System.Text.UTF8Encoding($false)))
          $waScript = Join-Path $root 'wa.ps1'
          Start-Process -WindowStyle Hidden -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $waScript + '"'), '-Phone', [string]$j.phone, '-MsgFile', ('"' + $msgFile + '"'), '-Pdf', ('"' + $pdfPath + '"'))
          $ok = $true
        }
        $out = [System.Text.Encoding]::UTF8.GetBytes($(if ($ok) { '{"ok":true}' } else { '{"ok":false}' }))
        $res.ContentType = 'application/json'
        $res.ContentLength64 = $out.Length
        $res.OutputStream.Write($out, 0, $out.Length)
      }
      else {
        $rel = $path.TrimStart('/')
        if ($rel -eq '') { $rel = 'index.html' }
        $file = [System.IO.Path]::GetFullPath((Join-Path $appDir $rel))
        if ($file.StartsWith($appDir) -and (Test-Path $file -PathType Leaf)) {
          $bytes = [System.IO.File]::ReadAllBytes($file)
          $ext = [System.IO.Path]::GetExtension($file).ToLower()
          if ($mime.ContainsKey($ext)) { $res.ContentType = $mime[$ext] }
          $res.ContentLength64 = $bytes.Length
          $res.OutputStream.Write($bytes, 0, $bytes.Length)
        }
        else { $res.StatusCode = 404 }
      }
    }
    catch { try { $res.StatusCode = 500 } catch {} }
    finally { try { $res.Close() } catch {} }
  }
  $now = Get-Date
  if (($now - $tick).TotalSeconds -gt 8) { $last = $now }   # the computer was asleep: do not quit
  $tick = $now
  # quit shortly after the app window is closed (the page pings every 5 seconds)
  if ($seen -and (($now - $last).TotalSeconds -gt 25)) { break }
  if ((-not $seen) -and (($now - $started).TotalSeconds -gt 120)) { break }
}
$listener.Stop()
