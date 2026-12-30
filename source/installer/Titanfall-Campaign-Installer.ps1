[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall', 'Verify')]
    [string]$Action = 'Install',
    [string]$GamePathOverride,
    [string]$InstallRootOverride,
    [string]$DesktopOverride,
    [string]$TestRoot,
    [switch]$SkipRegistry,
    [switch]$NonInteractive,
    [switch]$NoPause,
    [switch]$DryRun
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:PackageRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:PayloadRoot = Join-Path $script:PackageRoot 'Payload\Icepick'
$script:ManifestPath = Join-Path $script:PackageRoot 'PAYLOAD_MANIFEST.json'
$script:ProductName = 'CampaignEnemyMultiplier'
$script:RegistryPath = 'HKCU:\SOFTWARE\TitanfallIcepick'
$script:RegistryValue = 'InstallPath'
$script:LogPath = $null
$script:SelfPath = $MyInvocation.MyCommand.Path

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function ConvertTo-QuotedProcessArgument {
    param([string]$Value)
    if ($Value -notmatch '[\s"]') { return $Value }
    return '"' + ($Value -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

function Restart-ElevatedIfNeeded {
    if ($TestRoot -or $DryRun -or $Action -eq 'Verify' -or (Test-IsAdministrator)) { return }
    $arguments = New-Object Collections.Generic.List[string]
    foreach ($value in @('-NoProfile','-ExecutionPolicy','Bypass','-File',$script:SelfPath,'-Action',$Action)) { $arguments.Add($value) }
    foreach ($pair in @(
        @('-GamePathOverride',$GamePathOverride),
        @('-InstallRootOverride',$InstallRootOverride),
        @('-DesktopOverride',$DesktopOverride)
    )) {
        if (-not [string]::IsNullOrWhiteSpace([string]$pair[1])) { $arguments.Add([string]$pair[0]); $arguments.Add([string]$pair[1]) }
    }
    if ($SkipRegistry) { $arguments.Add('-SkipRegistry') }
    if ($NonInteractive) { $arguments.Add('-NonInteractive') }
    if ($NoPause) { $arguments.Add('-NoPause') }
    $argumentLine = ($arguments | ForEach-Object { ConvertTo-QuotedProcessArgument $_ }) -join ' '
    Write-Host '[INFO] Requesting administrator permission for the game-adjacent install.'
    $child = Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argumentLine -Wait -PassThru
    exit $child.ExitCode
}

function Write-Status {
    param([string]$Message, [ValidateSet('INFO','OK','WARN','ERROR')][string]$Level = 'INFO')
    $line = '[{0}] {1}' -f $Level, $Message
    Write-Host $line
    if ($script:LogPath -and -not $DryRun) {
        Add-Content -LiteralPath $script:LogPath -Value ('{0:u} {1}' -f (Get-Date), $line) -Encoding UTF8
    }
}

function Pause-IfNeeded {
    if (-not $NoPause -and -not $NonInteractive) {
        Write-Host ''
        Read-Host 'Press Enter to close' | Out-Null
    }
}

function Get-FullPath {
    param([Parameter(Mandatory=$true)][string]$Path)
    return [IO.Path]::GetFullPath($Path).TrimEnd('\')
}

function Test-IsChildPath {
    param([string]$Child, [string]$Parent)
    $childFull = (Get-FullPath $Child) + '\'
    $parentFull = (Get-FullPath $Parent) + '\'
    return $childFull.StartsWith($parentFull, [StringComparison]::OrdinalIgnoreCase)
}

function Get-Layout {
    param([string]$ResolvedGameExe)
    if ($TestRoot) {
        $testBase = Get-FullPath $TestRoot
        $productRoot = Join-Path $testBase $script:ProductName
        $desktop = if ($DesktopOverride) { Get-FullPath $DesktopOverride } else { Join-Path $testBase 'OneDrive - Test User\Desktop' }
        $script:SkipRegistry = $true
    } else {
        if ($InstallRootOverride) {
            $productRoot = Get-FullPath $InstallRootOverride
        } elseif ($ResolvedGameExe) {
            $gameRoot = Split-Path -Parent $ResolvedGameExe
            $productRoot = Join-Path $gameRoot 'tools\CampaignEnemyMultiplier-Playtest'
        } else {
            throw 'A validated Titanfall 2 path is required to select the install directory.'
        }
        $desktop = if ($DesktopOverride) { Get-FullPath $DesktopOverride } else { [Environment]::GetFolderPath('DesktopDirectory') }
    }

    [pscustomobject]@{
        ProductRoot = Get-FullPath $productRoot
        InstallRoot = Get-FullPath (Join-Path $productRoot 'Icepick')
        BackupRoot = Get-FullPath (Join-Path $productRoot 'Backups')
        LogRoot = Get-FullPath (Join-Path $productRoot 'InstallerLogs')
        StatePath = Get-FullPath (Join-Path $productRoot 'install-state.json')
        Desktop = Get-FullPath $desktop
        ShortcutPath = Get-FullPath (Join-Path $desktop 'Titanfall 2 Campaign Playtest.lnk')
    }
}

function Assert-SafeLayout {
    param($Layout)
    if (-not (Test-IsChildPath $Layout.InstallRoot $Layout.ProductRoot)) { throw 'Install directory escaped the product root.' }
    if (-not (Test-IsChildPath $Layout.BackupRoot $Layout.ProductRoot)) { throw 'Backup directory escaped the product root.' }
    if (-not (Test-IsChildPath $Layout.LogRoot $Layout.ProductRoot)) { throw 'Log directory escaped the product root.' }
    if ([string]::IsNullOrWhiteSpace($Layout.ProductRoot) -or $Layout.ProductRoot.Length -lt 8) { throw 'Refusing an unsafe product root.' }
}

function Test-GamePath {
    param([string]$Candidate)
    if ([string]::IsNullOrWhiteSpace($Candidate)) { return $null }
    $expanded = [Environment]::ExpandEnvironmentVariables($Candidate.Trim().Trim('"'))
    if (Test-Path -LiteralPath $expanded -PathType Leaf) {
        if ([IO.Path]::GetFileName($expanded) -ne 'Titanfall2.exe') { return $null }
        $root = Split-Path -Parent $expanded
    } else {
        $root = $expanded
    }
    try { $root = Get-FullPath $root } catch { return $null }
    $required = @(
        (Join-Path $root 'Titanfall2.exe'),
        (Join-Path $root 'r2'),
        (Join-Path $root 'vpk'),
        (Join-Path $root 'platform'),
        (Join-Path $root 'bin\x64_retail\tier0.dll'),
        (Join-Path $root 'bin\x64_retail\client.dll')
    )
    foreach ($item in $required) { if (-not (Test-Path -LiteralPath $item)) { return $null } }
    return Join-Path $root 'Titanfall2.exe'
}

function Get-SteamLibraries {
    $roots = New-Object Collections.Generic.List[string]
    $steamKeys = @(
        'HKCU:\SOFTWARE\Valve\Steam',
        'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam',
        'HKLM:\SOFTWARE\Valve\Steam'
    )
    foreach ($key in $steamKeys) {
        try {
            $props = Get-ItemProperty -LiteralPath $key -ErrorAction Stop
            foreach ($name in @('SteamPath','InstallPath')) {
                if ($props.$name) { $roots.Add([string]$props.$name) }
            }
        } catch {}
    }
    $seen = @{}
    $result = New-Object Collections.Generic.List[string]
    foreach ($root in $roots) {
        try { $full = Get-FullPath $root } catch { continue }
        if (-not $seen.ContainsKey($full)) { $seen[$full] = $true; $result.Add($full) }
        $vdf = Join-Path $full 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            foreach ($line in Get-Content -LiteralPath $vdf -ErrorAction SilentlyContinue) {
                if ($line -match '^\s*"path"\s*"(.+)"') {
                    $library = $Matches[1] -replace '\\\\','\'
                    try { $library = Get-FullPath $library } catch { continue }
                    if (-not $seen.ContainsKey($library)) { $seen[$library] = $true; $result.Add($library) }
                }
            }
        }
    }
    return $result
}

function Select-TitanfallExecutable {
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        if ($TestRoot -and $env:TF2_INSTALLER_PICKER_TEST_SELECTION) {
            return [pscustomobject]@{
                Available = $true
                Canceled = $false
                SelectedPath = [string]$env:TF2_INSTALLER_PICKER_TEST_SELECTION
                ErrorMessage = $null
            }
        }

        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Title = 'Select Titanfall2.exe'
        $dialog.Filter = 'Titanfall 2 executable (Titanfall2.exe)|Titanfall2.exe|Executable files (*.exe)|*.exe|All files (*.*)|*.*'
        $dialog.FileName = 'Titanfall2.exe'
        $dialog.CheckFileExists = $true
        $dialog.CheckPathExists = $true
        $dialog.Multiselect = $false
        $dialog.RestoreDirectory = $true
        $result = $dialog.ShowDialog()
        if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
            return [pscustomobject]@{
                Available = $true
                Canceled = $false
                SelectedPath = $dialog.FileName
                ErrorMessage = $null
            }
        }
        return [pscustomobject]@{
            Available = $true
            Canceled = $true
            SelectedPath = $null
            ErrorMessage = $null
        }
    } catch {
        return [pscustomobject]@{
            Available = $false
            Canceled = $false
            SelectedPath = $null
            ErrorMessage = $_.Exception.Message
        }
    }
}

function Find-GamePath {
    param([string]$Override)
    if ($Override) {
        $validated = Test-GamePath $Override
        if (-not $validated) { throw "The supplied Titanfall 2 path is invalid: $Override" }
        return $validated
    }

    if ($TestRoot -and $env:TF2_INSTALLER_FORCE_PICKER -eq '1') {
        $picker = Select-TitanfallExecutable
        if (-not $picker.Available) { throw "The Windows file picker was unavailable during the isolated picker test: $($picker.ErrorMessage)" }
        $validated = Test-GamePath ([string]$picker.SelectedPath)
        if (-not $validated) { throw 'The isolated picker test returned an invalid Titanfall 2 installation.' }
        Write-Status "Selected Titanfall 2 through the Windows file picker: $validated" 'OK'
        return $validated
    }

    if (-not $SkipRegistry) {
        try {
            $existing = (Get-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -ErrorAction Stop).$($script:RegistryValue)
            $validated = Test-GamePath ([string]$existing)
            if ($validated) { return $validated }
        } catch {}
    }

    foreach ($library in Get-SteamLibraries) {
        $manifest = Join-Path $library 'steamapps\appmanifest_1237970.acf'
        if (Test-Path -LiteralPath $manifest) {
            $content = Get-Content -LiteralPath $manifest -Raw -ErrorAction SilentlyContinue
            if ($content -match '"installdir"\s*"([^"]+)"') {
                $validated = Test-GamePath (Join-Path $library ('steamapps\common\' + $Matches[1]))
                if ($validated) { return $validated }
            }
        }
        foreach ($name in @('Titanfall2','Titanfall 2')) {
            $validated = Test-GamePath (Join-Path $library ('steamapps\common\' + $name))
            if ($validated) { return $validated }
        }
    }

    $uninstallRoots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($root in $uninstallRoots) {
        foreach ($entry in Get-ItemProperty -Path $root -ErrorAction SilentlyContinue) {
            if (($entry.DisplayName -as [string]) -match 'Titanfall\s*2') {
                foreach ($candidate in @($entry.InstallLocation, $entry.DisplayIcon)) {
                    $validated = Test-GamePath ([string]$candidate)
                    if ($validated) { return $validated }
                }
            }
        }
    }

    $driveRoots = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Za-z]:\\$' } | Select-Object -ExpandProperty Root
    $suffixes = @(
        'Games\Titanfall 2',
        'Games\Titanfall2',
        'Program Files (x86)\Steam\steamapps\common\Titanfall2',
        'Program Files (x86)\Steam\steamapps\common\Titanfall 2',
        'Program Files\EA Games\Titanfall 2',
        'Program Files\Origin Games\Titanfall 2',
        'Program Files (x86)\Origin Games\Titanfall 2'
    )
    foreach ($drive in $driveRoots) {
        foreach ($suffix in $suffixes) {
            $validated = Test-GamePath (Join-Path $drive $suffix)
            if ($validated) { return $validated }
        }
    }

    if ($NonInteractive) { throw 'Titanfall 2 was not found. Supply -GamePathOverride.' }

    while ($true) {
        $picker = Select-TitanfallExecutable
        if ($picker.Available) {
            if ($picker.Canceled) { throw 'Titanfall 2 selection was canceled; nothing was installed.' }
            $validated = Test-GamePath ([string]$picker.SelectedPath)
            if ($validated) {
                Write-Status "Selected Titanfall 2 through the Windows file picker: $validated" 'OK'
                return $validated
            }
            [System.Windows.Forms.MessageBox]::Show(
                'That executable is not inside a complete Titanfall 2 installation. Select Titanfall2.exe from the game folder.',
                'Titanfall 2 Campaign Playtest',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            ) | Out-Null
            continue
        }

        Write-Warning "The Windows file picker could not open: $($picker.ErrorMessage)"
        while ($true) {
            $manual = Read-Host 'Paste the Titanfall 2 folder or Titanfall2.exe path'
            $validated = Test-GamePath $manual
            if ($validated) { return $validated }
            Write-Warning 'That folder does not contain a complete Titanfall 2 installation.'
        }
    }
}

function Read-PayloadManifest {
    if (-not (Test-Path -LiteralPath $script:ManifestPath -PathType Leaf)) { throw 'PAYLOAD_MANIFEST.json is missing.' }
    $manifest = Get-Content -LiteralPath $script:ManifestPath -Raw | ConvertFrom-Json
    if (-not $manifest.Files -or $manifest.Files.Count -lt 1) { throw 'Payload manifest contains no files.' }
    return $manifest
}

function Test-ManifestTree {
    param([string]$Root, $Manifest, [switch]$RejectUnexpected)
    $rootFull = Get-FullPath $Root
    foreach ($entry in $Manifest.Files) {
        $relative = ([string]$entry.Path).Replace('/', '\')
        $file = Get-FullPath (Join-Path $rootFull $relative)
        if (-not (Test-IsChildPath $file $rootFull)) { throw "Unsafe manifest path: $relative" }
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Payload file is missing: $relative" }
        $item = Get-Item -LiteralPath $file
        if ([int64]$item.Length -ne [int64]$entry.Length) { throw "Payload length mismatch: $relative" }
        $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash
        if ($hash -ne [string]$entry.Sha256) { throw "Payload hash mismatch: $relative" }
    }
    if ($RejectUnexpected) {
        $expected = @{}
        foreach ($entry in $Manifest.Files) { $expected[([string]$entry.Path).Replace('/', '\').ToLowerInvariant()] = $true }
        foreach ($file in Get-ChildItem -LiteralPath $rootFull -Recurse -File) {
            $relative = $file.FullName.Substring($rootFull.Length).TrimStart('\').ToLowerInvariant()
            if (-not $expected.ContainsKey($relative)) { throw "Unexpected file in installed payload: $relative" }
        }
    }
}

function Assert-AppsClosed {
    if ($TestRoot -or $DryRun) { return }
    $running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in @('Titanfall2','Titanfall-2-Icepick') }
    if ($running) { throw 'Close Titanfall 2 and Icepick before installing or uninstalling.' }
}

function Get-RegistrySnapshot {
    $present = $false
    $value = $null
    if (-not $SkipRegistry) {
        try {
            $value = (Get-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -ErrorAction Stop).$($script:RegistryValue)
            $present = $true
        } catch {}
    }
    return [pscustomobject]@{ Present = $present; Value = $value }
}

function Set-IcepickGamePath {
    param([string]$GameExe)
    if ($SkipRegistry) { return }
    if (-not (Test-Path -LiteralPath $script:RegistryPath)) { New-Item -Path $script:RegistryPath -Force | Out-Null }
    New-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -Value $GameExe -PropertyType String -Force | Out-Null
}

function Restore-IcepickGamePath {
    param($State)
    if ($SkipRegistry -or -not $State.RegistryWritten) { return }
    $current = $null
    try { $current = (Get-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -ErrorAction Stop).$($script:RegistryValue) } catch {}
    if ($current -ne $State.GameExe) {
        Write-Status 'Registry InstallPath changed after installation; leaving it untouched.' 'WARN'
        return
    }
    if ($State.PreviousInstallPathPresent) {
        New-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -Value ([string]$State.PreviousInstallPath) -PropertyType String -Force | Out-Null
    } else {
        Remove-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -ErrorAction SilentlyContinue
    }
}

function New-Shortcut {
    param([string]$ShortcutPath, [string]$TargetPath, [string]$WorkingDirectory)
    $parent = Split-Path -Parent $ShortcutPath
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($ShortcutPath)
    $shortcut.TargetPath = $TargetPath
    $shortcut.WorkingDirectory = $WorkingDirectory
    $shortcut.Description = 'Launch Titanfall 2 Campaign Playtest'
    $customIcon = Join-Path $WorkingDirectory 'campaign-playtest.ico'
    $shortcut.IconLocation = if (Test-Path -LiteralPath $customIcon -PathType Leaf) { "$customIcon,0" } else { $TargetPath }
    $shortcut.Save()
}

function Start-InstalledIcepick {
    param($Layout)
    $executable = Join-Path $Layout.InstallRoot 'Titanfall-2-Icepick.exe'
    if (-not (Test-Path -LiteralPath $executable -PathType Leaf)) { throw "Installed Icepick executable is missing: $executable" }

    if ($TestRoot) {
        if ($env:TF2_INSTALLER_LAUNCH_TEST_MARKER) {
            Set-Content -LiteralPath $env:TF2_INSTALLER_LAUNCH_TEST_MARKER -Value $executable -Encoding UTF8
            Write-Status 'Recorded the isolated automatic-launch test.' 'OK'
        }
        return
    }
    if ($DryRun) { return }

    try {
        $process = Start-Process -FilePath $executable -WorkingDirectory $Layout.InstallRoot -PassThru -ErrorAction Stop
        Write-Status "Launched Icepick (process $($process.Id))." 'OK'
    } catch {
        throw "Installation succeeded, but Icepick could not be launched automatically. Use the desktop shortcut. $($_.Exception.Message)"
    }
}

function New-BackupDirectory {
    param($Layout, [string]$Reason)
    if (-not (Test-Path -LiteralPath $Layout.BackupRoot)) { New-Item -ItemType Directory -Path $Layout.BackupRoot -Force | Out-Null }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $path = Join-Path $Layout.BackupRoot ($stamp + '-' + $Reason)
    New-Item -ItemType Directory -Path $path | Out-Null
    return $path
}

function Invoke-Install {
    param($Layout, [string]$ResolvedGameExe)
    Assert-AppsClosed
    $manifest = Read-PayloadManifest
    Test-ManifestTree -Root $script:PayloadRoot -Manifest $manifest -RejectUnexpected
    $gameExe = if ($ResolvedGameExe) { $ResolvedGameExe } else { Find-GamePath $GamePathOverride }
    Write-Status "Validated Titanfall 2 at $gameExe" 'OK'
    Write-Status "Validated $($manifest.Files.Count) packaged files against SHA-256 manifest." 'OK'
    if ($DryRun) {
        Write-Status "Dry run: would install Icepick to $($Layout.InstallRoot)"
        Write-Status "Dry run: would create shortcut at $($Layout.ShortcutPath)"
        return
    }

    foreach ($dir in @($Layout.ProductRoot, $Layout.LogRoot)) { if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null } }
    $script:LogPath = Join-Path $Layout.LogRoot ('install-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    Write-Status 'Beginning transactional install.'

    $oldState = $null
    if (Test-Path -LiteralPath $Layout.StatePath) {
        try { $oldState = Get-Content -LiteralPath $Layout.StatePath -Raw | ConvertFrom-Json } catch { Write-Status 'Existing state file was unreadable; it will be preserved in the reinstall backup.' 'WARN' }
    }
    $registryBefore = Get-RegistrySnapshot
    if ($oldState -and $oldState.RegistryWritten) {
        $previousPresent = [bool]$oldState.PreviousInstallPathPresent
        $previousValue = $oldState.PreviousInstallPath
    } else {
        $previousPresent = [bool]$registryBefore.Present
        $previousValue = $registryBefore.Value
    }

    $stage = Join-Path $Layout.ProductRoot ('.staging-' + [guid]::NewGuid().ToString('N'))
    $backup = $null
    $installedNewPayload = $false
    try {
        New-Item -ItemType Directory -Path $stage | Out-Null
        foreach ($item in Get-ChildItem -LiteralPath $script:PayloadRoot -Force) {
            Copy-Item -LiteralPath $item.FullName -Destination $stage -Recurse -Force
        }
        Test-ManifestTree -Root $stage -Manifest $manifest -RejectUnexpected
        Write-Status 'Staged payload passed verification.' 'OK'

        if ((Test-Path -LiteralPath $Layout.InstallRoot) -or (Test-Path -LiteralPath $Layout.ShortcutPath) -or (Test-Path -LiteralPath $Layout.StatePath)) {
            $backup = New-BackupDirectory -Layout $Layout -Reason 'reinstall'
            if (Test-Path -LiteralPath $Layout.InstallRoot) { Move-Item -LiteralPath $Layout.InstallRoot -Destination (Join-Path $backup 'Icepick') }
            if (Test-Path -LiteralPath $Layout.ShortcutPath) { Move-Item -LiteralPath $Layout.ShortcutPath -Destination (Join-Path $backup 'Titanfall 2 Campaign Playtest.lnk') }
            if (Test-Path -LiteralPath $Layout.StatePath) { Copy-Item -LiteralPath $Layout.StatePath -Destination (Join-Path $backup 'install-state.json') }
            Write-Status "Preserved the previous installation at $backup" 'OK'
        }

        Move-Item -LiteralPath $stage -Destination $Layout.InstallRoot
        $installedNewPayload = $true
        Set-IcepickGamePath -GameExe $gameExe
        New-Shortcut -ShortcutPath $Layout.ShortcutPath -TargetPath (Join-Path $Layout.InstallRoot 'Titanfall-2-Icepick.exe') -WorkingDirectory $Layout.InstallRoot

        $state = [ordered]@{
            SchemaVersion = 1
            InstalledUtc = (Get-Date).ToUniversalTime().ToString('o')
            InstallRoot = $Layout.InstallRoot
            ShortcutPath = $Layout.ShortcutPath
            GameExe = $gameExe
            RegistryWritten = (-not [bool]$SkipRegistry)
            PreviousInstallPathPresent = $previousPresent
            PreviousInstallPath = $previousValue
            PayloadManifestSha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $script:ManifestPath).Hash
        }
        $state | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $Layout.StatePath -Encoding UTF8
        Test-ManifestTree -Root $Layout.InstallRoot -Manifest $manifest -RejectUnexpected
        Write-Status "Installed successfully at $($Layout.InstallRoot)" 'OK'
        Write-Status "Launch with $($Layout.ShortcutPath)" 'OK'
    } catch {
        Write-Status $_.Exception.Message 'ERROR'
        if (Test-Path -LiteralPath $stage) {
            $failed = New-BackupDirectory -Layout $Layout -Reason 'failed-staging'
            Move-Item -LiteralPath $stage -Destination (Join-Path $failed 'Icepick-staging') -ErrorAction SilentlyContinue
        }
        if ($installedNewPayload -and (Test-Path -LiteralPath $Layout.InstallRoot)) {
            $failed = New-BackupDirectory -Layout $Layout -Reason 'failed-install'
            Move-Item -LiteralPath $Layout.InstallRoot -Destination (Join-Path $failed 'Icepick') -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $Layout.ShortcutPath) {
                Move-Item -LiteralPath $Layout.ShortcutPath -Destination (Join-Path $failed 'Titanfall 2 Campaign Playtest.lnk') -ErrorAction SilentlyContinue
            }
        }
        if ($backup) {
            if (Test-Path -LiteralPath (Join-Path $backup 'Icepick')) {
                Move-Item -LiteralPath (Join-Path $backup 'Icepick') -Destination $Layout.InstallRoot
            }
            if (Test-Path -LiteralPath (Join-Path $backup 'Titanfall 2 Campaign Playtest.lnk')) {
                Move-Item -LiteralPath (Join-Path $backup 'Titanfall 2 Campaign Playtest.lnk') -Destination $Layout.ShortcutPath
            }
            if (Test-Path -LiteralPath (Join-Path $backup 'install-state.json')) {
                Copy-Item -LiteralPath (Join-Path $backup 'install-state.json') -Destination $Layout.StatePath -Force
            }
            Write-Status 'Restored the previous installation after failure.' 'WARN'
        } elseif (Test-Path -LiteralPath $Layout.StatePath) {
            Move-Item -LiteralPath $Layout.StatePath -Destination (Join-Path (New-BackupDirectory -Layout $Layout -Reason 'failed-state') 'install-state.json') -ErrorAction SilentlyContinue
        }
        if (-not $SkipRegistry) {
            if ($registryBefore.Present) {
                if (-not (Test-Path -LiteralPath $script:RegistryPath)) { New-Item -Path $script:RegistryPath -Force | Out-Null }
                New-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -Value ([string]$registryBefore.Value) -PropertyType String -Force | Out-Null
            } else {
                Remove-ItemProperty -LiteralPath $script:RegistryPath -Name $script:RegistryValue -ErrorAction SilentlyContinue
            }
        }
        throw
    }

    Start-InstalledIcepick -Layout $Layout
}

function Invoke-Verify {
    param($Layout)
    $manifest = Read-PayloadManifest
    if (-not (Test-Path -LiteralPath $Layout.InstallRoot -PathType Container)) { throw "No installation exists at $($Layout.InstallRoot)" }
    Test-ManifestTree -Root $Layout.InstallRoot -Manifest $manifest -RejectUnexpected
    if (-not (Test-Path -LiteralPath $Layout.StatePath -PathType Leaf)) { throw 'Installation state file is missing.' }
    $state = Get-Content -LiteralPath $Layout.StatePath -Raw | ConvertFrom-Json
    if ((Get-FullPath $state.InstallRoot) -ne $Layout.InstallRoot) { throw 'Installation state points to a different directory.' }
    if (-not (Test-GamePath ([string]$state.GameExe))) { throw 'The recorded Titanfall 2 installation is no longer valid.' }
    Write-Status "Installed payload is complete and hash-correct at $($Layout.InstallRoot)" 'OK'
}

function Invoke-Uninstall {
    param($Layout)
    Assert-AppsClosed
    if (-not (Test-Path -LiteralPath $Layout.StatePath -PathType Leaf)) { throw "Cannot safely uninstall: state file is missing at $($Layout.StatePath)" }
    $state = Get-Content -LiteralPath $Layout.StatePath -Raw | ConvertFrom-Json
    if ((Get-FullPath $state.InstallRoot) -ne $Layout.InstallRoot) { throw 'Refusing uninstall because the state file names a different install directory.' }
    if ($DryRun) {
        Write-Status "Dry run: would move $($Layout.InstallRoot), shortcut, and state into a recoverable backup."
        return
    }
    if (-not (Test-Path -LiteralPath $Layout.LogRoot)) { New-Item -ItemType Directory -Path $Layout.LogRoot -Force | Out-Null }
    $script:LogPath = Join-Path $Layout.LogRoot ('uninstall-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    $backup = New-BackupDirectory -Layout $Layout -Reason 'uninstall'
    if (Test-Path -LiteralPath $Layout.InstallRoot) { Move-Item -LiteralPath $Layout.InstallRoot -Destination (Join-Path $backup 'Icepick') }
    if (Test-Path -LiteralPath $Layout.ShortcutPath) { Move-Item -LiteralPath $Layout.ShortcutPath -Destination (Join-Path $backup 'Titanfall 2 Campaign Playtest.lnk') }
    Copy-Item -LiteralPath $Layout.StatePath -Destination (Join-Path $backup 'install-state.json')
    Restore-IcepickGamePath -State $state
    Move-Item -LiteralPath $Layout.StatePath -Destination (Join-Path $backup 'install-state.removed.json')
    Write-Status "Uninstalled into recoverable backup $backup" 'OK'
}

try {
    Restart-ElevatedIfNeeded
    $resolvedGameExe = $null
    if ($Action -eq 'Install' -or (-not $TestRoot -and -not $InstallRootOverride)) {
        $resolvedGameExe = Find-GamePath $GamePathOverride
    }
    $layout = Get-Layout -ResolvedGameExe $resolvedGameExe
    Assert-SafeLayout $layout
    switch ($Action) {
        'Install' { Invoke-Install -Layout $layout -ResolvedGameExe $resolvedGameExe }
        'Verify' { Invoke-Verify -Layout $layout }
        'Uninstall' { Invoke-Uninstall -Layout $layout }
    }
    exit 0
} catch {
    Write-Status $_.Exception.Message 'ERROR'
    Pause-IfNeeded
    exit 1
}
