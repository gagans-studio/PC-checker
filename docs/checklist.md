# 電話サポート詐欺（偽Microsoft）被害疑い — 初動チェックリスト

前提: 偽の警告バナー → 偽サポート番号に電話 → 約30分通話 → クレカ等を聞かれた → 途中で気づいて切断。
**30分は短い方だが、遠隔操作ソフトを入れられていた場合は時間の長さは関係ない。**

---

## 0. まず「渡った可能性が高い情報」を確定させる
聞き取り（本人に思い出してもらう。PCより先にこれ）:
- [ ] 氏名・生年月日・住所・電話番号・メールアドレスを言ったか
- [ ] クレジットカード番号／有効期限／セキュリティコード／名義 を言ったか
- [ ] ネットバンキングのID・パスワード・口座番号
- [ ] PCに**遠隔操作ソフトを入れさせられたか**（「画面を見せて」と言われて何かインストールした／コードを入力した／Win+R に文字を打った）
- [ ] キーボードの前に座らされて何か入力したか（コマンド、ブラウザのコンソール、URL）
- [ ] スマホに届いたSMS・ワンタイムパスワードを読み上げたか
- [ ] お金を払ったか（コンビニ払い・ギフトカード・振込）
- [ ] 通話時刻・相手の番号（メモ／着信履歴のスクショ）

---

## 1. PCを触る前にやること（最優先・順番厳守）
- [ ] **カード会社に電話 → 利用停止＋再発行＋不正利用の申告**。明細を直近分確認（少額のテスト決済が来ていないか）
- [ ] ネットバンキングを使っていたなら銀行へ連絡、振込履歴を確認
- [ ] **相手の番号にかけ直さない／折り返しに出ない**（二次詐欺の入口）
- [ ] PCをネットワークから切る: LANケーブルを抜く、Wi-Fiをオフ（**電源は落とさない**）
- [ ] パスワード変更は**感染していない端末（スマホ・別PC）から**。順番: メール → 銀行/カード → Amazon/PayPal → SNS → クラウド
- [ ] メールの2段階認証を確認。転送設定・自動振り分けルール・アプリパスワード・不審なログイン履歴を確認（乗っ取りの常套手段）
- [ ] スマホ側: キャリアに相談（SIM乗っ取り・機種変更の抑止）

---

## 2. PC側の確認 — やり方（確認したらチェックを付ける）

### 2-0 心得（守らないと証拠が消える）
- [ ] 画面の記録は**スマホで撮る**（Win+Shift+S のスクショは感染端末の中に保存されるので証拠にならない）
- [ ] ネットワークは切ったままで作業する
- [ ] **RunMRU を見終わるまで「Win+R」を使わない** — 使うと 2-2 の記録が上書きされる。パスを開くときは**エクスプローラのアドレスバー**に貼る
- [ ] 消さない・直さない・インストールしない（見るだけ。対処は 3. の判断のあと）
- [ ] 管理者PowerShell を用意: スタート → `powershell` と入力 → 右クリック → 「管理者として実行」（以下【管理者】の項目で使う）
- [ ] 時間がない時はこの順で: ①遠隔操作ソフト → ②RunMRU → ③Defender の除外 → ④新規ユーザー → ⑤新規タスク（約15分）
- [ ] （任意・時短）一括点検スクリプトを実行: `pc-check.bat` をダブルクリック → 結果は同じフォルダに `pc-check-<PC名>-<日時>.txt` で保存される。**読み取り専用**で、通信もしない。以下 2-1〜2-4 は、その結果を見ながら目視で裏を取るために使う

### 2-1 遠隔操作ソフトが入っていないか（最重要）
- [ ] **アプリ一覧**: 設定 → アプリ → インストールされているアプリ → 並べ替えを「インストール日時」に（Win10 は 設定 → アプリ → アプリと機能 → 「インストール日時」列）
  - 当日・直近の日付のものを上から見る
  - 探す名前: AnyDesk / TeamViewer / Quick Assist / ScreenConnect（ConnectWise） / Supremo / RustDesk / LogMeIn / GoTo / AeroAdmin / Ammyy / Getscreen / Zoho Assist / Chrome リモートデスクトップ
  - Quick Assist は Microsoft 署名の正規アプリ。入っていても即アウトではない → 使われた形跡を下で見る
- [ ] `%LOCALAPPDATA%` を開き「更新日時」列で降順
- [ ] `%TEMP%`（＝ AppData\Local\Temp）を同上
- [ ] `%USERPROFILE%\Downloads` を同上
- [ ] `C:\ProgramData` を同上
  - 見るもの: 当日の `.exe` / `.msi` / `.zip` / `.bat`、意味不明な英数字フォルダ、`anydesk.exe`、`supremo.exe`、`*_Client_*.exe`（ScreenConnect はランダム名フォルダに入る）
- [ ] TeamViewer の接続履歴: `C:\Program Files\TeamViewer\Connections_incoming.txt` をメモ帳で開く → **接続元IPと時刻が残る**
- [ ] AnyDesk: `%APPDATA%\AnyDesk\`（`ad.trace` / `user.conf`）、`%PROGRAMDATA%\AnyDesk\system.conf`
- [ ] ScreenConnect（ConnectWise Control）: **詐欺で最もよく使われる遠隔操作ツール**
  - アプリ一覧では「ScreenConnect Client (ランダムな英数字)」／提供元 ConnectWise として表示される
  - 本体: `C:\Program Files (x86)\ScreenConnect Client (xxxx)\`（xxxx はインスタンスID）
  - ログ・設定: `%PROGRAMDATA%\ScreenConnect Client (xxxx)\` の `client.log` / `system.config` → **最終更新日時＝最後に接続された時刻の目安**
  - サービス: `Get-CimInstance Win32_Service | Where-Object {$_.Name -match 'ScreenConnect'}`（`ImagePath` に `--relay` や `--config` が出る）
  - 実行させられたファイルの残骸: `%TEMP%` / `Downloads` の `Support (xxxx).exe` など
  - **見つけたら RED。この時点で「再インストール・または破棄」が確定**（削除しても取り返しはつかない）
  - 証拠として残すもの: アプリ一覧の画面（名前・提供元・インストール日時）／フォルダのパスと更新日時／`client.log` の末尾／サービス名
- [ ] RustDesk: `%APPDATA%\RustDesk\config\RustDesk.toml`、`%APPDATA%\RustDesk\log\`
- [ ] クイックアシスト: `eventvwr.msc` → アプリケーションとサービスログ → Microsoft → Windows → **RemoteAssistance** → Operational（ログが無効なことも多い）
- [ ] 今つながっていないか（A: タスクマネージャー）
  - `Ctrl+Shift+Esc` → 小さなウィンドウなら「詳細」をクリック → 左の `≡` から「ユーザー」タブ
  - 見る列: **ユーザー / 状態 / クライアント名**。自分のアカウント1つだけが「実行中」なら正常
  - 「切断」状態のセッションが残っている＝リモートで入って切られた可能性（RDP・リモートアシスタンスのときだけ出る。AnyDesk 等はここに出ない → 「詳細」タブ →「プロセス」で名前を探す）
- [ ] 今つながっていないか（B: コマンド）
  - 【管理者】PowerShell（スタート → `powershell` → 右クリック → 管理者として実行）で:
    `Get-NetTCPConnection -State Established | Select-Object RemoteAddress,RemotePort,@{n='App';e={(Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName}},OwningProcess`
  - 外部IP（52.x.x.x など）が出ていれば外部と通信中。`127.0.0.1` / `::1` は自分自身で無害
  - RemotePort の見どころ: 3389(RDP) / 5938(TeamViewer) / 7070(AnyDesk) / 8040-8041(ScreenConnect)
  - **ネットを切った状態で「何も出ない」が正常**。出たらその `App` を 2-1 と照合

→ **1つでも見つかったら、その時点で「再インストール確定」。以降の調査は記録目的だけ。**

### 2-2 キーボードで何を打たされたか（2-1 より先に見てもよい）

**順番が大事**: この節を読み終わるまで、PowerShell でコマンドを打たない。打つと履歴ファイルに自分のコマンドが追記され、相手の痕跡が埋もれる（読むだけ＝メモ帳で開くのは追記されない）。

- [ ] **RunMRU を regedit で見る**（スタートの検索欄に `regedit` → 右クリック → 「管理者として実行」→ はい）
  - 左ツリー: `HKEY_CURRENT_USER` → `Software` → `Microsoft` → `Windows` → `CurrentVersion` → `Explorer` → `RunMRU`
  - 右側に `a` `b` `c` … と `MRUList` が並ぶ。`a` が最新（最大26件）
  - 値をダブルクリックすると「値のデータ」で中身が見える → **読むだけで「キャンセル」**（OK は押さない）
  - 記録: 項目を右クリック →「コピー」→ メモ帳に貼る。画面はスマホで撮る
  - 要注意: `msra.exe`（クイックアシスト）/ `cmd` / `powershell` / `iex(` / `reg add` / `rundll32` / `mshta` / `certutil` / URL / `%TEMP%` 内の exe
- [ ] **PowerShell 履歴をメモ帳で開く**（コマンドは打たない）
  - エクスプローラのアドレスバーに `%APPDATA%\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt`
  - ファイルを右クリック →「プログラムから開く」→ メモ帳。**下が最新**なので末尾を見る
  - ファイルが無い＝一度も PowerShell を使っていない（正常）
- [ ] ブラウザ履歴（当日分）: `Ctrl+H`（Chrome / Edge）
  - 探す語: `supremo` / `anydesk` / `teamviewer` / `screenconnect` / `support` / `remote` / `connectwise`
  - 怪しい形: 数字だけのドメイン、`xn--` を含むドメイン、`blogspot` `wixsite` `weebly` `github.io` などの無料ホスティング
- [ ] ダウンロード（時刻が出るので確実）: `Ctrl+J`
  - 当日の `.exe` / `.msi` / `.zip` / `.crx` をメモ。「フォルダを表示」で保存先が開く
  - **まだ削除しない**（2-1 の B と照合する）

### 2-3 仕込まれた設定（永続化）

**ここから先は【管理者】PowerShell を使う**（スタート → `powershell` → 右クリック → 「管理者として実行」→ はい）。2-2 は読み終わった前提なので、ここでコマンドを打ってよい。

- [ ] **Defender の除外（本命）**
  - コマンド: `Get-MpPreference | Format-List ExclusionPath,ExclusionExtension,ExclusionProcess,DisableRealtimeMonitoring`
  - GUI: Windows セキュリティ → ウイルスと脅威の防止 →「設定の管理」→「除外」→「除外の追加または削除」
  - **除外が1件でもあれば RED**。`AppData` / `Temp` / `ProgramData` 配下や `*` は特に危険。空なら正常
  - 見方: `ExclusionPath    :` のように**コロンの後ろが空なら0件**（正常）。値が並んでいたら RED
  - `DisableRealTimeProtection : True` も RED（`False` が正常）
- [ ] **Defender が生きているか**
  - `Get-MpComputerStatus | Select-Object RealTimeProtectionEnabled,AntivirusEnabled,AntivirusSignatureLastUpdated`
  - 両方 `True` で定義が最近なら正常。`False` は止められている
- [ ] **ユーザーアカウント**
  - `Get-LocalUser | Select-Object Name,Enabled,LastLogon`／管理者グループ: `net localgroup administrators`
  - GUI: `lusrmgr.msc`（Pro 以上）
  - 見覚えのないユーザー、有効になった Guest、最近作られたもの → 要調査
- [ ] **タスク（当日作られたもの）**
  - `Get-ScheduledTask | Sort-Object Date -Descending | Select-Object -First 25 TaskName,TaskPath,Date`
  - `Date` が今日・昨日のもの、`\Microsoft\Windows\` 以外の怪しい名前
  - GUI: `taskschd.msc` →「タスク スケジューラ ライブラリ」→ 各タスクの「全般」タブに作成日時
- [ ] **スタートアップ**
  - タスクマネージャー →「スタートアップ アプリ」（「無効」にされたものも見る）
  - スタートアップ フォルダ: エクスプローラのアドレスバーに `shell:startup` と `shell:common startup`
  - レジストリ: `Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'`
- [ ] **サービス**
  - `Get-CimInstance Win32_Service | Where-Object {$_.PathName -match 'AppData|Temp|ProgramData'} | Select-Object Name,State,PathName`
  - ユーザーが書き込める場所から動くサービス＝強い異常サイン。GUI は `services.msc`（ただし起動パスは見えない）
- [ ] **RDP・リモートアシスタンス**
  - `(Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server').fDenyTSConnections` → **1 が正常**（0 は危険）
  - `(Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance').fAllowToGetHelp` → **0 が望ましい**
  - GUI: 設定 → システム → リモートデスクトップ（オフが正常）
  - 実行記録: `eventvwr.msc` → アプリケーションとサービスログ → Microsoft → Windows → **RemoteAssistance** → Operational（項目が無い＝ログ無効）
- [ ] **プロキシ**
  - `netsh winhttp show proxy` → 「Direct access (no proxy server).」なら正常
  - GUI: 設定 → ネットワークとインターネット → プロキシ（自動・手動ともオフが正常）
- [ ] **DNS**
  - `Get-DnsClientServerAddress -AddressFamily IPv4 | Select-Object InterfaceAlias,ServerAddresses`
  - 社内／ISP／`8.8.8.8`／`1.1.1.1` 以外の知らないIPが入っていたら要調査
  - または `ipconfig /all` の「DNS サーバー」
- [ ] **hosts**
  - エクスプローラで `C:\Windows\System32\drivers\etc\hosts` → 右クリック →「プログラムから開く」→ メモ帳
  - `#` で始まらない行が1行でもあれば追記あり（既定は空に近い）
- [ ] **ルート証明書（参考情報）**
  - `certmgr.msc`（現在のユーザー）／`certlm.msc`（ローカルコンピューター）→「信頼されたルート証明機関」→「証明書」
  - コマンド: `Get-ChildItem Cert:\LocalMachine\Root | Where-Object {$_.NotBefore -gt (Get-Date).AddDays(-365)} | Select-Object Subject,NotBefore`
  - Windows Update で正当に増えるので、**知らない発行元**（個人名・見慣れない社名）だけ要注意
- [ ] **最近インストールされたもの**
  - `Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | Where-Object {$_.InstallDate} | Sort-Object InstallDate -Descending | Select-Object -First 15 DisplayName,InstallDate`
  - GUI: 設定 → アプリ → 並べ替え「インストール日時」
- [ ] **Windows Update の一時停止／復元／強制拡張／通知オフ**
  - 設定 → Windows Update に「更新を再開」ボタンが出ていないか（出ていたら一時停止されている）
  - `Get-ComputerRestorePoint`（エラー＝復元が無効。それ自体が材料）
  - `Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Google\Chrome\ExtensionInstallForcelist'`、`'HKLM:\SOFTWARE\Policies\Microsoft\Edge\ExtensionInstallForcelist'`（値があれば拡張が強制インストール＝RED）
  - Windows セキュリティの通知がオフになっていないか

### 2-4 ブラウザ（拡張機能・通知・保存パスワード）

使っているブラウザ（Chrome / Edge）で、アドレスバーに下のURLを貼って進む。**両方入っていれば両方**。

- [ ] **拡張機能**
  - Chrome: `chrome://extensions`／Edge: `edge://extensions`
  - 右上の「デベロッパー モード」をオンにすると **ID** が出る（名前とIDをメモ）
  - 各拡張の「詳細」→「提供元」「サイトへのアクセス」を確認
  - **まだ削除しない**（メモしてから、判断後に外す）
  - 判断: 覚えのない拡張、名前が空欄や `__MSG_` で始まる、権限が「すべてのサイトのデータの読み取りと変更」
- [ ] **通知の許可（偽警告の再表示源）**
  - Chrome: `chrome://settings/content/notifications`／Edge: `edge://settings/content/notifications`
  - 「許可」に並ぶドメインを見る → 知らないものは右の「⋮」→「削除」（**ここは消してよい**）
  - 判断: 数字だけのドメイン、`xn--` 入り、`.top` `.xyz` `.click` など広告系
- [ ] **起動時のページ・検索エンジン・ホーム**
  - `chrome://settings/onStartup`（「特定のページを開く」に身に覚えのないURL）
  - `chrome://settings/search`（検索エンジンが知らないものに変わっていないか）
  - `chrome://settings/appearance`（ホームボタンのURL）
- [ ] **保存パスワードの件数**
  - `chrome://password-manager/passwords` → 一覧の**件数だけ**メモ（中身は見なくてよい）
  - **「エクスポート」は押さない**（押す必要はない。押すと自分で全部持ち出したことになる）
  - 判断: 1件でも保存していれば「漏れた前提」で、別端末から全部変更
- [ ] **ログイン中のセッションを切る（Cookie 窃取対策）**
  - Google: `myaccount.google.com/security` →「デバイス」→ 全部サインアウト
  - Microsoft: `account.microsoft.com/security` →「詳細オプション」→ サインアウト
  - Amazon・Apple・銀行・SNS も「ログイン中の端末」から全削除
  - 理由: Cookie を盗まれていると、パスワードを変えても2段階認証を回避される
- [ ] **プロファイルの数**（`Default` 以外に `Profile 1` などがあれば、その分も同じ確認をする）

### 2-5 結果を記録する
- [ ] 遠隔操作ソフト — あり / なし → メモ:
- [ ] RunMRU・PS 履歴 — 異常あり / なし → メモ:
- [ ] Defender の除外 — あり / なし → メモ:
- [ ] 新規ユーザー — あり / なし → メモ:
- [ ] 新規タスク・サービス — あり / なし → メモ:
- [ ] ルート証明書の追加 — あり / なし → メモ:
- [ ] ブラウザ拡張・通知 — あり / なし → メモ:
- [ ] 保存パスワードの件数 → メモ:

→「あり」が1つでも出たら **3. へ（クリーン再インストール）**。全部「なし」でも、2-1 で遠隔操作ソフトが入っていた／本人が「入れさせられた」と言ったなら再インストールを推奨。

---

## 3. 判断
- 1つでも「怪しい」が出たら → **OSクリーン再インストール**が最速で確実。除去掃除は時間対効果が悪い
- 何も出なくても、遠隔操作を許可した可能性があるなら再インストールを推奨
- データ救出: 写真・書類**だけ**を外付けへ。`.exe / .msi / .zip / .js / .lnk` は持ち込まない。別のクリーンなPCでスキャンしてから戻す
- OneDrive / Google ドライブの同期は停止（感染ファイルがクラウドに上がる／クラウドから戻る）
- 業務用PCなら**会社のIT部門に即連絡**。自分で触らないのが正解

---

## 4. やってはいけない
- 「今度こそ除去します」系の再電話・再遠隔操作の許可
- 感染端末でパスワード変更・ネットバンキング・カード情報の再入力
- 証拠を消す（削除より前にスクショとメモ）

---

## 5. 記録・届け出
- [ ] 時系列メモ: バナーを見た時刻 / 電話した時刻 / 切った時刻 / 伝えた情報
- [ ] 画面のスクショ（バナー、相手の指示画面、着信履歴）
- [ ] `証拠\` フォルダ（同梱スクリプトが作る）は**第三者にそのまま送らない** — PowerShell のコマンド履歴にパスワードやトークンが混ざることがある。共有するなら中身を確認してマスクしてから
- [ ] カード会社・銀行
- [ ] 警察相談窓口 #9110 / 消費生活センター 188
- [ ] 今後: 「Microsoftを名乗る電話」「銀行を名乗る電話」「返金します」は全て二次詐欺として扱う。Microsoftは警告画面に電話番号を出さない

---

## 6. データの移行とPCの破棄（再インストールしない場合）

### 6-1 移す前に
- [ ] **同期を止める**: OneDrive / Google ドライブ / iCloud / Dropbox を終了（感染ファイルをクラウドに上げない／クラウドから戻さない）。新PC側の同期も止めておく
- [ ] 移す物を先に決める（思いつきで丸ごとコピーしない）
- [ ] USB メモリを用意（**exFAT** が無難。FAT32 は1ファイル4GBまで）
- [ ] **パスワードの変更を先に済ませる**（別端末＝スマホから。このPCで変えない）

### 6-2 移す / 移さない
| 移す | 移さない |
|---|---|
| ドキュメント・写真・動画・音楽 | `.exe` `.msi` `.zip` `.js` `.bat` `.lnk` `.scr` |
| デスクトップの作業ファイル | `AppData` / `Program Files` / `ProgramData` |
| メールデータ（PST 等。移行前にスキャン） | ブラウザの**プロファイル本体**（`Login Data`・`Cookies`・`Extensions`） |
| ブックマーク（HTML にエクスポート） | 保存パスワード・Cookie |
| 自分で作った文書・年賀状データ等 | 出所不明のファイル |

### 6-3 移し方
- [ ] エクスプローラでコピー（USBへ）→ 新PCの**隔離フォルダ**へ入れる（いきなり元の場所に戻さない）
- [ ] 時短したい場合は同梱の **`usb-migrate.bat`**（元PCでダブルクリック → USBのドライブレターを入力）。デスクトップ／Documents／Pictures／Videos／Music／Downloads／Saved Games を、**実行ファイル系を除いて**コピーし、除外した実行ファイルの一覧を画面に出す。元PCは読み取りのみ
- [ ] 新PCで Defender の**完全スキャン**（Windows セキュリティ → ウイルスと脅威の防止 → スキャン オプション → 完全）を通す
- [ ] コピー後、**フォルダのプロパティでファイル数とサイズを突き合わせる**（欠けていないか）
- [ ] 新PCでパスワードを1から登録し直す（保存パスワードは移さない）
- [ ] **検証が終わるまで元PCを初期化・破棄しない**（コピー漏れの最後の砦）

### 6-4 破棄のしかた（データを残さない）
- [ ] **最強: 内蔵ドライブを取り出して物理破壊**（SSD は分解してフラッシュチップを割る／ドリルで穴あけ）。本体は自治体の小型家電回収へ
- [ ] **初期化ルート**: 設定 → システム → 回復 →「このPCをリセット」→ **すべて削除** → 「**ファイルの削除とドライブのクリーンアップ**」を選ぶ（数時間かかる。途中で電源を切らない）
- [ ] SSD は初期化しても完全消去とは限らない。**譲渡・売却なら消去証明つきの業者**に依頼するか、ドライブを交換して渡す
- [ ] リセット前に、Microsoft アカウントからデバイスを削除（`account.microsoft.com/devices`）、Apple は「探す」から削除、ブラウザの同期も解除
- [ ] **リセット完了画面・ドライブ破壊の写真を撮る**（カード会社や警察に出す可能性がある）

### 6-5 周辺も一緒に
- [ ] **Wi-Fi のパスワードを変更**（ネットワーク情報が渡っている可能性）
- [ ] ルーターの管理画面のパスワード変更／「リモート管理」が有効になっていないか確認
- [ ] 同じネットワークの他端末（家族のPC・NAS・スマホ）も一度スキャン
- [ ] スマホの 2段階認証を新端末で再設定

### 6-6 よくある抜け
- Windows / Office のライセンスは Microsoft アカウントに紐づくので、新PCでそのままサインインすればよい
- 「リセット」を選んでも **外付けHDD・USB・OneDrive の中身は消えない**（そちらは別途確認）
- 破棄したPCでしか使っていない 2段階認証アプリ・回復コードがないか確認してから破棄する
