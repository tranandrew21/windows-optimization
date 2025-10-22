[![Language](https://img.shields.io/badge/lang-PowerShell-1f5aa6.svg)]() [![License](https://img.shields.io/badge/license-MIT-green.svg)]() [![Status](https://img.shields.io/badge/status-active-success.svg)]()

# windows-optimization
Safe, opt-in Windows housekeeping for performance

## How to Run
```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\windows-optimization.ps1 -DryRun
.\windows-optimization.ps1 -DryRun:$false -EmptyRecycleBin -CleanWUCache -ReportPath .\win_opt_report.txt
```
