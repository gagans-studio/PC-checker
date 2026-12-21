<#
  pc-check.ps1  —  偽サポート詐欺被害疑いの一括点検（読み取り専用）
  ------------------------------------------------------------------
  やること : チェックリストの 2-1〜2-4 を自動で確認し、テキストのレポートを出力する
  やらないこと: 設定変更・削除・インストール・通信（ネットワークは切ったまま実行してよい）
  書き込むのは、レポートファイルと「証拠」フォルダへのコピーだけ
  実行方法 : pc-check.bat をダブルクリック（同梱）／または
             powershell -NoProfile -ExecutionPolicy Bypass -File .\pc-check.ps1
#>

[CmdletBinding()]
param(
    [string]$OutDir,
    [switch]$NoOpen
)

$ErrorActionPreference = 'SilentlyContinue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

if (-not $OutDir) {
    if ($PSScriptRoot) { $OutDir = $PSScriptRoot } else { $OutDir = (Get-Location).Path }
}
$OutDir = $OutDir.TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

$stamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
$outFile = Join-Path $OutDir ("pc-check-" + $env:COMPUTERNAME + "-" + $stamp + ".txt")
$evidDir = Join-Path $OutDir '証拠'

$script:log   = New-Object System.Collections.Generic.List[string]
$script:flags = New-Object System.Collections.ArrayList

function W([string]$s = '') { $script:log.Add($s) }
function H([string]$s) {
    W ''
    W ('=' * 62)
    W $s
    W ('=' * 62)
}
function Flag([string]$level, [string]$item, [string]$detail) {
    [void]$script:flags.Add([pscustomobject]@{ Level = $level; Item = $item; Detail = $detail })
}
function Kid([string]$p) { if (Test-Path -LiteralPath $p) { $p } }

# ---------------------------------------------------------------- 基本情報
H '基本情報（0. 前提）'
W ("日時        : " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
W ("PC名        : " + $env:COMPUTERNAME)
W ("ユーザー    : " + $env:USERNAME)
$os = Get-CimInstance Win32_OperatingSystem
if ($os) { W ("OS          : " + $os.Caption + " / build " + $os.BuildNumber) }
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
W ("管理者権限  : " + $isAdmin)
if (-not $isAdmin) { W "  ※ 管理者でないため、一部の項目（Defender / RDP / 復元 / タスク）は取れません。取れた範囲で判断してください。" }

$netUp = @(Get-NetAdapter | Where-Object Status -eq 'Up').Count
W ("有効なネット: " + $netUp + " 個  ※ 0 が望ましい（切ったまま点検）")

# ---------------------------------------------------------- 2-1 遠隔操作ソフト
H '[2-1] 遠隔操作ソフト（最重要）'

$remotePattern = '(?i)anydesk|teamviewer|quick ?assist|screenconnect|connectwise|supremo|rustdesk|logmein|gotoassist|goto assist|aeroamin|ammyy|getscreen|zoho ?assist|splashtop|remote utilities|iperius|dwagent|netviewer|ammyy|radmin|vnc'

# インストール済みアプリ（レジストリ）
W ''
W '--- インストール済みアプリ（遠隔操作系にヒットしたもの / 直近14日にインストールされたもの）'
$uninstallPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$apps = foreach ($p in $uninstallPaths) { Get-ItemProperty $p | Where-Object { $_.DisplayName } }
$hits = $apps | Where-Object { $_.DisplayName -match $remotePattern -or $_.Publisher -match $remotePattern }
if ($hits) {
    foreach ($a in $hits) {
        W ('  [ヒット] ' + $a.DisplayName + '  v' + $a.DisplayVersion + '  ' + $a.Publisher + '  install=' + $a.InstallDate)
        Flag 'RED' '[2-1] 遠隔操作ソフトがインストールされている' ($a.DisplayName + ' / ' + $a.InstallDate)
    }
} else { W '  （該当なし）' }

$recentApps = $apps | Where-Object {
    $_.InstallDate -match '^\d{8}$' -and ([datetime]::ParseExact($_.InstallDate, 'yyyyMMdd', $null) -gt (Get-Date).AddDays(-14))
} | Sort-Object InstallDate -Descending
if ($recentApps) {
    W ''
    W '--- 直近14日にインストールされたアプリ'
    foreach ($a in $recentApps) { W ('  ' + $a.InstallDate + '  ' + $a.DisplayName + '  v' + $a.DisplayVersion) }
}

# フォルダの存在
W ''
W '--- 遠隔操作ソフトのフォルダ'
$bases = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:LOCALAPPDATA, $env:APPDATA) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
$foundDir = $false
foreach ($b in $bases) {
    $d = Get-ChildItem -LiteralPath $b -Directory -Force | Where-Object { $_.Name -match $remotePattern }
    foreach ($x in $d) {
        $foundDir = $true
        W ('  [ヒット] ' + $x.FullName + '  (' + $x.LastWriteTime.ToString('yyyy-MM-dd HH:mm') + ')')
        Flag 'RED' '[2-1] 遠隔操作ソフトのフォルダがある' ($x.FullName)
    }
}
if (-not $foundDir) { W '  （該当なし）' }

# 実行中のプロセス・サービス
W ''
W '--- 実行中のプロセス（遠隔操作系）'
$procs = Get-Process | Where-Object { $_.ProcessName -match $remotePattern }
if ($procs) { foreach ($p in $procs) { W ('  [ヒット] ' + $p.ProcessName + ' (PID ' + $p.Id + ')'); Flag 'RED' '[2-1] 遠隔操作ソフトが実行中' ($p.ProcessName + ' PID ' + $p.Id) } }
else { W '  （該当なし）' }

W ''
W '--- サービス（遠隔操作系 / ユーザー書き込み可能な場所から動くもの）'
$svc = Get-CimInstance Win32_Service | Where-Object { $_.PathName -match $remotePattern -or $_.PathName -match '(?i)\\AppData\\|\\Temp\\|ProgramData' }
if ($svc) {
    foreach ($s in $svc) {
        W ('  ' + $s.State.PadRight(8) + ' ' + $s.Name + '  ' + $s.PathName)
        if ($s.PathName -match $remotePattern) { Flag 'RED' '[2-1] 遠隔操作のサービス' ($s.Name + ' ' + $s.PathName) }
        elseif ($s.PathName -match '(?i)\\AppData\\|\\Temp\\') { Flag 'YELLOW' '[2-3] ユーザー領域から動くサービス' ($s.Name + ' ' + $s.PathName) }
    }
} else { W '  （該当なし）' }

# 接続履歴（証拠）
W ''
W '--- 接続履歴ファイル（あれば中身を表示し、証拠フォルダにコピー）'
$evFiles = @(
    (Join-Path $env:ProgramFiles 'TeamViewer\Connections_incoming.txt'),
    (Join-Path $env:APPDATA 'AnyDesk\ad.trace'),
    (Join-Path $env:APPDATA 'AnyDesk\user.conf'),
    (Join-Path $env:PROGRAMDATA 'AnyDesk\system.conf'),
    (Join-Path $env:APPDATA 'RustDesk\config\RustDesk.toml')
)
$evFound = $false
foreach ($f in $evFiles) {
    if (Test-Path -LiteralPath $f) {
        $evFound = $true
        W ('  [あり] ' + $f + '  (' + (Get-Item -LiteralPath $f).LastWriteTime.ToString('yyyy-MM-dd HH:mm') + ')')
        if ($f -match 'Connections_incoming|RustDesk.toml|user.conf') {
            Get-Content -LiteralPath $f -TotalCount 20 | ForEach-Object { W ('      | ' + $_) }
        }
        if (-not (Test-Path -LiteralPath $evidDir)) { New-Item -ItemType Directory -Path $evidDir -Force | Out-Null }
        Copy-Item -LiteralPath $f -Destination $evidDir -Force
    }
}
$scDirs = Get-ChildItem -LiteralPath $env:PROGRAMDATA -Directory -Force | Where-Object { $_.Name -match '(?i)screenconnect|supremo|anydesk' }
foreach ($d in $scDirs) {
    $evFound = $true
    W ('  [あり] ' + $d.FullName)
    if (-not (Test-Path -LiteralPath $evidDir)) { New-Item -ItemType Directory -Path $evidDir -Force | Out-Null }
    Get-ChildItem -LiteralPath $d.FullName -File -Force -Recurse | Sort-Object LastWriteTime -Descending | Select-Object -First 10 | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $evidDir -Force }
}
if (-not $evFound) { W '  （該当なし）' }

# 現在の接続
W ''
W '--- 現在の外部への接続（ESTABLISHED）'
$conn = Get-NetTCPConnection -State Established | Where-Object { $_.RemoteAddress -notmatch '^(127\.|::1|0\.0\.0\.0)' }
if ($conn) {
    foreach ($c in $conn) {
        $pn = (Get-Process -Id $c.OwningProcess).ProcessName
        W ('  ' + $c.RemoteAddress.PadRight(16) + ':' + $c.RemotePort.ToString().PadRight(6) + '  <- ' + $pn + ' (PID ' + $c.OwningProcess + ')')
    }
} else { W '  （なし。ネットワークを切っていればこれが正常）' }

# ------------------------------------------------------------- 2-2 操作の痕跡
H '[2-2] キーボードで何を打たされたか'

W ''
W '--- RunMRU（Win+R で打った文字。a〜z の値）'
$run = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU'
if ($run) {
    $bad = @()
    foreach ($prop in $run.PSObject.Properties) {
        if ($prop.Name -match '^[a-z]$') {
            $v = [string]$prop.Value
            W ('  ' + $prop.Name + ' = ' + $v)
            if ($v -match '(?i)msra|cmd|powershell|pwsh|reg\s|regedit|curl|wget|bitsadmin|certutil|net\s+user|rundll32|mshta|wscript|cscript|ftp|http') { $bad += $v }
        }
    }
    if ($bad.Count -gt 0) { Flag 'RED' '[2-2] RunMRU に不審な実行履歴' ($bad -join ' / ') }
} else { W '  （記録なし＝一度も Win+R を使っていない、または消されている）' }

W ''
W '--- TypedPaths（エクスプローラのアドレスバーに打ったパス）'
$tp = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths'
if ($tp) { foreach ($prop in $tp.PSObject.Properties) { if ($prop.Name -match '^url') { W ('  ' + $prop.Value) } } } else { W '  （なし）' }

W ''
W '--- PowerShell のコマンド履歴'
$psHist = Join-Path $env:APPDATA 'Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt'
if (Test-Path -LiteralPath $psHist) {
    W ('  ' + $psHist)
    Get-Content -LiteralPath $psHist -Tail 40 | ForEach-Object { W ('  | ' + $_) }
    if (-not (Test-Path -LiteralPath $evidDir)) { New-Item -ItemType Directory -Path $evidDir -Force | Out-Null }
    Copy-Item -LiteralPath $psHist -Destination $evidDir -Force
} else { W '  （履歴ファイルなし）' }

W ''
W '--- 直近7日の実行ファイル（%TEMP% / %LOCALAPPDATA% / Downloads / ProgramData）'
$scanDirs = @($env:LOCALAPPDATA, $env:TEMP, (Join-Path $env:USERPROFILE 'Downloads'), $env:ProgramData) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
$execExt = '^\.(exe|msi|msix|bat|cmd|ps1|vbs|js|jse|scr|lnk|zip|rar|7z|iso)$'
foreach ($d in $scanDirs) {
    W ('  --- ' + $d)
    $recent = Get-ChildItem -LiteralPath $d -File -Force | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-7) } | Sort-Object LastWriteTime -Descending
    if ($recent) {
        foreach ($f in ($recent | Select-Object -First 20)) { W ('    ' + $f.LastWriteTime.ToString('MM-dd HH:mm') + '  ' + ([string]$f.Length).PadLeft(9) + '  ' + $f.Name) }
        $hot = $recent | Where-Object { $_.Extension -match $execExt -and $_.LastWriteTime -gt (Get-Date).AddDays(-3) }
        if ($hot) { Flag 'YELLOW' '[2-2] 直近3日の実行ファイル' (((($hot | ForEach-Object { $_.Name }) -join ', ')) + '  (' + $d + ')') }
    } else { W '    （直近7日の更新なし）' }
}

# ------------------------------------------------------ 2-3 仕込まれた設定
H '[2-3] 仕込まれた設定（永続化）'

W ''
W '--- Defender の除外・状態'
$mp = Get-MpPreference
if ($mp) {
    $ex = @()
    foreach ($n in 'ExclusionPath', 'ExclusionExtension', 'ExclusionProcess', 'ExclusionIpAddress') {
        $v = $mp.$n
        if ($v) { foreach ($x in $v) { $ex += ($n + '=' + $x) } }
    }
    if ($ex.Count -gt 0) {
        foreach ($x in $ex) { W ('  [除外] ' + $x) }
        Flag 'RED' '[2-3] Defender の除外設定が入っている' ($ex -join ' / ')
    } else { W '  除外設定: なし（正常）' }
    W ('  DisableRealtimeProtection : ' + $mp.DisableRealtimeMonitoring)
    W ('  DisableBehaviorMonitoring : ' + $mp.DisableBehaviorMonitoring)
    W ('  DisableIOAVProtection     : ' + $mp.DisableIOAVProtection)
    if ($mp.DisableRealtimeMonitoring) { Flag 'RED' '[2-3] Defender のリアルタイム保護が無効' '-' }
    $cs = Get-MpComputerStatus
    if ($cs) {
        W ('  RealTimeProtectionEnabled : ' + $cs.RealTimeProtectionEnabled)
        W ('  AntivirusEnabled          : ' + $cs.AntivirusEnabled)
        W ('  SignatureLastUpdated      : ' + $cs.AntivirusSignatureLastUpdated)
    }
} else { W '  （Defender の情報が取れません＝サードパーティ製AV、または管理者権限なし）' }

W ''
W '--- ローカルユーザー'
Get-LocalUser | ForEach-Object { W ('  ' + $_.Name + '  enabled=' + $_.Enabled + '  lastlogon=' + $_.LastLogon) }
W '--- 管理者グループ'
$admins = $null
try { $admins = Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop } catch {}
if (-not $admins) { try { $admins = Get-LocalGroupMember -Group 'Administrators' -ErrorAction Stop } catch {} }
if ($admins) { foreach ($m in $admins) { W ('  ' + $m.Name + '  (' + $m.ObjectClass + ')') } }
else {
    $g = net localgroup administrators 2>$null
    if ($g) { $g | Where-Object { $_ -and $_ -notmatch '^\s*(Alias|Comment|Members|The command|エイリアス|コメント|メンバー|-+|=+|$)' } | ForEach-Object { W ('  ' + $_) } }
}
$suspUser = Get-LocalUser | Where-Object { $_.Enabled -and $_.Name -notmatch '(?i)admin|user|guest|defaultaccount|wdagutility' -and $_.LastLogon -and $_.LastLogon -gt (Get-Date).AddDays(-14) }
if ($suspUser) { Flag 'YELLOW' '[2-3] 最近ログインした見慣れないユーザー' (($suspUser | ForEach-Object { $_.Name }) -join ', ') }

W ''
W '--- タスクスケジューラ（直近14日に登録されたもの）'
$tasks = Get-ScheduledTask | ForEach-Object {
    $d = $null
    try { $d = [datetime]::Parse($_.Date, [Globalization.CultureInfo]::InvariantCulture) } catch {}
    [pscustomobject]@{ Name = $_.TaskName; Path = $_.TaskPath; Raw = $_.Date; When = $d; State = $_.State }
}
$recentTasks = $tasks | Where-Object { $_.When -and $_.When -gt (Get-Date).AddDays(-14) } | Sort-Object When -Descending
if ($recentTasks) {
    foreach ($t in $recentTasks) { W ('  ' + $t.When.ToString('yyyy-MM-dd HH:mm') + '  ' + $t.Path + $t.Name + '  [' + $t.State + ']') }
    $odd = $recentTasks | Where-Object { $_.Name -notmatch '(?i)microsoft|windows|update|onedrive|edge|chrome|office|defender|adobe|nvidia|intel|dropbox|zoom|teams' }
    if ($odd) { Flag 'YELLOW' '[2-3] 直近に登録された不審なタスク' (($odd | ForEach-Object { $_.Path + $_.Name }) -join ' / ') }
} else { W '  （該当なし）' }

W ''
W '--- 自動起動（Run / RunOnce / スタートアップ フォルダ）'
$runKeys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce'
)
foreach ($k in $runKeys) {
    $item = Get-ItemProperty $k
    if ($item) {
        foreach ($prop in $item.PSObject.Properties) {
            if ($prop.Name -match '^(PSPath|PSParentPath|PSChildName|PSDrive|PSProvider)$') { continue }
            W ('  ' + $k.Split('\')[-1] + ' :: ' + $prop.Name + ' = ' + $prop.Value)
            if ([string]$prop.Value -match '(?i)\\AppData\\|\\Temp\\|ProgramData|powershell|mshta|rundll32|\.js|\.vbs') {
                Flag 'YELLOW' '[2-3] 不審な自動起動の登録' ($prop.Name + ' = ' + $prop.Value)
            }
        }
    }
}
$startupDirs = @((Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'), (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Startup'))
foreach ($sd in $startupDirs) {
    if (Test-Path -LiteralPath $sd) {
        $f = Get-ChildItem -LiteralPath $sd -File -Force
        if ($f) { foreach ($x in $f) { W ('  startup\ ' + $x.Name + '  (' + $x.LastWriteTime.ToString('yyyy-MM-dd') + ')') } }
    }
}

W ''
W '--- RDP / リモートアシスタンス'
$rdp = Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server'
if ($rdp) {
    W ('  fDenyTSConnections = ' + $rdp.fDenyTSConnections + '   (1=無効で正常 / 0=有効で危険)')
    if ($rdp.fDenyTSConnections -eq 0) { Flag 'RED' '[2-3] リモートデスクトップが有効化されている' 'fDenyTSConnections=0' }
}
$ra = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance'
if ($ra) {
    W ('  fAllowToGetHelp    = ' + $ra.fAllowToGetHelp + '   (0=無効が望ましい)')
    if ($ra.fAllowToGetHelp -eq 1) { Flag 'YELLOW' '[2-3] リモートアシスタンス（招待）が許可されている' 'fAllowToGetHelp=1' }
}
W '  --- RemoteAssistance のイベントログ'
$raLog = Get-WinEvent -LogName 'Microsoft-Windows-RemoteAssistance/Operational' -MaxEvents 10
if ($raLog) { foreach ($e in $raLog) { W ('    ' + $e.TimeCreated + '  id=' + $e.Id + '  ' + $e.LevelDisplayName) }; Flag 'YELLOW' '[2-3] リモートアシスタンスの実行記録あり' 'イベントログ参照' }
else { W '    （記録なし、またはログが無効）' }

W ''
W '--- プロキシ / DNS / hosts'
$ie = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
if ($ie) {
    W ('  ProxyEnable = ' + $ie.ProxyEnable + '  ProxyServer = ' + $ie.ProxyServer + '  AutoConfigURL = ' + $ie.AutoConfigURL)
    if ($ie.ProxyEnable -eq 1 -or $ie.AutoConfigURL) { Flag 'YELLOW' '[2-3] プロキシが設定されている' (([string]$ie.ProxyServer) + ' ' + [string]$ie.AutoConfigURL) }
}
$w = netsh winhttp show proxy 2>$null
if ($w) { $w | ForEach-Object { W ('  ' + $_) } }
Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses } | ForEach-Object { W ('  DNS ' + $_.InterfaceAlias + ' : ' + ($_.ServerAddresses -join ', ')) }
$hostsPath = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
if (Test-Path -LiteralPath $hostsPath) {
    $lines = Get-Content -LiteralPath $hostsPath | Where-Object { $_ -and $_.Trim() -ne '' -and $_ -notmatch '^\s*#' }
    if ($lines) {
        W '  --- hosts の有効な行'
        $lines | ForEach-Object { W ('    ' + $_) }
        Flag 'YELLOW' '[2-3] hosts ファイルに追記がある' ($lines -join ' / ')
    } else { W '  hosts: 追記なし（正常）' }
    if (-not (Test-Path -LiteralPath $evidDir)) { New-Item -ItemType Directory -Path $evidDir -Force | Out-Null }
    Copy-Item -LiteralPath $hostsPath -Destination (Join-Path $evidDir 'hosts.txt') -Force
}

W ''
W '--- ルート証明書（直近1年に追加されたもの。Windows Update で正当に増えることもある＝参考情報）'
$certs = @()
foreach ($store in 'LocalMachine', 'CurrentUser') {
    $certs += Get-ChildItem "Cert:\$store\Root" | Where-Object { $_.NotBefore -gt (Get-Date).AddDays(-365) } | Select-Object @{n = 'Store'; e = { $store } }, Subject, NotBefore, Thumbprint, @{n = 'Issuer'; e = { $_.Issuer } }
}
if ($certs) {
    foreach ($c in $certs) { W ('  ' + $c.Store.PadRight(12) + ' ' + $c.NotBefore.ToString('yyyy-MM-dd') + '  ' + $c.Subject) }
    Flag 'INFO' '[2-3] 直近1年のルート証明書' ($certs.Count.ToString() + ' 件。発行元が身に覚えのないものだけ要注意')
} else { W '  （該当なし）' }

W ''
W '--- Windows Update / 復元 / ポリシー'
$wu = Get-Service wuauserv
if ($wu) { W ('  wuauserv = ' + $wu.Status + ' / ' + $wu.StartType) }
$ux = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
if ($ux) {
    W ('  PauseUpdatesExpiryTime = ' + $ux.PauseUpdatesExpiryTime + '  PauseFeatureUpdatesStartTime = ' + $ux.PauseFeatureUpdatesStartTime)
    if ($ux.PauseFeatureUpdatesStartTime -or $ux.PauseQualityUpdatesStartTime) { Flag 'YELLOW' '[2-3] Windows Update が一時停止されている' '-' }
}
$rp = Get-ComputerRestorePoint
if ($rp) { W ('  復元ポイント: ' + $rp.Count + ' 件 最新=' + ($rp | Sort-Object CreationTime -Descending | Select-Object -First 1).CreationTime) }
else { W '  復元ポイント: 取得できない（復元が無効の可能性。それ自体が材料）' }
foreach ($pol in 'HKLM:\SOFTWARE\Policies\Google\Chrome\ExtensionInstallForcelist', 'HKLM:\SOFTWARE\Policies\Microsoft\Edge\ExtensionInstallForcelist') {
    $p = Get-ItemProperty $pol
    if ($p) { foreach ($prop in $p.PSObject.Properties) { if ($prop.Name -match '^\d+$') { W ('  [強制拡張] ' + $pol + ' -> ' + $prop.Value); Flag 'RED' '[2-3] 拡張機能がポリシーで強制インストールされている' ([string]$prop.Value) } } }
}

# ------------------------------------------------------------- 2-4 ブラウザ
H '[2-4] ブラウザ（拡張機能・通知の許可・保存パスワード）'
$browsers = @(
    @{ Name = 'Chrome'; Base = (Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data') },
    @{ Name = 'Edge';   Base = (Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data') }
)
$anyBrowser = $false
foreach ($b in $browsers) {
    if (-not (Test-Path -LiteralPath $b.Base)) { continue }
    $anyBrowser = $true
    $profiles = Get-ChildItem -LiteralPath $b.Base -Directory -Force | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' }
    foreach ($pf in $profiles) {
        W ''
        W ('--- ' + $b.Name + ' / ' + $pf.Name + '  (' + $pf.FullName + ')')
        $extDir = Join-Path $pf.FullName 'Extensions'
        if (Test-Path -LiteralPath $extDir) {
            Get-ChildItem -LiteralPath $extDir -Directory -Force | ForEach-Object {
                $id = $_.Name
                $mf = Get-ChildItem -LiteralPath $_.FullName -Recurse -Filter 'manifest.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
                $nm = ''; $ver = ''
                if ($mf) { try { $j = Get-Content -LiteralPath $mf.FullName -Raw -Encoding UTF8 | ConvertFrom-Json; $nm = [string]$j.name; $ver = [string]$j.version } catch {} }
                W ('  [拡張] ' + $nm + '  v' + $ver + '  id=' + $id + '  (' + $_.LastWriteTime.ToString('yyyy-MM-dd') + ')')
                if ($_.LastWriteTime -gt (Get-Date).AddDays(-14)) { Flag 'YELLOW' '[2-4] 直近に追加されたブラウザ拡張' ($b.Name + ' ' + $nm + ' id=' + $id) }
            }
        } else { W '  [拡張] なし' }

        $pref = Join-Path $pf.FullName 'Preferences'
        if (Test-Path -LiteralPath $pref) {
            try {
                $p = Get-Content -LiteralPath $pref -Raw -Encoding UTF8 | ConvertFrom-Json
                $n = $p.profile.content_settings.exceptions.notifications
                if ($n) {
                    W '  [通知の許可]'
                    foreach ($prop in $n.PSObject.Properties) { W ('    ' + $prop.Name) }
                    Flag 'YELLOW' '[2-4] 通知を許可しているサイトがある' ($b.Name + ' ' + (($n.PSObject.Properties.Name) -join ', '))
                } else { W '  [通知の許可] なし' }
                if ($p.session.startup_urls) { W ('  [起動時のURL] ' + ($p.session.startup_urls -join ', ')) }
                elseif ($p.session.restore_on_startup -eq 4) { W ('  [起動時のURL] ' + ($p.session.startup_urls -join ', ')) }
                if ($p.homepage) { W ('  [ホームページ] ' + $p.homepage) }
            } catch { W '  (Preferences を読めませんでした)' }
        }
        $ld = Join-Path $pf.FullName 'Login Data'
        if (Test-Path -LiteralPath $ld) {
            W ('  [保存パスワードDB] あり  ' + (Get-Item -LiteralPath $ld).Length + ' bytes  ※ 中身は暗号化されているが、ログイン中なら一括エクスポートできる')
        } else { W '  [保存パスワードDB] なし' }
    }
}
if (-not $anyBrowser) { W '  （Chrome / Edge のデータが見つかりません）' }

# ------------------------------------------------------------------ 判定
H '判定（この結果を 3. の判断に使う）'
if ($script:flags.Count -eq 0) {
    W '  明確な異常は見つかりませんでした。'
    W '  ただし、本人が「遠隔操作を許可した」「画面を見せた」と言っている場合は、痕跡が残らないこともあるので再インストールを推奨。'
} else {
    foreach ($f in ($script:flags | Sort-Object Level)) { W ('  [' + $f.Level.PadRight(6) + '] ' + $f.Item + ' : ' + $f.Detail) }
}
$red = @($script:flags | Where-Object { $_.Level -eq 'RED' }).Count
$yellow = @($script:flags | Where-Object { $_.Level -eq 'YELLOW' }).Count
W ''
if ($red -gt 0) {
    W ('  ===> 判定: 再インストール推奨（RED ' + $red + ' 件）')
} elseif ($yellow -gt 0) {
    W ('  ===> 判定: 要注意。人が見て判断（YELLOW ' + $yellow + ' 件）。遠隔操作を許可した自覚があれば再インストール推奨')
} else {
    W '  ===> 判定: 明確な痕跡なし（2-2 の目視確認と本人の聞き取りで最終判断）'
}
W ''
W '※ このスクリプトは読み取りのみ。設定変更・削除・通信はしていません。'
W ('※ レポート: ' + $outFile)

# ------------------------------------------------------------------ 保存
$text = ($script:log -join "`r`n")
$text | Out-File -FilePath $outFile -Encoding utf8 -Force
Write-Host ''
Write-Host ('レポートを保存しました: ' + $outFile)
Write-Host ('RED=' + $red + ' / YELLOW=' + $yellow + '  （判定はレポートの最後）')
if (-not $NoOpen) { try { Start-Process notepad.exe -ArgumentList ('"' + $outFile + '"') } catch {} }
