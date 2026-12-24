package MT::Plugin::SecurityJoseki::L10N::ja;

use strict;
use warnings;
use utf8;

use base 'MT::Plugin::SecurityJoseki::L10N';

our %Lexicon = (

    ## Plugin
    'Reads settings and files, grades 25 items, and shows how to fix them. It changes nothing.' =>
        '設定とファイルを読み取って 25 項目を判定し、直し方を示します。設定やファイルは変更しません。',

    ## Report
    'SecurityJoseki [_1] on Movable Type [_2]' => 'SecurityJoseki [_1]（Movable Type [_2]）',
    'Overall: [_1]'                        => '総合判定: [_1]',
    'No problem found'                     => '異常なし',
    'Needs monitoring'                     => '要経過観察',
    'Action required'                      => '要対応',
    'Check manually'                       => '手動確認',
    'Why: [_1]'                            => '理由: [_1]',
    'How to fix: [_1]'                     => '直し方: [_1]',
    'Origin: [_1]'                         => '由来: [_1]',
    'Security guide, section [_1]'         => 'セキュリティ対策ガイド [_1]',
    'This looks at settings and files only. It does not detect vulnerabilities, a clean result is not proof of safety, and it is not an official tool.'
        => 'このプラグインが見るのは設定とファイルだけです。脆弱性そのものは検出しません。A 判定は安全の証明ではありません。シックス・アパート公式のツールではありません。',
    'This check could not be completed: [_1]' => 'この項目は判定できませんでした: [_1]',

    ## Admin screen
    'Security Checkup'    => 'セキュリティ健康診断',
    'Checking...'         => '診断しています...',
    'See all results'     => 'すべての結果を見る',
    'The result could not be loaded.' => '結果を読み込めませんでした。',
    'Why it matters'      => 'なぜ危ないか',
    'How to fix'          => '直し方',
    'Origin'              => '由来',
    'Why this is checked' => 'この項目を点検する理由',
    'SecurityJoseki [_1] / Movable Type [_2]' => 'SecurityJoseki [_1] / Movable Type [_2]',

    ## Categories
    'Core'                            => '本体',
    'Unneeded CGI scripts'            => '不要な CGI',
    'Admin entry points'              => '管理画面への入口',
    'Accounts'                        => 'アカウント',
    'Data API and dynamic publishing' => 'Data API・動的パブリッシング',
    'Old settings and files'          => '古い設定・ファイル',

    ## Origins
    'Seven security releases in 2026'         => '2026 年に 7 回のセキュリティ修正',
    'Lifecycle policy'                        => 'ライフサイクルポリシー',
    'Original criterion'                      => '独自基準',
    'December 2026 fix'                       => '2026 年 12 月の修正',
    'October 2026 fix'                        => '2026 年 10 月の修正',
    'April 2026 fix'                          => '2026 年 4 月の修正',
    'November 2026 fix'                       => '2026 年 11 月の修正',
    'Reported as an information leak in 2009' => '2009 年に情報漏洩として指摘',
    '2021 XML-RPC API vulnerability'          => '2021 年の XMLRPC API の脆弱性',
    'Configurable since Movable Type 6.2'     => 'MT 6.2 以上で設定可',
    'Added to the MFA plugin in 2025'         => '2025 年に MFA プラグインへ追加',
    'Introduced in Movable Type 8'            => 'MT 8 で導入',
    'Introduced in Movable Type 5.13'         => 'MT 5.13 で導入',

    ## 1
    'Core is on the latest patch of its series' => '本体が系列の最新パッチか',
    'Seven security fixes were released in 2026. An older patch level is missing some of them.' =>
        '2026 年にはセキュリティ修正が 7 回ありました。古いパッチのままでは、その一部が入っていません。',
    'Upgrade to the latest patch release of the series you are running.' => '利用中の系列の最新パッチにアップグレードしてください。',
    'The Movable Type version "[_1]" could not be read.'                 => 'Movable Type のバージョン「[_1]」を解釈できませんでした。',
    'A newer patch release is available: [_1] (running [_2]).'           => '新しいパッチが出ています: [_1]（現在 [_2]）',
    'Running [_1]. The update check built into Movable Type found no newer [_2] patch [_3] day(s) ago.' =>
        '現在 [_1]。Movable Type 本体の更新確認（[_3] 日前）では、[_2] 系の新しいパッチはありませんでした。',
    'Running [_1], which is older than [_2].' => '現在 [_1]。[_2] より古いバージョンです。',
    'Running [_1]. No recent update information is available, so compare it with the latest release yourself.' =>
        '現在 [_1]。最近の更新情報を取得できていないため、最新リリースと見比べてください。',

    ## 2
    'Release series is within its support period' => '系列がサポート期間内か',
    'A series past its end of life receives no security fixes. One past its end of maintenance receives only critical ones.'
        => '製品ライフサイクルが終了した系列には、セキュリティ修正が提供されません。メンテナンスが終了した系列に提供されるのは、重大なセキュリティ修正だけです。',
    'Plan an upgrade to a supported series.' => 'サポート期間内の系列へのアップグレードを計画してください。',
    'This plugin has no end-of-life date on record for the [_1] series. Check the lifecycle policy.' =>
        '[_1] 系の製品ライフサイクルの終了日がこのプラグインに登録されていません。ライフサイクルポリシーを確認してください。',
    'autumn [_1]' => '[_1] 年秋',
    'The [_1] series reached its end of life ([_2]) and no longer receives security fixes.' =>
        '[_1] 系は製品ライフサイクルが終了しており（[_2]）、セキュリティ修正は提供されません。',
    'The [_1] series is scheduled to reach its end of life during [_2]. The exact date is not on record, so check the lifecycle policy.'
        => '[_1] 系の製品ライフサイクルは [_2] に終了する予定です。正確な日付はこのプラグインに登録されていないので、ライフサイクルポリシーを確認してください。',
    'The [_1] series reaches its end of life soon ([_2]). After that it receives no security fixes.' =>
        '[_1] 系の製品ライフサイクルはまもなく終了します（[_2]）。終了後はセキュリティ修正が提供されません。',
    'Regular maintenance of the [_1] series has ended ([_2]). Until its end of life ([_3]), only critical security fixes are provided.'
        => '[_1] 系のメンテナンスは終了しています（[_2]）。製品ライフサイクルの終了（[_3]）までに提供されるのは、重大なセキュリティ修正だけです。',
    'Regular maintenance of the [_1] series is scheduled to end during [_2]. After that, until its end of life ([_3]), only critical security fixes are provided.'
        => '[_1] 系のメンテナンスは [_2] に終了する予定です。その後、製品ライフサイクルの終了（[_3]）までに提供されるのは、重大なセキュリティ修正だけです。',
    'The [_1] series is scheduled to be in regular maintenance until [_2] and to receive security fixes until [_3].' =>
        '[_1] 系は、メンテナンスが [_2] まで、セキュリティ修正の提供が [_3] までの予定です。',
    'The [_1] series is scheduled to receive security fixes until [_2].' =>
        '[_1] 系は、セキュリティ修正の提供が [_2] までの予定です。',

    ## 3
    'DebugMode is off' => 'DebugMode が有効になっていないか',
    'DebugMode shows internal messages, queries and stack traces on screen.' =>
        'DebugMode は内部のメッセージ、クエリ、スタックトレースを画面に出します。',
    'Remove DebugMode from mt-config.cgi, or set it to 0.' => 'mt-config.cgi から DebugMode を削除するか、0 にしてください。',
    'DebugMode is set to [_1].'                            => 'DebugMode が [_1] になっています。',
    'DebugMode is off.'                                    => 'DebugMode は無効です。',

    ## 4-7 (shared messages)
    'mt-wizard.cgi cannot be run' => 'mt-wizard.cgi が実行可能なままになっていないか',
    'The installation wizard is not needed once Movable Type is installed, and the December 2026 fix was for this script.'
        => 'インストールウィザードはインストール後は不要です。2026 年 12 月の修正はこのスクリプトが対象でした。',
    'Remove its execute permission or delete it. Under PSGI, add wizard to RestrictedPSGIApp.' =>
        '実行権限を外すか削除してください。PSGI では RestrictedPSGIApp に wizard を追加してください。',
    'mt-upgrade.cgi cannot be run' => 'mt-upgrade.cgi が実行可能なままになっていないか',
    'The upgrade script is needed only while upgrading, and the October 2026 fix was for this script.' =>
        'アップグレードスクリプトが必要なのはアップグレードのときだけです。2026 年 10 月の修正はこのスクリプトが対象でした。',
    'Remove its execute permission and restore it only while upgrading. Under PSGI, add upgrade to RestrictedPSGIApp.'
        => '実行権限を外し、アップグレードのときだけ戻してください。PSGI では RestrictedPSGIApp に upgrade を追加してください。',
    'mt-check.cgi cannot be run' => 'mt-check.cgi が残っていないか',
    'The system check script reveals paths and the versions of the OS, Perl and its modules.' =>
        'システムチェックのスクリプトは、パスや OS、Perl、モジュールのバージョンを表示します。',
    'Remove its execute permission or delete it.' => '実行権限を外すか削除してください。',
    'mt-xmlrpc.cgi cannot be run'                 => 'mt-xmlrpc.cgi が残っていないか',
    'The XML-RPC API had an OS command injection vulnerability in 2021 and is rarely needed today.' =>
        'XMLRPC API には 2021 年に OS コマンドインジェクションの脆弱性がありました。現在ではほとんど必要ありません。',
    'Delete it or remove its execute permission, unless a client still posts over XML-RPC.' =>
        'XMLRPC で投稿するクライアントが残っていなければ、削除するか実行権限を外してください。',
    '[_1] is blocked by RestrictedPSGIApp.' => '[_1] は RestrictedPSGIApp で止められています。',
    '[_1] is not present.'                  => '[_1] はありません。',
    '[_1] has no execute permission.'       => '[_1] に実行権限はありません。',
    '[_1] is served by PSGI and is not listed in RestrictedPSGIApp.' =>
        '[_1] は PSGI で提供されており、RestrictedPSGIApp に入っていません。',
    '[_1] is present and executable.' => '[_1] が実行可能な状態で置かれています。',
    '[_1] is present. Its execute permission cannot be read on this platform.' =>
        '[_1] があります。この環境では実行権限を読み取れません。',
    'Judged from the file alone. Under PSGI, only RestrictedPSGIApp counts.' =>
        'ファイルだけを見て判定しています。PSGI で動かしている場合は RestrictedPSGIApp の設定だけが効きます。',

    ## 8
    'No scripts are left over from older releases' => '上書きアップグレードの残骸がないか',
    'Scripts that newer releases no longer ship stay behind after an in-place upgrade and never receive fixes.' =>
        '新しいバージョンに含まれなくなったスクリプトは、上書きアップグレードでは消えずに残り、修正も入りません。',
    'Delete the listed files.' => '表示されたファイルを削除してください。',
    '[_1] script(s) from older releases are still executable.' =>
        '古いバージョンのスクリプトが [_1] 個、実行可能なまま残っています。',
    '[_1] script(s) from older releases remain. Their execute permission cannot be read on this platform.' =>
        '古いバージョンのスクリプトが [_1] 個残っています。この環境では実行権限を読み取れません。',
    '[_1] script(s) from older releases remain. Under PSGI, Movable Type does not serve them, but the web server may.' =>
        '古いバージョンのスクリプトが [_1] 個残っています。PSGI では Movable Type はこれらを配信しませんが、Web サーバーの設定によっては実行されます。',
    '[_1] script(s) from older releases remain, without execute permission.' =>
        '古いバージョンのスクリプトが [_1] 個残っています（実行権限なし）。',
    'No script from older releases was found.' => '古いバージョンのスクリプトは見つかりませんでした。',

    ## 9
    'Search scripts are not left enabled unused' => '検索を使っていないのに mt-search.cgi / mt-cdsearch.cgi が有効になっていないか',
    'mt-search.cgi and mt-cdsearch.cgi answer anyone on the internet, and the October 2026 fix involved mt-search.cgi.'
        => 'mt-search.cgi と mt-cdsearch.cgi は誰からのリクエストにも応答します。2026 年 10 月の修正には mt-search.cgi が含まれていました。',
    'If the published site has no search, remove their execute permission.' =>
        '公開サイトで検索を使っていなければ、実行権限を外してください。',
    'The search scripts cannot be run.' => '検索のスクリプトは実行できない状態です。',
    '[_1] can be run, and [_2] template(s) refer to the search script.' =>
        '[_1] は実行できる状態で、[_2] 個のテンプレートが検索スクリプトを参照しています。',
    '[_1] can be run, but no template refers to the search script.' =>
        '[_1] は実行できる状態ですが、検索スクリプトを参照するテンプレートがありません。',

    ## 10
    'mt-comments.cgi is not left enabled unused' => 'コメントを使っていないのに mt-comments.cgi が有効になっていないか',
    'A comment script nobody uses is one more entry point open to the internet.' =>
        '誰も使っていないコメントのスクリプトは、外に開いた入口を 1 つ増やしているだけです。',
    'If comments are not used, remove its execute permission or delete it.' =>
        'コメントを使っていなければ、実行権限を外すか削除してください。',
    '[_1] cannot be run.' => '[_1] は実行できない状態です。',
    '[_1] can be run, but the Comments plugin is not enabled.' =>
        '[_1] は実行できる状態ですが、Comments プラグインが有効ではありません。',
    '[_1] can be run. Whether any site accepts comments could not be read.' =>
        '[_1] は実行できる状態です。コメントを受け付けているサイトがあるかは読み取れませんでした。',
    '[_1] can be run, and [_2] site(s) accept comments.' =>
        '[_1] は実行できる状態で、[_2] 個のサイトがコメントを受け付けています。',
    '[_1] can be run, but no site accepts comments.' =>
        '[_1] は実行できる状態ですが、コメントを受け付けているサイトがありません。',

    ## 11
    'mt-shared-preview.cgi is not left enabled unused' =>
        'SharedPreview を使っていないのに mt-shared-preview.cgi が有効になっていないか',
    'The shared preview script can be reached without signing in.' =>
        '共有プレビューのスクリプトは、サインインなしでアクセスできます。',
    'If shared previews are not used, remove its execute permission.' =>
        '共有プレビューを使っていなければ、実行権限を外してください。',
    '[_1] can be run, but the SharedPreview plugin is not enabled.' =>
        '[_1] は実行できる状態ですが、SharedPreview プラグインが有効ではありません。',
    '[_1] can be run. Whether shared previews are in use could not be read.' =>
        '[_1] は実行できる状態です。共有プレビューが使われているかは読み取れませんでした。',
    '[_1] can be run, and [_2] shared preview(s) exist.' =>
        '[_1] は実行できる状態で、共有プレビューが [_2] 件あります。',
    '[_1] can be run, but no shared preview exists.' => '[_1] は実行できる状態ですが、共有プレビューが 1 件もありません。',

    ## 12
    'RestrictedPSGIApp is set under PSGI' => 'PSGI 環境で RestrictedPSGIApp が設定されているか',
    'Under PSGI, removing execute permission or deleting a .cgi file does not stop the application from being served.'
        => 'PSGI では、.cgi ファイルの実行権限を外したり削除したりしても、アプリケーションは止まりません。',
    'Add RestrictedPSGIApp lines for wizard and upgrade to mt-config.cgi.' =>
        'mt-config.cgi に、wizard と upgrade を指定した RestrictedPSGIApp を追加してください。',
    'Whether Movable Type runs under PSGI cannot be seen from here. RestrictedPSGIApp currently lists: [_1]' =>
        'PSGI で動いているかどうかは、ここからは分かりません。RestrictedPSGIApp の現在の値: [_1]',
    'Movable Type is not running under PSGI.' => 'PSGI では動いていません。',
    'RestrictedPSGIApp does not list: [_1]'   => 'RestrictedPSGIApp に入っていません: [_1]',
    'RestrictedPSGIApp lists: [_1]'           => 'RestrictedPSGIApp の値: [_1]',

    ## 13
    'AdminScript and UpgradeScript are renamed' => 'AdminScript と UpgradeScript が既定名のままになっていないか',
    'Default script names let automated attacks find the admin screen and the upgrade script without guessing.' =>
        '既定のスクリプト名のままだと、自動化された攻撃が管理画面とアップグレードスクリプトを探さずに見つけられます。',
    'Rename the files and set AdminScript and UpgradeScript in mt-config.cgi.' =>
        'ファイル名を変更し、mt-config.cgi で AdminScript と UpgradeScript を指定してください。',
    'Still on the default name: [_1]'                       => '既定名のままです: [_1]',
    'AdminScript and UpgradeScript have both been renamed.' => 'AdminScript と UpgradeScript はどちらも変更されています。',

    ## 14
    'Admin screen uses HTTPS' => '管理画面が HTTPS になっているか',
    'Over plain HTTP, passwords and session cookies can be read in transit.' =>
        'HTTP では、パスワードやセッションの Cookie を通信の途中で読み取られるおそれがあります。',
    'Serve the admin screen over HTTPS and set AdminCGIPath to an https:// URL.' =>
        '管理画面を HTTPS で提供し、AdminCGIPath を https:// で始まる URL にしてください。',
    'Whether the admin screen uses HTTPS cannot be seen from here: AdminCGIPath / CGIPath ("[_1]") has no scheme.' =>
        '管理画面が HTTPS かどうかは、ここからは分かりません。AdminCGIPath / CGIPath（「[_1]」）にスキームがありません。',
    'The admin screen is served over HTTPS.'      => '管理画面は HTTPS で提供されています。',
    'The admin screen is served over plain HTTP.' => '管理画面が HTTP で提供されています。',

    ## 17
    'System administrators use multi-factor authentication' => '多要素認証が未設定のシステム管理者がいないか',
    'The password of one system administrator is enough to take over the whole installation.' =>
        'システム管理者 1 人のパスワードが漏れるだけで、MT 全体を乗っ取られます。',
    'Have each system administrator set up an authentication device from their profile.' =>
        '各システム管理者が、ユーザー情報の画面から認証デバイスを設定してください。',
    'The MFA plugin is not enabled.' => 'MFA プラグインが有効ではありません。',
    'The MFA-TOTP plugin is not enabled, so no authentication device can be set up.' =>
        'MFA-TOTP プラグインが有効ではないため、認証デバイスを設定できません。',
    '[_1] of [_2] system administrator(s) have no authentication device set up.' =>
        'システム管理者 [_2] 人のうち [_1] 人が、認証デバイスを設定していません。',
    'All [_1] system administrator(s) have an authentication device set up.' =>
        'システム管理者 [_1] 人全員が、認証デバイスを設定しています。',

    ## 67
    'Multi-factor authentication is enforced' => '多要素認証の設定が必須になっているか',
    'Unless it is enforced, setting up multi-factor authentication is left to each user, and an account without it is protected by its password alone.' =>
        '必須にしていないと、多要素認証を設定するかどうかはユーザー任せになります。設定していないアカウントを守るのはパスワードだけです。',
    'In the system-wide user settings, turn on the option that enforces multi-factor authentication setup.' =>
        'システムの「設定」→「ユーザー」にある「多要素認証のルール」で、「多要素認証の設定を必須にする」を有効にしてください。',
    'The enforcement setting of the MFA plugin could not be read. Check the multi-factor authentication rules in the system-wide user settings.' =>
        'MFA プラグインの必須化の設定を読み取れませんでした。システムの「設定」→「ユーザー」にある「多要素認証のルール」を確認してください。',
    'Every user is required to set up multi-factor authentication.' => 'すべてのユーザーに、多要素認証の設定が必須になっています。',
    'Setting up multi-factor authentication is left to each user. A user who has not set it up signs in with a password alone.' =>
        '多要素認証の設定は必須になっていません。設定していないユーザーは、パスワードだけでサインインできます。',

    ## 18
    'Password validation rules are set' => 'パスワードの検証ルールが設定されているか',
    'Without rules, short and simple passwords are accepted.' => 'ルールがないと、短く単純なパスワードでも通ります。',
    'Choose password rules in the system-wide user settings.' => 'システムのユーザー設定で、パスワードの検証ルールを選んでください。',
    'No password validation rule is set (minimum length: [_1]).' =>
        'パスワードの検証ルールが設定されていません（最小文字数: [_1]）。',
    'The minimum password length is [_1], shorter than the default of [_2].' =>
        'パスワードの最小文字数が [_1] で、初期値の [_2] より短くなっています。',
    'Password rules: [_1]; minimum length: [_2].' => '検証ルール: [_1]、最小文字数: [_2]',

    ## 19
    'Lockout is on and no looser than the default' => 'ロックアウトが無効、または初期値より緩くなっていないか',
    'Lockout is what slows down password guessing.' => 'ロックアウトは、パスワードの総当たりを遅らせる仕組みです。',
    'Return the lockout settings to their defaults, or make them stricter.' =>
        'ロックアウトの設定を初期値に戻すか、より厳しくしてください。',
    '[_1] is 0, which turns this lockout off.'        => '[_1] が 0 で、このロックアウトは無効です。',
    '[_1] is [_2] (default: [_3]).'                   => '[_1] が [_2] です（初期値: [_3]）。',
    'Lockout is disabled or looser than the default.' => 'ロックアウトが無効、または初期値より緩くなっています。',
    'Lockout is at least as strict as the default.'   => 'ロックアウトは初期値と同じか、より厳しい設定です。',

    ## 20
    'No active user has been idle for a long time' => '長期間サインインしていない有効ユーザーがいないか',
    'Nobody watches an account nobody uses, and its password is never changed.' =>
        '使われていないアカウントは誰も気にかけず、パスワードも変更されません。',
    'Disable or delete accounts that are no longer needed.' => '不要になったアカウントは無効にするか削除してください。',
    'Every active user has signed in, or was created, within the last [_1] day(s).' =>
        '有効なユーザーは全員、直近 [_1] 日以内にサインインしたか、作成されています。',
    'The activity log does not go back [_1] day(s), so [_2] user(s) without a recorded sign-in cannot be judged.' =>
        'ログが [_1] 日前まで残っていないため、サインインの記録がない [_2] 人のユーザーは判定できません。',
    '[_1] active user(s) have not signed in for [_2] day(s) or more.' =>
        '有効なユーザー [_1] 人が、[_2] 日以上サインインしていません。',

    ## 21
    'No default or easily guessed user names' => 'ユーザー名が初期値や推測しやすい名前のままになっていないか',
    'A predictable user name hands an attacker half of the sign-in.' =>
        '推測しやすいユーザー名は、サインインに必要な情報の半分を攻撃者に渡しているのと同じです。',
    'Rename the listed users.'                         => '表示されたユーザーの名前を変更してください。',
    '[_1] active user(s) have an easily guessed name.' => '有効なユーザー [_1] 人が、推測しやすい名前です。',
    'No active user has an easily guessed name.'       => '推測しやすい名前の有効なユーザーはいません。',

    ## 22
    'Data API is not left enabled unused' => 'Data API を使っていないのにシステム全体で有効になっていないか',
    'The Data API can be reached without signing in, and the workaround for the April 2026 fix was to turn it off.' =>
        'Data API はサインインなしでアクセスできます。2026 年 4 月の修正で公表された回避策は、Data API の利用停止でした。',
    'If nothing uses the Data API, set DisableDataAPI to 1 or remove the execute permission of mt-data-api.cgi.' =>
        'Data API を使っていなければ、DisableDataAPI を 1 にするか、mt-data-api.cgi の実行権限を外してください。',
    'Data API is disabled system-wide (DisableDataAPI).' => 'Data API はシステム全体で無効です（DisableDataAPI）。',
    'Data API is enabled and [_1] can be run. If nothing uses it, turn it off.' =>
        'Data API が有効で、[_1] は実行できる状態です。使っていなければ無効にしてください。',

    ## 24
    'DynamicTemplateAllowPHP is off' => 'DynamicTemplateAllowPHP が有効になっていないか',
    'It lets templates run PHP code under dynamic publishing. The developer recommended 0 after the November 2026 fix.'
        => 'ダイナミックパブリッシングで、テンプレート内の PHP コードを実行できるようにする設定です。2026 年 11 月の修正の際、開発元は 0 を推奨しました。',
    'Remove DynamicTemplateAllowPHP from mt-config.cgi, or set it to 0.' =>
        'mt-config.cgi から DynamicTemplateAllowPHP を削除するか、0 にしてください。',
    'DynamicTemplateAllowPHP is enabled.' => 'DynamicTemplateAllowPHP が有効です。',
    'DynamicTemplateAllowPHP is off.'     => 'DynamicTemplateAllowPHP は無効です。',

    ## 33
    'No copies of mt-config.cgi in the MT directory' => 'mt-config.cgi のバックアップが MT ディレクトリに残っていないか',
    'A copy such as mt-config.cgi.bak is not run as a script, so the web server may return it as text, database password included.'
        => 'mt-config.cgi.bak のようなコピーはスクリプトとして扱われないため、Web サーバーがデータベースのパスワードごとテキストで返すことがあります。',
    'Delete the listed files, or move them out of the web root.' =>
        '表示されたファイルを削除するか、Web から見えない場所に移してください。',
    '[_1] copy(ies) of the configuration file found in the MT directory.' =>
        '設定ファイルのコピーが MT ディレクトリに [_1] 個あります。',
    'No copy of the configuration file was found in the MT directory.' =>
        '設定ファイルのコピーは MT ディレクトリにありませんでした。',

    ## 59
    'No backup or export files in published or temporary directories' =>
        'バックアップやエクスポートのファイルが公開ディレクトリや一時ディレクトリに残っていないか',
    'A backup holds everything in the site, user accounts included, and anyone can download from a published directory.'
        => 'バックアップにはユーザー情報を含むサイトの全データが入っています。公開ディレクトリに置くと、誰でもダウンロードできます。',
    'Move the listed files to a place the web server does not serve, or delete them.' =>
        '表示されたファイルを、Web サーバーが公開しない場所に移すか削除してください。',
    '[_1] backup or export file(s) found in a published or temporary directory.' =>
        'バックアップやエクスポートのファイルが、公開ディレクトリまたは一時ディレクトリに [_1] 個あります。',
    'The scan stopped after [_1] entries without finding a backup or export file.' =>
        '[_1] 件まで調べて打ち切りました。その範囲では、バックアップやエクスポートのファイルは見つかっていません。',
    'No backup or export file was found in the published or temporary directories.' =>
        '公開ディレクトリと一時ディレクトリに、バックアップやエクスポートのファイルはありませんでした。',

    ## 66
    'mt-config.cgi has no unrecognized directives' => 'mt-config.cgi に MT が認識しない設定が書かれていないか',
    'Movable Type silently ignores a directive it does not know, so a misspelled security setting never takes effect.'
        => 'Movable Type は知らない設定を何も言わずに無視します。綴りを間違えたセキュリティ設定は、効かないまま気づけません。',
    'Fix the spelling, or remove directives that no longer exist. Directives of a disabled plugin are listed too.' =>
        '綴りを直すか、廃止された設定を削除してください。無効にしたプラグインの設定もここに表示されます。',
    'The configuration file could not be read.' => '設定ファイルを読み取れませんでした。',
    '[_1] directive(s) in the configuration file are not recognized.' =>
        '設定ファイルに、認識されない設定が [_1] 個あります。',
    '[_1] (line [_2])' => '[_1]（[_2] 行目）',
    'All [_1] directive(s) in the configuration file are recognized.' =>
        '設定ファイルの [_1] 個の設定は、すべて認識されています。',
);

1;
