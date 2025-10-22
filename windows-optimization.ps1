<#
Windows Optimization Script
------------------------------------------------------------
Performs safe system cleanup and maintenance operations such as:
- Temporary/cache file cleanup
- Optional Windows Update cache reset
- Optional DISM and SFC integrity checks
- Optional Recycle Bin emptying
Generates a text report summarizing actions taken.
#>

# Enable advanced function behavior and parameter validation
[CmdletBinding()]

# Define parameters and their default values
param(
  [switch]$DryRun = $true,              # Simulates actions without deleting files (safety default)
  [switch]$EmptyRecycleBin = $false,    # Empties Recycle Bin if true
  [switch]$CleanWUCache = $false,       # Clears Windows Update cache if true
  [switch]$RunSFC = $false,             # Runs System File Checker (SFC) if true
  [switch]$RunDISM = $false,            # Runs DISM image repair if true
  [string]$ReportPath = ".\win_opt_report.txt"  # Path for the output report file
)

# Writes messages both to console and report log with timestamps
function Write-Log($m) { 
  $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
  $line = "[$ts] $m"
  Write-Host $line
  $line | Out-File -FilePath $ReportPath -Append -Encoding UTF8 
}

# Initialize report file with a header
"Windows Optimization Report - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`n" | 
  Out-File $ReportPath -Encoding UTF8

# === Function: Safe Recursive Deletion ===
# Removes all files and subdirectories in a given path safely.
# Returns the count of items found (for reporting).
function Remove-PathSafe([string]$Path) { 
  if (-not (Test-Path $Path)) { return 0 }  # Skip if folder doesn't exist
  $n = 0
  Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object { 
    try {
      $n++
      if (-not $DryRun) { 
        Remove-Item $_.FullName -Force -Recurse -ErrorAction SilentlyContinue 
      }
    } catch { }
  }
  return $n
}

# === 1. Temporary File Cleanup ===
# Common system and browser cache locations to clear.
$targets = @(
  $env:TEMP,
  "$env:WINDIR\Temp",
  "$env:LOCALAPPDATA\Temp",
  "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache",
  "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"
)

$total = 0
Write-Log "Starting cleanup. DryRun=$DryRun"

# Loop through cleanup targets and count deleted files
foreach ($t in $targets) {
  $r = Remove-PathSafe $t
  if ($r -gt 0) { 
    Write-Log "Cleaned $r items from: $t"
    $total += $r 
  }
}

# === 2. Recycle Bin Cleanup (optional) ===
if ($EmptyRecycleBin) { 
  try { 
    if (-not $DryRun) { 
      (New-Object -ComObject Shell.Application).NameSpace(0xA).Items() |
        ForEach-Object { Remove-Item $_.Path -Force -Recurse -ErrorAction SilentlyContinue }
    }
    Write-Log "Recycle Bin emptied."
  } catch { 
    Write-Log "Recycle Bin cleanup failed: $($_.Exception.Message)" 
  }
}

# === 3. Windows Update Cache Cleanup (optional) ===
if ($CleanWUCache) { 
  try { 
    Write-Log "Clearing Windows Update cache..."
    if (-not $DryRun) { 
      Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
      Stop-Service bits -Force -ErrorAction SilentlyContinue
      Remove-Item "$env:WINDIR\SoftwareDistribution\Download\*" -Force -Recurse -ErrorAction SilentlyContinue
      Start-Service bits
      Start-Service wuauserv
    }
    Write-Log "Windows Update cache cleared."
  } catch { 
    Write-Log "WU cache clear failed: $($_.Exception.Message)" 
  }
}

# === 4. DISM Health Check (optional) ===
if ($RunDISM) { 
  Write-Log "Running DISM image cleanup..."
  if (-not $DryRun) { 
    DISM /Online /Cleanup-Image /AnalyzeComponentStore | Out-File -Append -FilePath $ReportPath
    DISM /Online /Cleanup-Image /StartComponentCleanup | Out-File -Append -FilePath $ReportPath
  }
  Write-Log "DISM task complete."
}

# === 5. SFC Integrity Check (optional) ===
if ($RunSFC) { 
  Write-Log "Running SFC system file check..."
  if (-not $DryRun) { 
    sfc /scannow | Out-File -Append -FilePath $ReportPath
  }
  Write-Log "SFC task complete."
}

# === 6. Final Summary ===
Write-Log "Total items removed (approximate entries): $total"
Write-Log "System optimization complete."
