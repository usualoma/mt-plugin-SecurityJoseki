# SecurityJoseki

Movable Type の設定とファイルを読み取り、セキュリティの「定石」25 項目が守られているかを点検するプラグインです。項目ごとに判定と直し方を表示します。

- 読み取り専用です。設定もファイルも変更しません。
- 外部には何も送信しません。
- 脆弱性そのものは検出しません。A 判定は安全の証明ではありません。
- シックス・アパート公式のツールではありません。

名前の「Joseki」は囲碁の定石です。点検するのは、公式の[セキュリティ対策ガイド](https://www.movabletype.jp/guide/movable-type-security-guide.html)などで以前から勧められてきた、決まった手順ばかりです。

管理画面での実行例です。開発用の環境（Movable Type 9.3.1）で開いたときの、結果の先頭部分です。

<img src="docs/images/admin-screen.png" width="720" alt="管理画面「セキュリティ健康診断」の実行例。総合判定は D（要対応）で、要対応 6、要経過観察 4、異常なし 14、手動確認 1。続いて項目ごとの判定と直し方が並ぶ。">

## 動作環境

- Movable Type 9.3 / 9.0 / 8.8
- 動作を確認したのは Movable Type 9.3（PSGI）です。9.0 と 8.8 ではまだ確認していません。

## インストール

配布物の `plugins/SecurityJoseki` を、Movable Type の `plugins` ディレクトリにコピーします。

データベースのスキーマを持たないので、インストール後にアップグレード画面は出ません。`mt-static` に置くファイルもありません。

## 使い方

### 管理画面

システムの「設定」メニューにある「セキュリティ健康診断」を開きます。総合判定と、25 項目それぞれの判定、理由、直し方が表示されます。

開けるのはシステム管理者だけです。結果にはユーザー名、ファイル名、設定の内容が含まれるためです。

### ダッシュボードウィジェット

システムのダッシュボードに「セキュリティ健康診断」ウィジェットを追加できます。総合判定、件数、D 判定の項目を表示します。こちらもシステム管理者にだけ表示されます。

ウィジェットの構成を変更したことがあるユーザーには自動では追加されません。ダッシュボードの「ウィジェットの選択...」から追加してください。

### コマンドライン

Movable Type のディレクトリで実行します。

```bash
perl plugins/SecurityJoseki/tools/security-joseki
```

| オプション | 意味 |
|---|---|
| `--format text\|json` | 出力形式。既定は `text` |
| `--psgi` / `--no-psgi` | Movable Type を PSGI で動かしているかどうか |
| `--lang ja\|en_us` | 出力の言語。既定は `DefaultLanguage` |
| `--all` | 問題のない項目にも理由と直し方を表示する |

コマンドラインからは Web サーバーの構成が見えません。`--psgi` も `--no-psgi` も付けないと、PSGI かどうかで答えが変わる項目は、ファイルだけを見た判定か「手動確認」になります。

終了コードは次のとおりです。

| 終了コード | 意味 |
|---|---|
| 0 | D 判定の項目がない |
| 1 | D 判定の項目が 1 つ以上ある |
| 2 | 実行できなかった |

## 判定

| 判定 | 意味 |
|---|---|
| A 異常なし | 設定とファイルを見た範囲で、問題が見つからなかった |
| C 要経過観察 | すぐに危険とは限らないが、見直したほうがよい |
| D 要対応 | 直すべきものが残っている |
| 手動確認 | このプラグインからは見えない。表示された手順で自分で確かめる |

総合判定は、D が 1 つでもあれば D、なければ C が 1 つでもあれば C、どちらもなければ A です。

見えないものを推測で A にはしません。たとえば Web サーバーの設定（`.htaccess` やアクセス制限）は読み取れないので、それに左右される項目は「手動確認」になります。

## 点検項目

「上限」は、その項目で出る最も重い判定です。

### 本体

| 番号 | 項目 | 上限 |
|---|---|---|
| 1 | 本体が系列の最新パッチか | D |
| 2 | 系列がサポート期間内か | D |
| 3 | DebugMode が有効になっていないか | D |

### 不要な CGI

| 番号 | 項目 | 上限 |
|---|---|---|
| 4 | mt-wizard.cgi が実行可能なままになっていないか | D |
| 5 | mt-upgrade.cgi が実行可能なままになっていないか | D |
| 6 | mt-check.cgi が残っていないか | D |
| 7 | mt-xmlrpc.cgi が残っていないか | D |
| 8 | 上書きアップグレードの残骸がないか | D |
| 9 | 検索を使っていないのに mt-search.cgi / mt-cdsearch.cgi が有効になっていないか | C |
| 10 | コメントを使っていないのに mt-comments.cgi が有効になっていないか | C |
| 11 | SharedPreview を使っていないのに mt-shared-preview.cgi が有効になっていないか | C |
| 12 | PSGI 環境で RestrictedPSGIApp が設定されているか | D |

### 管理画面への入口

| 番号 | 項目 | 上限 |
|---|---|---|
| 13 | AdminScript と UpgradeScript が既定名のままになっていないか | C |
| 14 | 管理画面が HTTPS になっているか | C |

### アカウント

| 番号 | 項目 | 上限 |
|---|---|---|
| 17 | 多要素認証が未設定のシステム管理者がいないか | C |
| 18 | パスワードの検証ルールが設定されているか | C |
| 19 | ロックアウトが無効、または初期値より緩くなっていないか | C |
| 20 | 長期間サインインしていない有効ユーザーがいないか | C |
| 21 | ユーザー名が初期値や推測しやすい名前のままになっていないか | C |
| 67 | 多要素認証の設定が必須になっているか | C |

### Data API・動的パブリッシング

| 番号 | 項目 | 上限 |
|---|---|---|
| 22 | Data API を使っていないのにシステム全体で有効になっていないか | C |
| 24 | DynamicTemplateAllowPHP が有効になっていないか | D |

### 古い設定・ファイル

| 番号 | 項目 | 上限 |
|---|---|---|
| 33 | mt-config.cgi のバックアップが MT ディレクトリに残っていないか | D |
| 59 | バックアップやエクスポートのファイルが公開ディレクトリや一時ディレクトリに残っていないか | D |
| 66 | mt-config.cgi に MT が認識しない設定が書かれていないか | D |

## 判定についての注意

- **1 番（最新パッチ）**：外部への問い合わせはしません。Movable Type 本体の更新確認が保存した結果と、プラグイン同梱の表を使います。同梱の表は次のパッチが出ると古くなるので、表と同じバージョンでも A にはなりません。A になるのは、本体の更新確認が 7 日以内に「新しいパッチなし」と記録しているときだけです。
- **2 番（サポート期間）**：プラグイン同梱の表（ライフサイクルポリシーの写し）で判定します。製品ライフサイクルの終了（EOL）を過ぎていれば D、メンテナンスの終了（EOM）を過ぎていれば C です。EOM のあとは、重大なセキュリティ修正だけが提供されます。ポリシーが「2027 年秋」のように日付なしで示している時期は、9 月 1 日から 11 月 30 日までの幅として扱います。幅に入ってから終わるまでは、終了したかどうかを決められないので C です。表にない系列（9.1、9.2 など）は「手動確認」になります。
- **8 番（残骸）**：PSGI では、登録されていないスクリプトを Movable Type は配信しません。そのため PSGI で動かしている場合は C になります。
- **20 番（長期間サインインなし）**：最後のサインインはログから求めます。既定の基準は 180 日です。ログがそこまで残っていない場合は「手動確認」になります。
- **22 番（Data API）**：使われているかどうかは読み取れません。有効な場合は「手動確認」になります。
- **67 番（多要素認証の必須化）**：MFA プラグインのシステム設定「多要素認証の設定を必須にする」を読みます。無効なら C です。この設定を持たない版の MFA プラグインなど、値を読み取れない場合は「手動確認」になります。

## 同梱の表の更新

`plugins/SecurityJoseki/config.yaml` の `security_joseki_data` に、点検で使う値があります。

| キー | 内容 |
|---|---|
| `latest_patch` | 系列ごとの最新パッチ（1 番）。新しいパッチが出たら更新する |
| `support_end` | 系列ごとの `eom`（メンテナンスの終了）と `eol`（製品ライフサイクルの終了）（2 番）。値は `2026-11-05`、`2026-10`、`2027-autumn` のいずれかの形式で、ポリシーが示している細かさのまま書く |

同梱の値は、最新パッチが 2026-12-22 のセキュリティアップデート、ライフサイクルが 2026-12-24 時点のポリシーによります。
| `inactive_days` | 長期間サインインなしと見なす日数（20 番） |

## 開発

### テスト

Movable Type なしで動くテストです。

```bash
prove plugins/SecurityJoseki/t/checks.t plugins/SecurityJoseki/t/runner.t plugins/SecurityJoseki/t/registry.t plugins/SecurityJoseki/t/template.t
```

残りのテストは、Movable Type のチェックアウトとそのテスト環境を使います。

```bash
MT_HOME=/path/to/movabletype prove plugins/SecurityJoseki/t
```

### パッケージの作成

```bash
docker compose run --rm --build builder
```

`SecurityJoseki-<version>.tar.gz` と `SecurityJoseki-<version>.zip` ができます。リリース用のタグは、`config.yaml` の `version` に `v` を付けた名前（例：`v1.0.0`）にします。

## LICENSE

The MIT License (MIT)

Copyright (c) 2026 Taku Amano

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
