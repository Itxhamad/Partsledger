' Starts the local server (hidden) and opens PartsLedger in its own window.
' Your data is stored in the "data" folder next to this file and loads automatically every time.
Option Explicit
Dim sh, fso, d, url, i, pf, pf86, la, p, args, found
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
d = fso.GetParentFolderName(WScript.ScriptFullName)
url = "http://localhost:47813/"

Function ServerUp()
  Dim h
  ServerUp = False
  On Error Resume Next
  Set h = CreateObject("MSXML2.ServerXMLHTTP.6.0")
  h.setTimeouts 500, 500, 800, 1500
  h.Open "GET", url & "api/ping", False
  h.Send
  If Err.Number = 0 Then
    If h.Status = 204 Then ServerUp = True
  End If
  On Error GoTo 0
End Function

If Not ServerUp() Then
  sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & d & "\server.ps1""", 0, False
  For i = 1 To 60
    WScript.Sleep 250
    If ServerUp() Then Exit For
  Next
End If

If ServerUp() Then
  args = " --app=" & url & " --user-data-dir=""" & d & "\data\browser"" --no-first-run --no-default-browser-check --window-size=1400,900"
Else
  ' fallback: open the file directly (you will have to pick/save the data file yourself)
  MsgBox "The automatic data storage could not start, so PartsLedger will open in manual mode (use Export to save your data).", 48, "PartsLedger"
  args = " --app=file:///" & Replace(Replace(d & "\app\index.html", "\", "/"), " ", "%20") & " --window-size=1400,900"
End If

pf = sh.ExpandEnvironmentStrings("%ProgramFiles%")
pf86 = sh.ExpandEnvironmentStrings("%ProgramFiles(x86)%")
la = sh.ExpandEnvironmentStrings("%LocalAppData%")
found = False
For Each p In Array(pf86 & "\Microsoft\Edge\Application\msedge.exe", pf & "\Microsoft\Edge\Application\msedge.exe", pf & "\Google\Chrome\Application\chrome.exe", pf86 & "\Google\Chrome\Application\chrome.exe", la & "\Google\Chrome\Application\chrome.exe")
  If fso.FileExists(p) Then
    sh.Run """" & p & """" & args, 1, False
    found = True
    Exit For
  End If
Next
If Not found Then MsgBox "Please install Microsoft Edge or Google Chrome to run PartsLedger.", 48, "PartsLedger"
