Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
d = fso.GetParentFolderName(WScript.ScriptFullName)
Set l = sh.CreateShortcut(sh.SpecialFolders("Desktop") & "\PartsLedger.lnk")
l.TargetPath = d & "\PartsLedger.exe"
l.WorkingDirectory = d
l.IconLocation = d & "\PartsLedger.exe,0"
l.Description = "PartsLedger"
l.Save
MsgBox "A 'PartsLedger' shortcut was added to your Desktop.", 64, "PartsLedger"
