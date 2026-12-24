# Installs or updates Ramble for the current user: irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue' # the progress bar makes downloads crawl
    $folder = "$env:LOCALAPPDATA\Programs\Ramble"
    $exe = "$folder\Ramble.exe"

    Write-Host 'Downloading Ramble...'
    New-Item -ItemType Directory -Force $folder | Out-Null
    Invoke-WebRequest https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe -OutFile "$exe.new" -UseBasicParsing

    Get-Process Ramble -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process $_ -Force; $_.WaitForExit() }
    Move-Item "$exe.new" $exe -Force

    $link = (New-Object -ComObject WScript.Shell).CreateShortcut("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Ramble.lnk")
    $link.TargetPath = $exe
    $link.Save()

    Start-Process $exe
    Write-Host 'Ramble is installed. Find it in the Start menu.'
}
