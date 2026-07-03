' Launch-Tuchy.vbs
' Silent launcher — runs Tuchy.ps1 without a visible console window.
' The PowerShell script self-elevates to Administrator (UAC prompt will appear).

Set fso = CreateObject("Scripting.FileSystemObject")
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
psScript  = scriptDir & "\Tuchy.ps1"

Set shell = CreateObject("WScript.Shell")
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & psScript & """", 0, False
