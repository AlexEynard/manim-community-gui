@echo off
setlocal EnableExtensions

set "MANIM_DEBUG_LOG=%TEMP%\manim_launcher_debug.log"
set "MANIM_ERROR_LOG=%TEMP%\manim_launcher_error.log"

echo ============================================================ > "%MANIM_DEBUG_LOG%"
echo [%date% %time%] Bootstrap BAT started >> "%MANIM_DEBUG_LOG%"
echo BAT : %~f0 >> "%MANIM_DEBUG_LOG%"
echo TEMP: %TEMP% >> "%MANIM_DEBUG_LOG%"
echo Args: %* >> "%MANIM_DEBUG_LOG%"

if /I "%~1"=="/HIDDEN" goto :extract

set "VBS=%TEMP%\manim_gate_%RANDOM%%RANDOM%.vbs"

echo [%date% %time%] Creating VBS: %VBS% >> "%MANIM_DEBUG_LOG%"

> "%VBS%" echo Set sh = CreateObject("WScript.Shell")
>>"%VBS%" echo sh.Run """%~f0"" /HIDDEN", 0, False

wscript.exe "%VBS%"
del /q "%VBS%" 2>nul
exit /b

:extract

echo [%date% %time%] HIDDEN mode, extracting PowerShell >> "%MANIM_DEBUG_LOG%"

set "PS1=%TEMP%\manim_launcher_%RANDOM%%RANDOM%.ps1"
set "SELFBAT=%~f0"

echo PS1 : %PS1% >> "%MANIM_DEBUG_LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
 "$ErrorActionPreference='Stop';" ^
 "try {" ^
 "  $self=$env:SELFBAT;" ^
 "  $out=$env:PS1;" ^
 "  $marker='__POWERSHELL_START__';" ^
 "  Add-Content -Path $env:MANIM_DEBUG_LOG -Encoding UTF8 -Value ('['+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')+'] Reading BAT: '+$self);" ^
 "  $c=[IO.File]::ReadAllText($self,[Text.Encoding]::UTF8);" ^
 "  $i=$c.LastIndexOf($marker);" ^
 "  if($i -lt 0){" ^
 "    [IO.File]::WriteAllText($env:MANIM_ERROR_LOG,'PowerShell marker not found',[Text.Encoding]::UTF8);" ^
 "    exit 1;" ^
 "  }" ^
 "  $payload=$c.Substring($i+$marker.Length).TrimStart([char]13,[char]10);" ^
 "  [IO.File]::WriteAllText($out,$payload,[Text.Encoding]::UTF8);" ^
 "  Add-Content -Path $env:MANIM_DEBUG_LOG -Encoding UTF8 -Value ('Extraction OK: '+$out);" ^
 "} catch {" ^
 "  $msg=$_.Exception.ToString();" ^
 "  [IO.File]::WriteAllText($env:MANIM_ERROR_LOG,$msg,[Text.Encoding]::UTF8);" ^
 "  Add-Content -Path $env:MANIM_DEBUG_LOG -Encoding UTF8 -Value ('EXTRACTION EXCEPTION: '+$msg);" ^
 "  exit 1;" ^
 "}"

if not exist "%PS1%" (
    echo [%date% %time%] Extraction failed >> "%MANIM_DEBUG_LOG%"
    exit /b 1
)

echo [%date% %time%] Executing PowerShell GUI >> "%MANIM_DEBUG_LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%PS1%"

echo [%date% %time%] GUI finished with code %ERRORLEVEL% >> "%MANIM_DEBUG_LOG%"

del /q "%PS1%" 2>nul
exit /b


__POWERSHELL_START__
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$ErrorActionPreference = "Continue"

$script:DebugLog = if ($env:MANIM_DEBUG_LOG) { $env:MANIM_DEBUG_LOG } else { Join-Path $env:TEMP "manim_launcher_debug.log" }
$script:ErrorLog = if ($env:MANIM_ERROR_LOG) { $env:MANIM_ERROR_LOG } else { Join-Path $env:TEMP "manim_launcher_error.log" }

function Write-DebugLog {
    param([string]$Message)
    try {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
        Add-Content -Path $script:DebugLog -Encoding UTF8 -Value "[$timestamp] $Message"
    } catch {}
}

function Write-ErrorLog {
    param([object]$ErrorObject, [string]$Context = "Error")
    try {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
        if ($ErrorObject -is [System.Management.Automation.ErrorRecord]) {
            $text = "[$timestamp] $Context`nMessage: $($ErrorObject.Exception.Message)`n`nScriptStackTrace: $($ErrorObject.ScriptStackTrace)"
        } else {
            $text = "[$timestamp] $Context`n$ErrorObject"
        }
        Add-Content -Path $script:ErrorLog -Encoding UTF8 -Value $text
        Add-Content -Path $script:DebugLog -Encoding UTF8 -Value $text
    } catch {}
}

function Invoke-Safe {
    param([scriptblock]$ScriptBlock, [string]$Context = "GUI Action")
    try {
        Write-DebugLog "START: $Context"
        & $ScriptBlock
        Write-DebugLog "END  : $Context"
    } catch {
        Write-ErrorLog $_ $Context
        try {
            [System.Windows.Forms.MessageBox]::Show("An error occurred.`n`nContext: $Context`n`nDebug log: $script:DebugLog`nError log: $script:ErrorLog", "Manim Launcher - Error", "OK", "Error") | Out-Null
        } catch {}
        try { Set-RenderingState $false } catch {}
    }
}

Write-DebugLog "============================================================"
Write-DebugLog "Starting PowerShell GUI"
Write-DebugLog "PowerShell : $($PSVersionTable.PSVersion)"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

$AppName = "Manim Community GUI"
$AppVersion = "1.0-stable"
$ConfigDir = Join-Path $env:APPDATA "ManimCommunityLauncher"
$ConfigFile = Join-Path $ConfigDir "settings.json"

if (!(Test-Path $ConfigDir)) { New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null }

$DarkBG      = [System.Drawing.Color]::FromArgb(30, 30, 35)
$PanelBG     = [System.Drawing.Color]::FromArgb(38, 38, 44)
$InputBG     = [System.Drawing.Color]::FromArgb(48, 48, 56)
$LightText   = [System.Drawing.Color]::FromArgb(240, 240, 240)
$MutedText   = [System.Drawing.Color]::FromArgb(185, 185, 190)
$AccentColor = [System.Drawing.Color]::FromArgb(114, 137, 218)
$DangerColor = [System.Drawing.Color]::FromArgb(220, 90, 90)
$OkColor     = [System.Drawing.Color]::FromArgb(80, 190, 120)
$WarnColor   = [System.Drawing.Color]::FromArgb(240, 170, 70)

$script:CurrentProcess = $null
$script:IsRendering = $false
$script:LastCommand = ""
$script:LogTimer = $null
$script:ManimOutFile = Join-Path $env:TEMP "manim_process_output.log"

function Quote-ArgSimple {
    param([string]$Arg)
    if ($null -eq $Arg -or $Arg -eq "") { return '""' }
    $escaped = $Arg -replace '"', '\"'
    if ($escaped -match '\s|"' ) { return '"' + $escaped + '"' }
    return $escaped
}

function Join-Arguments {
    param([string[]]$InputArgs)
    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($a in $InputArgs) { $parts.Add((Quote-ArgSimple $a)) }
    return ($parts -join " ")
}

function Split-CommandLine {
    param([string]$CommandLine)
    $result = New-Object System.Collections.Generic.List[string]
    $current = New-Object System.Text.StringBuilder
    $inQuotes = $false
    $escape = $false

    foreach ($ch in $CommandLine.ToCharArray()) {
        if ($escape) { [void]$current.Append($ch); $escape = $false; continue }
        if ($ch -eq '\') { $escape = $true; continue }
        if ($ch -eq '"') { $inQuotes = -not $inQuotes; continue }
        if ([char]::IsWhiteSpace($ch) -and -not $inQuotes) {
            if ($current.Length -gt 0) { $result.Add($current.ToString()); [void]$current.Clear() }
            continue
        }
        [void]$current.Append($ch)
    }
    if ($current.Length -gt 0) { $result.Add($current.ToString()) }
    return $result.ToArray()
}

function Get-ManimCommand {
    $cmd = Get-Command "manim" -ErrorAction SilentlyContinue
    if ($cmd) { return @{ FileName = $cmd.Source; PrefixArgs = @(); DisplayName = "manim" } }
    $python = Get-Command "python" -ErrorAction SilentlyContinue
    if ($python) { return @{ FileName = $python.Source; PrefixArgs = @("-m", "manim"); DisplayName = "python -m manim" } }
    return $null
}

function New-Label {
    param([string]$Text, [int]$X, [int]$Y, [int]$W = 250, [int]$H = 22)
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $Text
    $label.Location = New-Object System.Drawing.Point($X, $Y)
    $label.Size = New-Object System.Drawing.Size($W, $H)
    $label.ForeColor = $LightText
    $label.BackColor = $DarkBG
    return $label
}

function New-TextBox {
    param([int]$X, [int]$Y, [int]$W, [int]$H = 25, [bool]$Multiline = $false)
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Location = New-Object System.Drawing.Point($X, $Y)
    $tb.Size = New-Object System.Drawing.Size($W, $H)
    $tb.BackColor = $InputBG
    $tb.ForeColor = $LightText
    $tb.BorderStyle = "FixedSingle"
    $tb.Multiline = $Multiline
    if ($Multiline) { $tb.ScrollBars = "Vertical"; $tb.AcceptsReturn = $true }
    return $tb
}

function New-Button {
    param([string]$Text, [int]$X, [int]$Y, [int]$W = 120, [int]$H = 30)
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text
    $btn.Location = New-Object System.Drawing.Point($X, $Y)
    $btn.Size = New-Object System.Drawing.Size($W, $H)
    $btn.BackColor = $PanelBG
    $btn.ForeColor = $LightText
    $btn.FlatStyle = "Flat"
    return $btn
}

function New-CheckBox {
    param([string]$Text, [int]$X, [int]$Y, [bool]$Checked = $false, [int]$W = 180)
    $chk = New-Object System.Windows.Forms.CheckBox
    $chk.Text = $Text
    $chk.Location = New-Object System.Drawing.Point($X, $Y)
    $chk.Size = New-Object System.Drawing.Size($W, 24)
    $chk.ForeColor = $LightText
    $chk.BackColor = $DarkBG
    $chk.Checked = $Checked
    return $chk
}

function New-ComboBox {
    param([int]$X, [int]$Y, [int]$W, [object[]]$Items, [int]$SelectedIndex = -1)
    $cmb = New-Object System.Windows.Forms.ComboBox
    $cmb.Location = New-Object System.Drawing.Point($X, $Y)
    $cmb.Size = New-Object System.Drawing.Size($W, 25)
    $cmb.DropDownStyle = "DropDownList"
    $cmb.BackColor = $InputBG
    $cmb.ForeColor = $LightText
    foreach ($item in $Items) { [void]$cmb.Items.Add($item) }
    if ($SelectedIndex -ge 0 -and $SelectedIndex -lt $cmb.Items.Count) { $cmb.SelectedIndex = $SelectedIndex }
    return $cmb
}

function Append-Log {
    param([string]$Text, [System.Drawing.Color]$Color = $MutedText)
    try {
        $txtOutput.SelectionColor = $Color
        $txtOutput.AppendText($Text)
        $txtOutput.ScrollToCaret()
    } catch {
        Write-ErrorLog $_ "Append-Log"
    }
}

function Set-Status {
    param([string]$Text, [System.Drawing.Color]$Color = $MutedText)
    try {
        $lblStatus.Text = $Text
        $lblStatus.ForeColor = $Color
    } catch {
        Write-ErrorLog $_ "Set-Status"
    }
}

function Set-RenderingState {
    param([bool]$Rendering)
    $script:IsRendering = $Rendering
    try {
        $btnRender.Enabled = -not $Rendering
        $btnCancel.Enabled = $Rendering
        $btnBrowse.Enabled = -not $Rendering
        $btnCheck.Enabled = -not $Rendering
        $btnRefreshScenes.Enabled = -not $Rendering
        $btnMediaDir.Enabled = -not $Rendering
        $btnOpenFolder.Enabled = -not $Rendering
        $btnCopyCommand.Enabled = -not $Rendering
    } catch {
        Write-ErrorLog $_ "Set-RenderingState"
    }
}

function Get-SelectedQualityFlag {
    switch ($cmbQuality.SelectedIndex) {
        0 { return "-ql" }
        1 { return "-qm" }
        2 { return "-qh" }
        3 { return "-qp" }
        4 { return "-qk" }
        default { return "-qh" }
    }
}

function Build-ArgumentList {
    $argList = New-Object System.Collections.Generic.List[string]
    $argList.Add("render")
    $argList.Add((Get-SelectedQualityFlag))

    $fmt = ""
    if ($cmbFormat.SelectedItem) { $fmt = $cmbFormat.SelectedItem.ToString().ToLowerInvariant() }
    if ($fmt -and $fmt -ne "mp4") { $argList.Add("--format"); $argList.Add($fmt) }
    if ($chkPreview.Checked) { $argList.Add("-p") }
    if ($chkTransparent.Checked) { $argList.Add("-t") }
    if ($chkNoCache.Checked) { $argList.Add("--disable_caching") }
    if ($chkGPU.Checked) { 
        $argList.Add("--renderer")
        $argList.Add("opengl")
        $argList.Add("--write_to_movie")
    }
    if ($chkStill.Checked) { $argList.Add("-s") }
    if ($chkAll.Checked) { $argList.Add("-a") }
    if ($txtBackground.Text.Trim()) { $argList.Add("-c"); $argList.Add($txtBackground.Text.Trim()) }
    
    $effMediaDir = $txtMediaDir.Text.Trim()
    if (!$effMediaDir) {
        $file = $txtFile.Text.Trim()
        if ($file) { $effMediaDir = Split-Path -Path $file -Parent }
        if (!$effMediaDir) { $effMediaDir = [Environment]::CurrentDirectory }
    }
    $argList.Add("--media_dir")
    $argList.Add((Join-Path $effMediaDir "ManimGUI"))
    
    if ($txtOutputName.Text.Trim()) { $argList.Add("-o"); $argList.Add($txtOutputName.Text.Trim()) }
    
    $file = $txtFile.Text.Trim()
    if ($file) { $argList.Add($file) }
    if (!$chkAll.Checked -and $cmbClass.SelectedItem) { $argList.Add($cmbClass.SelectedItem.ToString()) }
    return $argList.ToArray()
}

function Build-Command {
    $manimInfo = Get-ManimCommand
    $prefix = if ($manimInfo) { $manimInfo.DisplayName } else { "manim" }
    return $prefix + " " + (Join-Arguments (Build-ArgumentList))
}

function Detect-Scenes {
    param([string]$Path)
    Invoke-Safe -Context "Detecting scenes" -ScriptBlock {
        $cmbClass.Items.Clear()
        if (!(Test-Path $Path)) { Set-Status "File not found." $DangerColor; return }
        try { $content = Get-Content -Path $Path -Raw -Encoding UTF8 } catch { $content = Get-Content -Path $Path -Raw }

        $pattern = '(?m)^\s*class\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(([^)]*Scene[^)]*)\)\s*:'
        $matches = [regex]::Matches($content, $pattern)
        $names = New-Object System.Collections.Generic.List[string]

        foreach ($m in $matches) {
            $name = $m.Groups[1].Value
            if (!$names.Contains($name)) { $names.Add($name) }
        }
        foreach ($n in $names) { [void]$cmbClass.Items.Add($n) }

        if ($cmbClass.Items.Count -gt 0) {
            $cmbClass.SelectedIndex = 0
            Set-Status ("Scenes detected: " + $cmbClass.Items.Count) $OkColor
            Write-DebugLog "Scenes detected: $($names -join ', ')"
        } else {
            Set-Status "No Scene class detected automatically." $WarnColor
        }
    }
}

function Save-Settings {
    try {
        $settings = [ordered]@{
            LastFile     = $txtFile.Text
            LastMediaDir = $txtMediaDir.Text
            QualityIndex = $cmbQuality.SelectedIndex
            FormatIndex  = $cmbFormat.SelectedIndex
            Preview      = $chkPreview.Checked
            Transparent  = $chkTransparent.Checked
            NoCache      = $chkNoCache.Checked
            GPU          = $chkGPU.Checked
            Still        = $chkStill.Checked
            AllScenes    = $chkAll.Checked
            Background   = $txtBackground.Text
            OutputName   = $txtOutputName.Text
        }
        $settings | ConvertTo-Json -Depth 4 | Set-Content -Path $ConfigFile -Encoding UTF8
    } catch { Write-ErrorLog $_ "Save-Settings" }
}

function Load-Settings {
    try {
        if (!(Test-Path $ConfigFile)) { return }
        $settings = Get-Content -Path $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($settings.LastFile) { $txtFile.Text = $settings.LastFile }
        if ($settings.LastMediaDir) { $txtMediaDir.Text = $settings.LastMediaDir }
        if ($null -ne $settings.QualityIndex) { $cmbQuality.SelectedIndex = [int]$settings.QualityIndex }
        if ($null -ne $settings.FormatIndex) { $cmbFormat.SelectedIndex = [int]$settings.FormatIndex }
        if ($null -ne $settings.Preview) { $chkPreview.Checked = [bool]$settings.Preview }
        if ($null -ne $settings.Transparent) { $chkTransparent.Checked = [bool]$settings.Transparent }
        if ($null -ne $settings.NoCache) { $chkNoCache.Checked = [bool]$settings.NoCache }
        if ($null -ne $settings.GPU) { $chkGPU.Checked = [bool]$settings.GPU }
        if ($null -ne $settings.Still) { $chkStill.Checked = [bool]$settings.Still }
        if ($null -ne $settings.AllScenes) { $chkAll.Checked = [bool]$settings.AllScenes }
        if ($settings.Background) { $txtBackground.Text = $settings.Background }
        if ($settings.OutputName) { $txtOutputName.Text = $settings.OutputName }
        Write-DebugLog "Settings loaded: $ConfigFile"
    } catch { Write-ErrorLog $_ "Load-Settings" }
}

function Test-Manim {
    Invoke-Safe -Context "Environment Verification" -ScriptBlock {
        $txtOutput.Clear()
        Append-Log "--- Environment Verification ---`n" $AccentColor
        $commands = @(
            @{ Name = "manim"; Args = @("--version") },
            @{ Name = "python"; Args = @("--version") },
            @{ Name = "ffmpeg"; Args = @("-version") },
            @{ Name = "latex"; Args = @("--version") }
        )

        foreach ($cmd in $commands) {
            Append-Log "`n> $($cmd.Name) $($cmd.Args -join ' ')`n" $MutedText
            try {
                $psi = New-Object System.Diagnostics.ProcessStartInfo
                $resolvedCmd = Get-Command $cmd.Name -ErrorAction SilentlyContinue
                if ($resolvedCmd -and ($resolvedCmd.Source -match '\.(bat|cmd)$')) {
                    $psi.FileName = "cmd.exe"
                    $psi.Arguments = "/c `"$($resolvedCmd.Source)`" " + (Join-Arguments $cmd.Args)
                } else {
                    $psi.FileName = if ($resolvedCmd) { $resolvedCmd.Source } else { $cmd.Name }
                    $psi.Arguments = Join-Arguments $cmd.Args
                }
                $psi.UseShellExecute = $false
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError = $true
                $psi.CreateNoWindow = $true

                $p = New-Object System.Diagnostics.Process
                $p.StartInfo = $psi
                [void]$p.Start()
                $stdout = $p.StandardOutput.ReadToEnd()
                $stderr = $p.StandardError.ReadToEnd()
                $p.WaitForExit()

                if ($stdout.Trim()) { Append-Log ($stdout.Trim() + "`n") $OkColor }
                if ($stderr.Trim()) { Append-Log ($stderr.Trim() + "`n") $WarnColor }
                Append-Log ("Return code: " + $p.ExitCode + "`n") $(if ($p.ExitCode -eq 0) { $OkColor } else { $DangerColor })
            } catch {
                Append-Log ("Error: " + $_.Exception.Message + "`n") $DangerColor
            }
        }
        Append-Log "`n--- Verification Completed ---`n" $AccentColor
    }
}

function Stop-ManimRender {
    Invoke-Safe -Context "Aborting Render" -ScriptBlock {
        if ($script:LogTimer) {
            $script:LogTimer.Stop()
            $script:LogTimer.Dispose()
            $script:LogTimer = $null
        }
        if ($script:CurrentProcess -and -not $script:CurrentProcess.HasExited) {
            Write-DebugLog "Attempting to kill process PID=$($script:CurrentProcess.Id)"
            try {
                $script:CurrentProcess.Kill()
                Append-Log "`n--- Render Cancelled ---`n" $WarnColor
            } catch { Write-ErrorLog $_ "Kill process" }
        }
        Set-RenderingState $false
        Set-Status "Render cancelled." $WarnColor
    }
}

function Start-ManimRender {
    Invoke-Safe -Context "Launching Manim Render" -ScriptBlock {
        $file = $txtFile.Text.Trim()
        if (!(Test-Path $file)) {
            [System.Windows.Forms.MessageBox]::Show("Invalid Python file.", $AppName, "OK", "Warning") | Out-Null
            return
        }
        if (!$chkAll.Checked -and !$cmbClass.SelectedItem) {
            $r = [System.Windows.Forms.MessageBox]::Show("No scene selected. Continue anyway?", $AppName, "YesNo", "Question")
            if ($r -ne [System.Windows.Forms.DialogResult]::Yes) { return }
        }

        Save-Settings
        $manimInfo = Get-ManimCommand
        if (!$manimInfo) {
            Append-Log "ERROR: Executable not found.`n" $DangerColor
            return
        }

        $renderArgs = Build-ArgumentList
        $fullArgs = @()
        $fullArgs += $manimInfo.PrefixArgs
        $fullArgs += $renderArgs

        $displayCommand = $manimInfo.DisplayName + " " + (Join-Arguments $renderArgs)
        $script:LastCommand = $displayCommand
        $txtCommand.Text = $displayCommand

        $txtOutput.Clear()
        Append-Log "--- Starting Manim Community ---`n" $AccentColor
        Append-Log ("Command: " + $displayCommand + "`n`n") $MutedText

        $workDir = Split-Path -Path $file -Parent
        if (!$workDir) { $workDir = [Environment]::CurrentDirectory }

        if (Test-Path $script:ManimOutFile) { Remove-Item $script:ManimOutFile -Force }
        
        $manimCmd = Join-Arguments $fullArgs
        
        $cmdArgs = '/c ""{0}" {1} > "{2}" 2>&1"' -f $manimInfo.FileName, $manimCmd, $script:ManimOutFile

        Set-RenderingState $true
        Set-Status "Rendering in progress..." $AccentColor

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "cmd.exe"
        $psi.Arguments = $cmdArgs
        $psi.WorkingDirectory = $workDir
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true

        $script:CurrentProcess = New-Object System.Diagnostics.Process
        $script:CurrentProcess.StartInfo = $psi
        
        Write-DebugLog "Launching via secured file redirection"
        $started = $script:CurrentProcess.Start()
        Write-DebugLog "Process initiated: $started, PID: $($script:CurrentProcess.Id)"

        $script:LogReaderOffset = 0

        $script:LogTimer = New-Object System.Windows.Forms.Timer
        $script:LogTimer.Interval = 150
        $script:LogTimer.Add_Tick({
            try {
                if (Test-Path $script:ManimOutFile) {
                    $stream = New-Object System.IO.FileStream($script:ManimOutFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
                    if ($stream.Length -gt $script:LogReaderOffset) {
                        [void]$stream.Seek($script:LogReaderOffset, [System.IO.SeekOrigin]::Begin)
                        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
                        $newText = $reader.ReadToEnd()
                        $script:LogReaderOffset = $stream.Position
                        $reader.Close()
                        
                        if ($newText) {
                            $txtOutput.AppendText($newText)
                            $txtOutput.ScrollToCaret()
                        }
                    }
                    $stream.Close()
                }

                if ($script:CurrentProcess -and $script:CurrentProcess.HasExited) {
                    $script:LogTimer.Stop()
                    $exitCode = $script:CurrentProcess.ExitCode
                    Write-DebugLog "Rendering finished. Exit Code: $exitCode"
                    
                    if ($exitCode -eq 0) {
                        $targetDir = $txtMediaDir.Text.Trim()
                        if (!$targetDir) { $targetDir = $workDir }
                        $manimGuiDir = Join-Path $targetDir "ManimGUI"
                        
                        $generatedFiles = Get-ChildItem -Path $manimGuiDir -File -Recurse -ErrorAction SilentlyContinue | Where-Object { 
                            $_.Extension -match '\.(mp4|gif|webm|mov)$' -and $_.FullName -notmatch 'partial_movie_files'
                        }
                        
                        $movedAny = $false
                        foreach ($file in $generatedFiles) {
                            $destPath = Join-Path $targetDir $file.Name
                            Copy-Item -Path $file.FullName -Destination $destPath -Force -ErrorAction SilentlyContinue
                            $movedAny = $true
                            Write-DebugLog "Final media copied to root: $destPath"
                        }
                        
                        Set-RenderingState $false
                        Append-Log "`n--- Rendering Completed Successfully ---`n" $OkColor
                        if ($movedAny) {
                            Set-Status "Render finished! Video available at root." $OkColor
                            Append-Log "Final video copied directly here: $targetDir`n" $OkColor
                        } else {
                            Set-Status "Render finished successfully." $OkColor
                        }
                    } else {
                        Set-RenderingState $false
                        Append-Log "`n--- Render interrupted with error code: $exitCode ---`n" $DangerColor
                        Set-Status "Render Error. Code: $exitCode" $DangerColor
                    }
                }
            } catch { Write-ErrorLog $_ "LogTimer_Tick" }
        })
        $script:LogTimer.Start()
    }
}
$form = New-Object System.Windows.Forms.Form
$form.Text = "$AppName v$AppVersion"
$form.Size = New-Object System.Drawing.Size(920, 700)
$form.StartPosition = "CenterScreen"
$form.BackColor = $DarkBG
$form.ForeColor = $LightText
$form.MinimumSize = New-Object System.Drawing.Size(920, 700)

$form.Controls.Add((New-Label "1. Manim Python Script (.py)" 20 15 320))
$txtFile = New-TextBox 20 42 700
$form.Controls.Add($txtFile)

$btnBrowse = New-Button "Browse" 735 40 130
$form.Controls.Add($btnBrowse)

$form.Controls.Add((New-Label "2. Scene to Render" 20 82 320))
$cmbClass = New-ComboBox 20 108 350 @()
$form.Controls.Add($cmbClass)

$chkAll = New-CheckBox "Render all scenes (-a)" 390 106 $false 240
$form.Controls.Add($chkAll)

$btnRefreshScenes = New-Button "Redetect" 735 104 130
$form.Controls.Add($btnRefreshScenes)

$form.Controls.Add((New-Label "3. Output Parameters" 20 148 320))

$cmbQuality = New-ComboBox 20 174 300 @(
    "Low 480p15 [-ql]",
    "Medium 720p30 [-qm]",
    "High 1080p60 [-qh]",
    "Production / 2K 1440p60 [-qp]",
    "4K 2160p60 [-qk]"
) 2
$form.Controls.Add($cmbQuality)

$cmbFormat = New-ComboBox 340 174 150 @("MP4", "GIF", "WebM", "MOV") 0
$form.Controls.Add($cmbFormat)

$chkPreview = New-CheckBox "Auto Preview (-p)" 510 172 $true 160
$chkStill = New-CheckBox "Still Image (-s)" 680 172 $false 160
$form.Controls.Add($chkPreview)
$form.Controls.Add($chkStill)

$chkTransparent = New-CheckBox "Transparent BG (-t)" 20 212 $false 180
$chkNoCache = New-CheckBox "Disable Caching" 220 212 $false 160
$chkGPU = New-CheckBox "OpenGL Renderer" 400 212 $false 160
$form.Controls.Add($chkTransparent)
$form.Controls.Add($chkNoCache)
$form.Controls.Add($chkGPU)

$form.Controls.Add((New-Label "Background Color (-c), e.g., WHITE or #000000" 20 248 360))
$txtBackground = New-TextBox 20 274 220
$form.Controls.Add($txtBackground)

$form.Controls.Add((New-Label "Output File Name (-o)" 460 248 180))
$txtOutputName = New-TextBox 460 274 405
$form.Controls.Add($txtOutputName)

$form.Controls.Add((New-Label "Destination Directory" 20 312 450))
$txtMediaDir = New-TextBox 20 338 700
$form.Controls.Add($txtMediaDir)

$btnMediaDir = New-Button "Choose" 735 336 130
$form.Controls.Add($btnMediaDir)

$form.Controls.Add((New-Label "Generated Command" 20 376 300))
$txtCommand = New-TextBox 20 402 700
$txtCommand.ReadOnly = $true
$form.Controls.Add($txtCommand)

$btnCopyCommand = New-Button "Copy" 735 400 130
$form.Controls.Add($btnCopyCommand)

$btnRender = New-Button "START RENDER" 20 450 200 38
$btnRender.BackColor = $AccentColor
$form.Controls.Add($btnRender)

$btnCancel = New-Button "CANCEL" 235 450 120 38
$btnCancel.BackColor = $DangerColor
$btnCancel.Enabled = $false
$form.Controls.Add($btnCancel)

$btnCheck = New-Button "Check Manim" 370 450 150 38
$form.Controls.Add($btnCheck)

$btnOpenFolder = New-Button "Script Folder" 535 450 140 38
$form.Controls.Add($btnOpenFolder)

$btnOpenDebugLog = New-Button "Debug Log" 690 450 100 38
$form.Controls.Add($btnOpenDebugLog)

$btnOpenErrorLog = New-Button "Error Log" 800 450 100 38
$form.Controls.Add($btnOpenErrorLog)

$txtOutput = New-Object System.Windows.Forms.RichTextBox
$txtOutput.Location = New-Object System.Drawing.Point(20, 505)
$txtOutput.Size = New-Object System.Drawing.Size(880, 115)
$txtOutput.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 24)
$txtOutput.ForeColor = $LightText
$txtOutput.BorderStyle = "FixedSingle"
$txtOutput.ReadOnly = $true
$txtOutput.Font = New-Object System.Drawing.Font("Consolas", 9)
$form.Controls.Add($txtOutput)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "Ready."
$lblStatus.Location = New-Object System.Drawing.Point(20, 630)
$lblStatus.Size = New-Object System.Drawing.Size(880, 22)
$lblStatus.ForeColor = $MutedText
$lblStatus.BackColor = $DarkBG
$form.Controls.Add($lblStatus)

$btnBrowse.Add_Click({
    Invoke-Safe -Context "Browsing file" -ScriptBlock {
        $dialog = New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Filter = "Python files (*.py)|*.py|All files (*.*)|*.*"
        $dialog.Title = "Choose a Manim script"
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $txtFile.Text = $dialog.FileName
            Detect-Scenes $dialog.FileName
            $txtCommand.Text = Build-Command
            Save-Settings
        }
    }
})

$btnRefreshScenes.Add_Click({ Detect-Scenes $txtFile.Text.Trim() })

$btnMediaDir.Add_Click({
    Invoke-Safe -Context "Choosing media folder" -ScriptBlock {
        $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
        $dialog.Description = "Choose the destination folder"
        if ($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $txtMediaDir.Text = $dialog.SelectedPath
            $txtCommand.Text = Build-Command
            Save-Settings
        }
    }
})

$btnRender.Add_Click({ Start-ManimRender })
$btnCancel.Add_Click({ Stop-ManimRender })
$btnCheck.Add_Click({ Test-Manim })

$btnCopyCommand.Add_Click({
    Invoke-Safe -Context "Copying command" -ScriptBlock {
        $txtCommand.Text = Build-Command
        if ($txtCommand.Text.Trim()) {
            [System.Windows.Forms.Clipboard]::SetText($txtCommand.Text)
            Set-Status "Commande copiée dans le presse-papiers." $OkColor
        }
    }
})

$btnOpenFolder.Add_Click({
    Invoke-Safe -Context "Opening script folder" -ScriptBlock {
        $file = $txtFile.Text.Trim()
        if ($file -and (Test-Path $file)) { Start-Process explorer.exe "/select,`"$file`"" }
    }
})

$btnOpenDebugLog.Add_Click({
    Invoke-Safe -Context "Opening debug log" -ScriptBlock {
        if (!(Test-Path $script:DebugLog)) { "Log debug inexistant." | Set-Content -Path $script:DebugLog -Encoding UTF8 }
        Start-Process notepad.exe $script:DebugLog
    }
})

$btnOpenErrorLog.Add_Click({
    Invoke-Safe -Context "Opening error log" -ScriptBlock {
        if (!(Test-Path $script:ErrorLog)) { "Log erreur inexistant." | Set-Content -Path $script:ErrorLog -Encoding UTF8 }
        Start-Process notepad.exe $script:ErrorLog
    }
})

$controlsToWatch = @($cmbQuality, $cmbFormat, $chkPreview, $chkTransparent, $chkNoCache, $chkGPU, $chkAll, $chkStill, $cmbClass)
foreach ($ctrl in $controlsToWatch) {
    if ($ctrl -is [System.Windows.Forms.ComboBox]) {
        $ctrl.Add_SelectedIndexChanged({ $txtCommand.Text = Build-Command })
    } elseif ($ctrl -is [System.Windows.Forms.CheckBox]) {
        $ctrl.Add_CheckedChanged({ $txtCommand.Text = Build-Command })
    }
}

foreach ($tb in @($txtFile, $txtMediaDir, $txtBackground, $txtOutputName)) {
    $tb.Add_TextChanged({ $txtCommand.Text = Build-Command })
}

$form.Add_FormClosing({
    if ($script:IsRendering -and $script:CurrentProcess -and !$script:CurrentProcess.HasExited) {
        $r = [System.Windows.Forms.MessageBox]::Show("A render is currently in progress. Abort and close?", $AppName, "YesNo", "Warning")
        if ($r -eq [System.Windows.Forms.DialogResult]::Yes) { Stop-ManimRender } else { $_.Cancel = $true; return }
    }
    Save-Settings
})

Invoke-Safe -Context "GUI Initialization" -ScriptBlock {
    Load-Settings
    if ($txtFile.Text -and (Test-Path $txtFile.Text)) { Detect-Scenes $txtFile.Text }
    $txtCommand.Text = Build-Command
    Append-Log "$AppName v$AppVersion ready.`n" $AccentColor
    Set-Status "Ready." $OkColor
}

Write-DebugLog "Displaying form"
[void]$form.ShowDialog()
Write-DebugLog "Form closed"