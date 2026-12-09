# Opens the WhatsApp desktop app on the customer's chat and attaches the statement PDF.
# Started by PartsLedger when you press the WhatsApp button on a statement.
# A short log of what happened is written next to the PDF (whatsapp-log.txt).
param([string]$Phone, [string]$MsgFile, [string]$Pdf)
$log = Join-Path (Split-Path -Parent $Pdf) 'whatsapp-log.txt'
function Log($m) { try { Add-Content -Path $log -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $m) } catch {} }

try {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public class FG {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
}
"@
  $msg = [System.IO.File]::ReadAllText($MsgFile, [System.Text.Encoding]::UTF8)

  # 1) put the PDF on the clipboard as a file (the same as pressing Ctrl+C on it in Explorer)
  $files = New-Object System.Collections.Specialized.StringCollection
  [void]$files.Add($Pdf)
  [System.Windows.Forms.Clipboard]::SetFileDropList($files)
  Log 'PDF copied to the clipboard'

  # 2) find the WhatsApp desktop app (Microsoft Store version or the classic installer)
  $found = ''
  if (Test-Path 'Registry::HKEY_CLASSES_ROOT\whatsapp') { $found = 'registry' }
  elseif (Test-Path (Join-Path $env:LOCALAPPDATA 'WhatsApp\WhatsApp.exe')) { $found = 'exe' }
  else { try { if (Get-AppxPackage -Name '*WhatsApp*') { $found = 'store' } } catch {} }
  if ($found -ne '') { Log ('WhatsApp app found (' + $found + ')') } else { Log 'WhatsApp app NOT found' }

  if ($found -ne '') {
    # 3) open the customer's chat with the message typed in
    Start-Process ('whatsapp://send?phone=' + $Phone + '&text=' + [System.Uri]::EscapeDataString($msg))
    Log 'whatsapp:// link opened'
    # 4) when the WhatsApp window is in front, paste the file so it appears ready to send
    $pasted = $false
    for ($i = 0; $i -lt 48; $i++) {
      Start-Sleep -Milliseconds 250
      $sb = New-Object System.Text.StringBuilder 256
      [void][FG]::GetWindowText([FG]::GetForegroundWindow(), $sb, 256)
      if ($sb.ToString() -like '*WhatsApp*') {
        Start-Sleep -Milliseconds 1500
        [System.Windows.Forms.SendKeys]::SendWait('^v')
        $pasted = $true
        Log 'Ctrl+V sent to the WhatsApp window'
        break
      }
    }
    if (-not $pasted) { Log 'WhatsApp window was not in front - press Ctrl+V in the chat to attach the PDF' }
  }
  else {
    # no desktop app: open WhatsApp Web and show the PDF so it can be attached by hand
    Start-Process ('https://wa.me/' + $Phone + '?text=' + [System.Uri]::EscapeDataString($msg))
    Start-Process 'explorer.exe' -ArgumentList ('/select,"' + $Pdf + '"')
    Log 'Opened WhatsApp Web and showed the PDF in Explorer'
  }
}
catch { Log ('ERROR: ' + $_.Exception.Message) }
