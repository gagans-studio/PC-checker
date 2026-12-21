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
- [ ] ScreenConnect: `%PROGRAMDATA%\ScreenConnect Client*\` のログ
- [ ] RustDesk: `%APPDATA%\RustDesk\config\RustDesk.toml`、`%APPDATA%\RustDesk\log\`
- [ ] クイックアシスト: `eventvwr.msc` → アプリケーションとサービスログ → Microsoft → Windows → **RemoteAssistance** → Operational（ログが無効なことも多い）
- [ ] 今つながっていないか: タスクマネージャー → 「ユーザー」タブ／【管理者】`Get-NetTCPConnection -State Established | Select RemoteAddress,RemotePort,OwningProcess`

→ **1つでも見つかったら、その時点で「再インストール確定」。以降の調査は記録目的だけ。**

### 2-2 キーボードで何を打たされたか（2-1 より先に見てもよい）
- [ ] **RunMRU（最初に見る）**: `Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU'`、または `regedit` → `HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU`
  - `a`〜`z` の値に、打った文字が残る
  - 要注意: `msra.exe` / `cmd` / `powershell` / `control` / URL / 意味不明な1行スクリプト（**「これを打って」と1行コマンドを打たせるのが詐欺の定番手口**）
- [ ] PowerShell 履歴: `%APPDATA%\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt` をメモ帳で開く（cmd の履歴は既定で残らない）
- [ ] ブラウザ履歴の当日分: `supremo` / `anydesk` / `teamviewer` / `support` / `remote` / `connectwise`、数字だけのドメイン、`xn--` を含むドメイン
- [ ] ダウンロードの当日分: `chrome://downloads` または `edge://downloads`

### 2-3 仕込まれた設定（永続化）
- [ ] 【管理者】Defender の除外: `Get-MpPreference | fl ExclusionPath,ExclusionExtension,ExclusionProcess,DisableRealtimeMonitoring,DisableBehaviorMonitoring`
  - **除外パスが1つでも入っていたら、ほぼ確定でやられています**（検知させないための定番工作）
- [ ] 【管理者】Defender の状態: `Get-MpComputerStatus | select RealTimeProtectionEnabled,AntivirusEnabled`
- [ ] ユーザーアカウント: `net user` ／【管理者】`net localgroup administrators` ／ `Get-LocalUser` — 見覚えのないアカウント、有効化された Guest、最近作られたユーザー
- [ ] 【管理者】タスク: `Get-ScheduledTask | Sort-Object Date -Descending | Select-Object -First 20 TaskName,TaskPath,State,Date` — 作成日が当日のもの（`schtasks /query /fo LIST /v` でも可、長い）
- [ ] スタートアップ: タスクマネージャー → 「スタートアップ アプリ」（「無効」にされたものも見る）
- [ ] サービス: `Get-CimInstance Win32_Service | where {$_.PathName -match 'AppData|Temp|ProgramData'} | select Name,PathName,State` — ユーザーが書き込める場所から動くサービスは強い異常サイン
- [ ] 【管理者】RDP が開けられていないか: `Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' fDenyTSConnections`（`1` が正常＝無効、`0` は危険）
- [ ] プロキシ: `netsh winhttp show proxy`、設定 → ネットワークとインターネット → プロキシ
- [ ] DNS: `ipconfig /all` の「DNS サーバー」が知らないIPでないか（社内/ISP/8.8.8.8 等の有名どころ以外）
- [ ] hosts: `C:\Windows\System32\drivers\etc\hosts` をメモ帳で開く（`#` で始まらない行が増えていないか）
- [ ] ルート証明書: `certmgr.msc` → 「信頼されたルート証明機関」→「証明書」→ 発行日で並べ替え → **最近入った知らない発行元**（通信の盗み見＝MITM 用に置かれる）
- [ ] 最近入ったもの: `Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | Sort-Object InstallDate -Descending | Select-Object DisplayName,InstallDate -First 15`
- [ ] Windows Update が一時停止されていないか
- [ ] 復元: `Get-ComputerRestorePoint`（エラー＝復元が無効。それ自体が判断材料）
- [ ] セキュリティ通知がオフになっていないか

### 2-4 ブラウザ
- [ ] 拡張機能: `chrome://extensions` / `edge://extensions` / `about:addons` — 知らないもの・直近追加されたもの。**まだ削除しない、名前とIDをメモ**
- [ ] 通知の許可: `chrome://settings/content/notifications` / `edge://settings/content/notifications` — 「許可」に怪しいドメインが入っていないか（偽警告の再表示源。**ここは消してよい**）
- [ ] 起動時のページ・検索エンジン: `chrome://settings/onStartup`、`chrome://settings/search`
- [ ] 保存パスワードの**件数**をメモ: `chrome://password-manager/passwords` — 攻撃者は一括エクスポートできる → 保存分は全て漏れた前提で、**別端末から**変更
- [ ] 各サービスの「ログイン中の端末／セッション」から**全部ログアウト**（Cookie も盗まれている前提＝2段階認証を回避される）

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
- [ ] カード会社・銀行
- [ ] 警察相談窓口 #9110 / 消費生活センター 188
- [ ] 今後: 「Microsoftを名乗る電話」「銀行を名乗る電話」「返金します」は全て二次詐欺として扱う。Microsoftは警告画面に電話番号を出さない
