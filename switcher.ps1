# Muse Official Windows App - Account Switcher v1.1.4
# Muse 官方 Windows 桌面版帳號切換器 v1.1.4
#
# How it works / 原理:
#   The official Muse app (Facebook.Muse) keeps sign-in, device pairing and
#   WebView2 data in:
#     %LOCALAPPDATA%\Packages\Facebook.Muse_8xx8rvfyw5nnt\LocalState
#   Switching accounts = fully close the official app, swap the whole
#   LocalState folder with the target account's snapshot, relaunch the app.
#   This tool only moves folders. It never reads or copies passwords/cookies.
#   Unofficial tool, not affiliated with Meta.
#
#   官方版的登入、電腦配對、WebView2 資料都在上述 LocalState 資料夾。
#   切換 = 完全關閉官方版，把 LocalState 整包換成目標帳號的快照，再重開。
#   本工具只搬資料夾，不讀取、不複製任何密碼或 Cookie。非官方工具。
param([string]$SwitchTo = '')

$ErrorActionPreference = 'Stop'
$Version = '1.1.4'
$PackageFamily = 'Facebook.Muse_8xx8rvfyw5nnt'
$LocalState = Join-Path $env:LOCALAPPDATA "Packages\$PackageFamily\LocalState"
$BaseDir = Join-Path $env:LOCALAPPDATA 'MuseOfficialSwitcher'
$ProfilesDir = Join-Path $BaseDir 'profiles'
$StateFile = Join-Path $BaseDir 'state.json'
$LogFile = Join-Path $BaseDir 'switcher.log'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName Microsoft.VisualBasic

# Show startup errors in a dialog instead of failing silently (the .bat
# launches PowerShell hidden). / 啟動錯誤跳對話框，不要無聲失敗
trap {
    [System.Windows.Forms.MessageBox]::Show(
        "Switcher error / 切換器錯誤:`n$($_.Exception.Message)`n`n$($_.ScriptStackTrace)",
        'Muse Account Switcher', 'OK', 'Error') | Out-Null
    exit 1
}

# ---- i18n ----
$Strings = @{
    zh = @{
        AppTitle = 'Muse 官方版帳號切換器'
        Hint = '點帳號即切換（官方版會關閉後重開）'
        Current = '● {0}（目前）'
        NotSignedIn = '{0}（尚未登入，點了去登入）'
        AddAccount = '＋新增帳號'
        RenameCurrent = '改名目前帳號'
        Backup = '備份目前帳號'
        OpenApp = '開啟官方版'
        DefaultAccount = '帳號 1'
        AlreadyCurrent = '目前已經是「{0}」，直接開啟官方版'
        SnapshotExistsTitle = '中止切換'
        SnapshotExists = "「{0}」的快照資料夾已存在，狀態不一致，為安全起見中止。`n請看 log，不要手動刪資料夾。"
        AbortSnapshotLog = '中止：目前帳號快照已存在，狀態不一致'
        ConfirmSwitch = "切換到「{0}」？`n官方版會先完全關閉，換好資料後自動重開。"
        AppNotRunning = '官方版未在執行'
        ClosingApp = '嘗試正常關閉官方版視窗...'
        AppClosed = '官方版已關閉'
        ForceKillConfirm = "官方版還在系統匣運行，換帳號前必須完全結束它。`n強制結束可能遺失官方版裡未送出的輸入內容，確定要強制結束嗎？"
        UserCancelledKill = '使用者取消強制結束'
        ForceKilling = '強制結束官方版程序...'
        AppFullyStopped = '官方版已完全結束'
        AppStillRunning = '錯誤：官方版程序仍在執行，無法換帳號'
        Launching = '啟動官方版...'
        TargetExists = '目標已存在，為安全起見不覆蓋：{0}'
        Moved = '已搬移：{0} -> {1}'
        NoLocalState = '目前沒有 LocalState（官方版可能從未登入），跳過保存'
        LoadedSnapshot = '已載入「{0}」的登入資料'
        FreshStart = '「{0}」還沒有快照，官方版將以全新狀態開啟，請在官方版登入該帳號'
        SwitchDone = '切換完成，目前帳號：{0}'
        ErrorPrefix = '錯誤：{0}'
        RolledBack = '已回滾，目前帳號資料已還原'
        RollbackFailed = '回滾失敗：{0}，資料在 {1}'
        SwitchFailedTitle = '切換失敗'
        SwitchFailed = "切換失敗，已嘗試還原。`n詳細請看下方 log。"
        BackupConfirm = "備份「{0}」目前的官方版資料？`n會先完全關閉官方版，備份完自動重開。"
        BackupTitle = '備份'
        BackupNoFolder = '找不到官方版資料夾，無法備份。'
        BackingUp = '備份中 -> {0}'
        BackupDone = '備份完成'
        BackupDoneMsg = "備份完成：`n{0}"
        BackupIncomplete = '備份可能不完整，robocopy 結束碼 {0}'
        BackupIncompleteMsg = '備份可能不完整，請看 log。'
        AlreadyRunning = '切換器已經在執行了。'
        AddPrompt = '新帳號名稱（例如：Work）：'
        InvalidName = '名稱不能包含 \ / : * ? " < > |'
        NameExists = '「{0}」已經在清單裡了。'
        AccountAdded = '已新增帳號「{0}」，點它的按鈕就會切過去登入'
        RenamePrompt = '目前帳號「{0}」改名為：'
        RenameTitle = '改名'
        RenameInvalid = '名稱不合法或已存在。'
        Renamed = '目前帳號已改名為「{0}」'
        Started = '切換器 v{0} 啟動，目前帳號：{1}'
        FirstRun = '首次執行：假設官方版目前登入的是「{0}」，不是的話請按「改名目前帳號」'
        LanguageSwitched = '介面語言已切換為繁體中文（帳號名稱與舊 log 維持原文）'
    }
    en = @{
        AppTitle = 'Muse Official App Account Switcher'
        Hint = 'Click an account to switch (official app restarts)'
        Current = '● {0} (current)'
        NotSignedIn = '{0} (not signed in yet, click to sign in)'
        AddAccount = '+ Add account'
        RenameCurrent = 'Rename current'
        Backup = 'Back up current'
        OpenApp = 'Open official app'
        DefaultAccount = 'Account 1'
        AlreadyCurrent = 'Already on "{0}", opening the official app'
        SnapshotExistsTitle = 'Switch aborted'
        SnapshotExists = "A snapshot folder for `"{0}`" already exists; state is inconsistent, aborting for safety.`nCheck the log and do not delete folders manually."
        AbortSnapshotLog = 'Aborted: snapshot for current account already exists'
        ConfirmSwitch = "Switch to `"{0}`"?`nThe official app will fully close, swap data, and reopen."
        AppNotRunning = 'Official app is not running'
        ClosingApp = 'Trying to close the official app window...'
        AppClosed = 'Official app closed'
        ForceKillConfirm = "The official app is still running in the tray and must fully exit before switching.`nForce-quitting may lose unsent input in the official app. Force quit now?"
        UserCancelledKill = 'User cancelled force quit'
        ForceKilling = 'Force-quitting the official app...'
        AppFullyStopped = 'Official app fully stopped'
        AppStillRunning = 'Error: official app processes are still running, cannot switch'
        Launching = 'Launching the official app...'
        TargetExists = 'Target already exists, refusing to overwrite: {0}'
        Moved = 'Moved: {0} -> {1}'
        NoLocalState = 'No LocalState found (official app may never have signed in), skipping save'
        LoadedSnapshot = 'Loaded sign-in data for "{0}"'
        FreshStart = '"{0}" has no snapshot yet; the official app will start fresh, sign in there'
        SwitchDone = 'Switch complete, current account: {0}'
        ErrorPrefix = 'Error: {0}'
        RolledBack = 'Rolled back, current account data restored'
        RollbackFailed = 'Rollback failed: {0}, data is at {1}'
        SwitchFailedTitle = 'Switch failed'
        SwitchFailed = "Switch failed; rollback was attempted.`nSee the log below."
        BackupConfirm = "Back up the official app data for `"{0}`"?`nThe official app will fully close, then reopen after backup."
        BackupTitle = 'Backup'
        BackupNoFolder = 'Official app data folder not found, cannot back up.'
        BackingUp = 'Backing up -> {0}'
        BackupDone = 'Backup complete'
        BackupDoneMsg = "Backup complete:`n{0}"
        BackupIncomplete = 'Backup may be incomplete, robocopy exit code {0}'
        BackupIncompleteMsg = 'Backup may be incomplete, see the log.'
        AlreadyRunning = 'The switcher is already running.'
        AddPrompt = 'New account name (e.g. Work):'
        InvalidName = 'Name cannot contain \ / : * ? " < > |'
        NameExists = '"{0}" is already in the list.'
        AccountAdded = 'Added account "{0}", click its button to switch and sign in'
        RenamePrompt = 'Rename current account "{0}" to:'
        RenameTitle = 'Rename'
        RenameInvalid = 'Name is invalid or already exists.'
        Renamed = 'Current account renamed to "{0}"'
        Started = 'Switcher v{0} started, current account: {1}'
        FirstRun = 'First run: assuming the official app is signed in as "{0}"; if not, use "Rename current"'
        LanguageSwitched = 'UI language switched to English (account names and old log lines stay as-is)'
    }
}

$script:Lang = if ([System.Globalization.CultureInfo]::CurrentUICulture.Name -like 'zh*') { 'zh' } else { 'en' }
# Apply saved language once at startup. Load-State must NOT touch $script:Lang,
# otherwise toggling language gets overwritten by the old saved value.
# 啟動時套用一次已儲存語言；Load-State 不可再改 $script:Lang，
# 否則切換語言會被舊的儲存值蓋回去。
if (Test-Path $StateFile) {
    try {
        $saved = Get-Content $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($saved.lang -eq 'zh' -or $saved.lang -eq 'en') { $script:Lang = [string]$saved.lang }
    } catch {}
}
function T([string]$key) {
    $s = $Strings[$script:Lang][$key]
    if ($args.Count -gt 0) { return ($s -f $args) }
    return $s
}

$script:LogBox = $null
function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg
    try {
        New-Item -ItemType Directory -Force -Path $BaseDir | Out-Null
        Add-Content -Path $LogFile -Value $line -Encoding UTF8
    } catch {}
    if ($script:LogBox) {
        $script:LogBox.AppendText($line + "`r`n")
        $script:LogBox.SelectionStart = $script:LogBox.Text.Length
        $script:LogBox.ScrollToCaret()
    }
}

function Load-State {
    if (Test-Path $StateFile) {
        $s = Get-Content $StateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        return @{ current = [string]$s.current; accounts = @($s.accounts | ForEach-Object { [string]$_ }) }
    }
    # First run: assume the official app is signed in as the default account
    # 首次執行：假設官方版目前登入的是預設帳號（可在介面改名）
    $default = T 'DefaultAccount'
    return @{ current = $default; accounts = @($default) }
}

function Save-State($state) {
    New-Item -ItemType Directory -Force -Path $BaseDir | Out-Null
    @{ current = $state.current; accounts = @($state.accounts); lang = $script:Lang } |
        ConvertTo-Json | Set-Content -Path $StateFile -Encoding UTF8
}

function Get-SnapshotPath([string]$account) {
    return Join-Path (Join-Path $ProfilesDir $account) 'LocalState'
}

function Test-ValidName([string]$name) {
    if ([string]::IsNullOrWhiteSpace($name)) { return $false }
    return $name -notmatch '[\\/:*?"<>|]'
}

function Get-OfficialProcesses {
    return @(Get-Process -Name 'Muse.Root', 'Muse.ChromeHost' -ErrorAction SilentlyContinue)
}

function Stop-OfficialApp {
    $procs = Get-OfficialProcesses
    if ($procs.Count -eq 0) { Write-Log (T 'AppNotRunning'); return $true }
    Write-Log (T 'ClosingApp')
    foreach ($p in $procs) { try { [void]$p.CloseMainWindow() } catch {} }
    for ($i = 0; $i -lt 6; $i++) {
        Start-Sleep -Milliseconds 500
        if ((Get-OfficialProcesses).Count -eq 0) { Write-Log (T 'AppClosed'); return $true }
    }
    # Closing the window only minimizes to tray; the process stays.
    # 關視窗只會縮到系統匣，程序還在 -> 需要強制結束
    $answer = [System.Windows.Forms.MessageBox]::Show(
        (T 'ForceKillConfirm'), (T 'AppTitle'), 'YesNo', 'Warning')
    if ($answer -ne 'Yes') { Write-Log (T 'UserCancelledKill'); return $false }
    Write-Log (T 'ForceKilling')
    Get-OfficialProcesses | Stop-Process -Force -ErrorAction SilentlyContinue
    # Also stop the official app's WebView2 children (only those whose command
    # line contains Facebook.Muse; other apps are untouched).
    # 一併結束官方版的 WebView2 子程序（只殺指令列含 Facebook.Muse 的）
    Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -like '*Facebook.Muse*' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    for ($i = 0; $i -lt 10; $i++) {
        Start-Sleep -Milliseconds 500
        if ((Get-OfficialProcesses).Count -eq 0) { Write-Log (T 'AppFullyStopped'); return $true }
    }
    Write-Log (T 'AppStillRunning')
    return $false
}

function Start-OfficialApp {
    Write-Log (T 'Launching')
    Start-Process 'explorer.exe' -ArgumentList "shell:AppsFolder\$PackageFamily!App"
}

function Move-FolderSafe([string]$src, [string]$dst) {
    if (Test-Path $dst) { throw (T 'TargetExists' $dst) }
    New-Item -ItemType Directory -Force -Path (Split-Path $dst -Parent) | Out-Null
    Move-Item -LiteralPath $src -Destination $dst
    Write-Log (T 'Moved' $src $dst)
}

function Switch-Account([string]$target) {
    $state = Load-State
    if ($target -eq $state.current) {
        Write-Log (T 'AlreadyCurrent' $target)
        Start-OfficialApp
        return
    }
    $currentSnapshot = Get-SnapshotPath $state.current
    $targetSnapshot = Get-SnapshotPath $target
    # Validate before closing anything / 動手前先驗證
    if ((Test-Path $LocalState) -and (Test-Path $currentSnapshot)) {
        [System.Windows.Forms.MessageBox]::Show(
            (T 'SnapshotExists' $state.current), (T 'SnapshotExistsTitle'), 'OK', 'Error') | Out-Null
        Write-Log (T 'AbortSnapshotLog')
        return
    }
    $answer = [System.Windows.Forms.MessageBox]::Show(
        (T 'ConfirmSwitch' $target), (T 'AppTitle'), 'YesNo', 'Question')
    if ($answer -ne 'Yes') { return }

    if (-not (Stop-OfficialApp)) { return }
    Start-Sleep -Milliseconds 800  # let file locks release / 等檔案鎖釋放

    $movedCurrent = $false
    try {
        if (Test-Path $LocalState) {
            Move-FolderSafe $LocalState $currentSnapshot
            $movedCurrent = $true
        } else {
            Write-Log (T 'NoLocalState')
        }
        if (Test-Path $targetSnapshot) {
            Move-FolderSafe $targetSnapshot $LocalState
            Write-Log (T 'LoadedSnapshot' $target)
        } else {
            Write-Log (T 'FreshStart' $target)
        }
        $state.current = $target
        Save-State $state
        Write-Log (T 'SwitchDone' $target)
    } catch {
        Write-Log (T 'ErrorPrefix' $_.Exception.Message)
        # Rollback / 回滾
        if ($movedCurrent -and -not (Test-Path $LocalState) -and (Test-Path $currentSnapshot)) {
            try {
                Move-Item -LiteralPath $currentSnapshot -Destination $LocalState
                Write-Log (T 'RolledBack')
            } catch {
                Write-Log (T 'RollbackFailed' $_.Exception.Message $currentSnapshot)
            }
        }
        [System.Windows.Forms.MessageBox]::Show(
            (T 'SwitchFailed'), (T 'SwitchFailedTitle'), 'OK', 'Error') | Out-Null
        return
    }
    Start-OfficialApp
}

function Backup-Current {
    $state = Load-State
    $answer = [System.Windows.Forms.MessageBox]::Show(
        (T 'BackupConfirm' $state.current), (T 'BackupTitle'), 'YesNo', 'Question')
    if ($answer -ne 'Yes') { return }
    if (-not (Test-Path $LocalState)) {
        [System.Windows.Forms.MessageBox]::Show((T 'BackupNoFolder'), (T 'BackupTitle'), 'OK', 'Warning') | Out-Null
        return
    }
    if (-not (Stop-OfficialApp)) { return }
    Start-Sleep -Milliseconds 800
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $dst = Join-Path $BaseDir "backups\$stamp-$($state.current)\LocalState"
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    Write-Log (T 'BackingUp' $dst)
    & robocopy $LocalState $dst /E /NFL /NDL /NJH /NJS /R:2 /W:1 | Out-Null
    if ($LASTEXITCODE -lt 8) {
        Write-Log (T 'BackupDone')
        [System.Windows.Forms.MessageBox]::Show((T 'BackupDoneMsg' $dst), (T 'BackupTitle'), 'OK', 'Information') | Out-Null
    } else {
        Write-Log (T 'BackupIncomplete' $LASTEXITCODE)
        [System.Windows.Forms.MessageBox]::Show((T 'BackupIncompleteMsg'), (T 'BackupTitle'), 'OK', 'Warning') | Out-Null
    }
    Start-OfficialApp
}

# ---- Single instance / 單一實例 ----
$mutex = New-Object System.Threading.Mutex($false, 'MuseOfficialSwitcher')
if (-not $mutex.WaitOne(0)) {
    [System.Windows.Forms.MessageBox]::Show((T 'AlreadyRunning'), (T 'AppTitle'), 'OK', 'Information') | Out-Null
    exit
}

# ---- CLI mode for desktop shortcuts / 命令列模式（給桌面捷徑用）----
#   MuseOfficialSwitcher.bat -SwitchTo Work
if ($SwitchTo) {
    $state = Load-State
    if ($state.accounts -notcontains $SwitchTo) {
        $state.accounts += $SwitchTo
        Save-State $state
    }
    Switch-Account $SwitchTo
    exit
}

# ---- UI / 介面 ----
$null = Load-State  # apply saved language / 套用已儲存語言

$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(460, 520)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font('Microsoft JhengHei', 11)

$title = New-Object System.Windows.Forms.Label
$title.Location = New-Object System.Drawing.Point(16, 8)
$title.Size = New-Object System.Drawing.Size(348, 42)
$title.AutoSize = $false
$title.TextAlign = 'MiddleLeft'
$form.Controls.Add($title)

$btnLang = New-Object System.Windows.Forms.Button
$btnLang.Location = New-Object System.Drawing.Point(376, 12)
$btnLang.Size = New-Object System.Drawing.Size(64, 32)
$form.Controls.Add($btnLang)

$panel = New-Object System.Windows.Forms.FlowLayoutPanel
$panel.Location = New-Object System.Drawing.Point(12, 56)
$panel.Size = New-Object System.Drawing.Size(424, 168)
$panel.FlowDirection = 'TopDown'
$panel.WrapContents = $false
$panel.AutoScroll = $true
$form.Controls.Add($panel)

function Refresh-Buttons {
    $state = Load-State
    $panel.Controls.Clear()
    foreach ($account in $state.accounts) {
        $btn = New-Object System.Windows.Forms.Button
        $btn.Size = New-Object System.Drawing.Size(400, 44)
        $btn.Font = New-Object System.Drawing.Font('Microsoft JhengHei', 13)
        if ($account -eq $state.current) {
            $btn.Text = T 'Current' $account
            $btn.BackColor = [System.Drawing.Color]::FromArgb(37, 99, 235)
            $btn.ForeColor = [System.Drawing.Color]::White
        } else {
            $hasSnapshot = Test-Path (Get-SnapshotPath $account)
            $btn.Text = if ($hasSnapshot) { $account } else { T 'NotSignedIn' $account }
        }
        $target = $account
        $btn.Add_Click({ Switch-Account $target; Refresh-Buttons }.GetNewClosure())
        $panel.Controls.Add($btn)
    }
}

$btnAdd = New-Object System.Windows.Forms.Button
$btnAdd.Location = New-Object System.Drawing.Point(16, 232)
$btnAdd.Size = New-Object System.Drawing.Size(130, 36)
$btnAdd.Add_Click({
    $name = [Microsoft.VisualBasic.Interaction]::InputBox((T 'AddPrompt'), (T 'AddAccount'), '')
    $name = $name.Trim()
    if (-not $name) { return }
    if (-not (Test-ValidName $name)) {
        [System.Windows.Forms.MessageBox]::Show((T 'InvalidName'), (T 'AddAccount'), 'OK', 'Warning') | Out-Null
        return
    }
    $state = Load-State
    if ($state.accounts -contains $name) {
        [System.Windows.Forms.MessageBox]::Show((T 'NameExists' $name), (T 'AddAccount'), 'OK', 'Information') | Out-Null
        return
    }
    $state.accounts += $name
    Save-State $state
    Write-Log (T 'AccountAdded' $name)
    Refresh-Buttons
})
$form.Controls.Add($btnAdd)

$btnRename = New-Object System.Windows.Forms.Button
$btnRename.Location = New-Object System.Drawing.Point(154, 232)
$btnRename.Size = New-Object System.Drawing.Size(140, 36)
$btnRename.Add_Click({
    $state = Load-State
    $name = [Microsoft.VisualBasic.Interaction]::InputBox(
        (T 'RenamePrompt' $state.current), (T 'RenameTitle'), $state.current)
    $name = $name.Trim()
    if (-not $name -or $name -eq $state.current) { return }
    if (-not (Test-ValidName $name) -or ($state.accounts -contains $name)) {
        [System.Windows.Forms.MessageBox]::Show((T 'RenameInvalid'), (T 'RenameTitle'), 'OK', 'Warning') | Out-Null
        return
    }
    $oldDir = Join-Path $ProfilesDir $state.current
    if (Test-Path $oldDir) {
        Rename-Item -LiteralPath $oldDir -NewName $name
    }
    $state.accounts = @($state.accounts | ForEach-Object { if ($_ -eq $state.current) { $name } else { $_ } })
    $state.current = $name
    Save-State $state
    Write-Log (T 'Renamed' $name)
    Refresh-Buttons
})
$form.Controls.Add($btnRename)

$btnBackup = New-Object System.Windows.Forms.Button
$btnBackup.Location = New-Object System.Drawing.Point(302, 232)
$btnBackup.Size = New-Object System.Drawing.Size(134, 36)
$btnBackup.Add_Click({ Backup-Current })
$form.Controls.Add($btnBackup)

$btnOpen = New-Object System.Windows.Forms.Button
$btnOpen.Location = New-Object System.Drawing.Point(16, 276)
$btnOpen.Size = New-Object System.Drawing.Size(160, 36)
$btnOpen.Add_Click({ Start-OfficialApp })
$form.Controls.Add($btnOpen)

$versionLabel = New-Object System.Windows.Forms.Label
$versionLabel.Text = "v$Version"
$versionLabel.Location = New-Object System.Drawing.Point(392, 284)
$versionLabel.AutoSize = $true
$form.Controls.Add($versionLabel)

$script:LogBox = New-Object System.Windows.Forms.TextBox
$script:LogBox.Multiline = $true
$script:LogBox.ReadOnly = $true
$script:LogBox.ScrollBars = 'Vertical'
$script:LogBox.Location = New-Object System.Drawing.Point(16, 324)
$script:LogBox.Size = New-Object System.Drawing.Size(420, 140)
$script:LogBox.Font = New-Object System.Drawing.Font('Microsoft JhengHei', 9)
$form.Controls.Add($script:LogBox)

function Update-Texts {
    $form.Text = "$(T 'AppTitle') v$Version"
    $title.Text = T 'Hint'
    $btnLang.Text = if ($script:Lang -eq 'zh') { 'EN' } else { '中文' }
    $btnAdd.Text = T 'AddAccount'
    $btnRename.Text = T 'RenameCurrent'
    $btnBackup.Text = T 'Backup'
    $btnOpen.Text = T 'OpenApp'
    Refresh-Buttons
}

$btnLang.Add_Click({
    $script:Lang = if ($script:Lang -eq 'zh') { 'en' } else { 'zh' }
    Save-State (Load-State)
    Update-Texts
    Write-Log (T 'LanguageSwitched')
})

Update-Texts
$state = Load-State
Write-Log (T 'Started' $Version $state.current)
if (-not (Test-Path $StateFile)) {
    Save-State $state
    Write-Log (T 'FirstRun' $state.current)
}
[void]$form.ShowDialog()
