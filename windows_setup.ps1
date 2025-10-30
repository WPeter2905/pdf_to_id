<#
windows_setup.ps1

Run this on a fresh Windows machine (PowerShell 5+). It will:
- Check for Python in PATH (uses python or python3).
- Create and activate a virtualenv in the project folder (\venv).
- Install Python packages from requirements.txt.
- Download and extract Poppler (pdfinfo) into ./tools/poppler.
- Download Tesseract installer into ./tools and suggest how to install it.

Notes:
- Running the script does NOT silently run the Tesseract installer. You may run it manually (recommended) or install via Chocolatey if available.
- You might need to run PowerShell as Administrator for some steps (installing system-wide software or Chocolatey).
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
Write-Host "Project root: $projectRoot"

# Check for Python
$pythonCmd = (Get-Command python -ErrorAction SilentlyContinue) ? (Get-Command python).Source : $null
if (-not $pythonCmd) {
    $pythonCmd = (Get-Command python3 -ErrorAction SilentlyContinue) ? (Get-Command python3).Source : $null
}

if (-not $pythonCmd) {
    Write-Host "Python not found in PATH. Please install Python 3.9+ from https://www.python.org/downloads/ and ensure 'python' is available in PATH." -ForegroundColor Yellow
    exit 1
}

Write-Host "Using Python: $pythonCmd"

# Create virtualenv
$venvPath = Join-Path $projectRoot 'venv'
if (-not (Test-Path $venvPath)) {
    & $pythonCmd -m venv $venvPath
    Write-Host "Created virtual environment at: $venvPath"
} else {
    Write-Host "Virtual environment already exists at: $venvPath"
}

# Activate venv for the remainder of the script
$activateScript = Join-Path $venvPath 'Scripts\Activate.ps1'
if (Test-Path $activateScript) {
    . $activateScript
    Write-Host "Activated virtual environment."
} else {
    Write-Host "Could not find Activate.ps1 in venv; continuing but be aware venv may not be active." -ForegroundColor Yellow
}

# Upgrade pip and install requirements
Write-Host "Upgrading pip and installing requirements..."
python -m pip install --upgrade pip
$requirementsFile = Join-Path $projectRoot 'requirements.txt'
if (Test-Path $requirementsFile) {
    python -m pip install -r $requirementsFile
    Write-Host "Installed Python packages from requirements.txt"
} else {
    Write-Host "requirements.txt not found in project root. Skipping pip install." -ForegroundColor Yellow
}

# Create tools folder
$toolsDir = Join-Path $projectRoot 'tools'
if (-not (Test-Path $toolsDir)) { New-Item -Path $toolsDir -ItemType Directory | Out-Null }

# Download latest Poppler for Windows using GitHub API
try {
    Write-Host "Fetching latest Poppler release info from GitHub..."
    $popplerApi = 'https://api.github.com/repos/oschwartz10612/poppler-windows/releases/latest'
    $popplerRelease = Invoke-RestMethod -Uri $popplerApi -UseBasicParsing
    $asset = $popplerRelease.assets | Where-Object { $_.name -like 'Release-*.zip' } | Select-Object -First 1
    if ($null -ne $asset) {
        $popplerUrl = $asset.browser_download_url
        $popplerZip = Join-Path $toolsDir $asset.name
        Write-Host "Downloading Poppler: $popplerUrl"
        Invoke-WebRequest -Uri $popplerUrl -OutFile $popplerZip
        $popplerDest = Join-Path $toolsDir 'poppler'
        if (Test-Path $popplerDest) { Remove-Item -Recurse -Force $popplerDest }
        Expand-Archive -Path $popplerZip -DestinationPath $popplerDest
        Write-Host "Poppler extracted to: $popplerDest"
        # Optionally remove zip
        # Remove-Item $popplerZip
    } else {
        Write-Host "Could not find Poppler asset in release. Please download manually from: https://github.com/oschwartz10612/poppler-windows/releases" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Failed to download/extract Poppler: $_" -ForegroundColor Yellow
}

# Download latest Tesseract installer (UB-Mannheim builds) using GitHub API
try {
    Write-Host "Fetching latest Tesseract (UB-Mannheim) release info from GitHub..."
    $tessApi = 'https://api.github.com/repos/UB-Mannheim/tesseract/releases/latest'
    $tessRelease = Invoke-RestMethod -Uri $tessApi -UseBasicParsing
    # look for an .exe installer asset (64-bit)
    $tessAsset = $tessRelease.assets | Where-Object { $_.name -match '.*(win|win64|win32).*\.exe' } | Select-Object -First 1
    if ($null -ne $tessAsset) {
        $tessUrl = $tessAsset.browser_download_url
        $tessInstaller = Join-Path $toolsDir $tessAsset.name
        Write-Host "Downloading Tesseract installer: $tessUrl"
        Invoke-WebRequest -Uri $tessUrl -OutFile $tessInstaller
        Write-Host "Tesseract installer downloaded to: $tessInstaller"
        Write-Host "Run the downloaded installer to install Tesseract (or install via Chocolatey: 'choco install tesseract -y')." -ForegroundColor Green
    } else {
        Write-Host "Could not find a Tesseract installer in the latest release assets. You may install Tesseract manually or via Chocolatey: 'choco install tesseract -y'" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Failed to download Tesseract installer: $_" -ForegroundColor Yellow
}

# Print final instructions
Write-Host "\nSetup summary and next steps:" -ForegroundColor Cyan
Write-Host "- Python packages installed in the virtualenv at: $venvPath" -ForegroundColor Green
Write-Host "- Poppler (pdfinfo) extraction path: $(Join-Path $toolsDir 'poppler')" -ForegroundColor Green
Write-Host "- Tesseract installer (if downloaded) is in: $toolsDir (run it manually to install)" -ForegroundColor Green
Write-Host "\nTo use pdf2image on Windows you need Poppler's 'bin' folder on your PATH, for example:" -ForegroundColor Cyan
Write-Host "  Add to PATH: $(Join-Path $projectRoot 'tools\poppler\Library\bin')  (or the 'bin' folder under the extracted poppler location)" -ForegroundColor Yellow
Write-Host "Also add the Tesseract install folder (e.g. C:\Program Files\Tesseract-OCR) to PATH if you installed it." -ForegroundColor Yellow
Write-Host "\nYou can now activate the virtualenv and run your script:" -ForegroundColor Cyan
Write-Host "  .\venv\Scripts\Activate.ps1" -ForegroundColor Green
Write-Host "  python main.py" -ForegroundColor Green

Write-Host "\nIf you'd like, I can modify this script to attempt a silent install of Tesseract (needs admin rights), or to place the Poppler 'bin' folder into PATH automatically." -ForegroundColor Cyan
