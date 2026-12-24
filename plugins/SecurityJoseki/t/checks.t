use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib", "$FindBin::Bin/lib";
use File::Temp qw(tempdir);
use Time::Local qw(timelocal);
use Test::More;

use MT::Plugin::SecurityJoseki::Test::Context;
use MT::Plugin::SecurityJoseki::Check::Core;
use MT::Plugin::SecurityJoseki::Check::CGI;
use MT::Plugin::SecurityJoseki::Check::Admin;
use MT::Plugin::SecurityJoseki::Check::Account;
use MT::Plugin::SecurityJoseki::Check::API;
use MT::Plugin::SecurityJoseki::Check::Files;

my $DAY = 86400;
my $NOW = 1_800_000_000;

sub ctx { MT::Plugin::SecurityJoseki::Test::Context->new(now => $NOW, @_) }

# A directory with the given files: name => octal mode.
sub dir_with {
    my (%files) = @_;
    my $dir = tempdir(CLEANUP => 1);
    for my $name (keys %files) {
        my $path = "$dir/$name";
        if ($name =~ m{^(.*)/}) {
            my $sub = '';
            for my $part (split m{/}, $1) { $sub .= "/$part"; mkdir "$dir$sub" }
        }
        open my $fh, '>', $path or die "$path: $!";
        print $fh "x\n";
        close $fh;
        chmod $files{$name}, $path;
    }
    return $dir;
}

sub status_is {
    my ($result, $status, $name) = @_;
    is $result->status, $status, $name
        or diag join ' | ', @{ $result->message };
}

subtest '1: latest patch' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Core::latest_patch;
    my $fresh = $NOW - $DAY;

    status_is $check->(ctx(update_check => { checked_at => $fresh, versions => [{ version => '9.3.3' }] })),
        'D', 'newer patch in the same series';
    status_is $check->(ctx(update_check => { checked_at => $NOW - 60 * $DAY, versions => [{ version => '9.3.3' }] })),
        'D', 'a stale cache still proves a newer patch exists';
    status_is $check->(ctx(update_check => { checked_at => $fresh, versions => [{ version => '9.4.0' }] })),
        'A', 'a newer minor is not a missing patch';
    status_is $check->(ctx(update_check => { checked_at => $fresh, versions => [] })), 'A', 'fresh cache, nothing newer';
    status_is $check->(ctx(update_check => { checked_at => $NOW - 30 * $DAY, versions => [] })),
        'M', 'stale cache with nothing newer proves nothing';
    status_is $check->(ctx(data => { latest_patch => { '9.3' => '9.3.5' } })), 'D', 'older than the bundled baseline';
    status_is $check->(ctx(data => { latest_patch => { '9.3' => '9.3.2' } })),
        'M', 'level with the bundled baseline is not a pass';
    status_is $check->(ctx()), 'M', 'no information at all';
    status_is $check->(ctx(mt_version => 'weird')), 'M', 'unreadable version';
};

subtest '2: supported series' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Core::supported_series;
    my @t     = localtime $NOW;
    my $year  = $t[5] + 1900;

    status_is $check->(ctx()), 'M', 'no date on record';
    status_is $check->(ctx(data => { support_end => { '9.3' => 'someday' } })), 'M', 'an unreadable date is no date';
    status_is $check->(ctx(data => { support_end => { '9.3' => ($year - 1) . '-01-01' } })), 'D', 'ended';
    status_is $check->(ctx(data => { support_end => { '9.3' => ($year + 5) . '-01-01' } })), 'A', 'far away';
    my @soon = localtime($NOW + 30 * $DAY);
    my $soon = sprintf '%04d-%02d-%02d', $soon[5] + 1900, $soon[4] + 1, $soon[3];
    status_is $check->(ctx(data => { support_end => { '9.3' => $soon } })), 'C', 'ends within 90 days';

    # The policy states some milestones only as a month or as "autumn".
    my $at = sub {
        my ($y, $m, $d, $entry) = @_;
        return $check->(ctx(now => timelocal(0, 0, 12, $d, $m - 1, $y), data => { support_end => { '9.3' => $entry } }));
    };
    my $autumn = { eol => '2027-autumn' };
    status_is $at->(2027, 1, 15, $autumn), 'A', 'autumn: far away';
    status_is $at->(2027, 7, 1,  $autumn), 'C', 'autumn: within 90 days of its first day';
    my $during = $at->(2027, 10, 1, $autumn);
    status_is $during, 'C', 'autumn: may or may not have ended yet';
    like $during->message->[0], qr/exact date is not on record/, 'and says the date is unknown';
    isa_ok $during->message->[2], 'MT::Plugin::SecurityJoseki::Result::Phrase', 'the season is a phrase to translate';
    status_is $at->(2027, 11, 30, $autumn), 'C', 'autumn: not ended on its last day';
    status_is $at->(2027, 12, 1,  $autumn), 'D', 'autumn: ended once it is over';
    status_is $at->(2026, 12, 31, { eol => '2026-12' }), 'C', 'month: not ended on its last day';
    status_is $at->(2027, 1,  1,  { eol => '2026-12' }), 'D', 'month: ended once it is over';
    status_is $at->(2026, 11, 5,  { eol => '2026-11-05' }), 'C', 'day: not ended on the day itself';
    status_is $at->(2026, 11, 6,  { eol => '2026-11-05' }), 'D', 'day: ended the day after';

    # After the end of maintenance only critical security fixes remain.
    my $lts = { eom => '2029-autumn', eol => '2030-autumn' };
    status_is $at->(2026, 12, 24, $lts), 'A', 'in regular maintenance';
    status_is $at->(2029, 8,  31, $lts), 'A', 'maintenance about to end is still maintenance';
    status_is $at->(2029, 10, 1,  $lts), 'C', 'maintenance may have ended';
    my $after = $at->(2029, 12, 1, $lts);
    status_is $after, 'C', 'maintenance ended';
    like $after->message->[0], qr/only critical security fixes/, 'and says what is still provided';
    status_is $at->(2026, 9,  30, { eom => '2026-10', eol => '2027-autumn' }), 'A', 'month: maintained before it';
    status_is $at->(2026, 10, 1,  { eom => '2026-10', eol => '2027-autumn' }), 'C', 'month: maintenance may have ended';
    status_is $at->(2026, 12, 24, { eom => '2026-10', eol => '2027-autumn' }), 'C', 'month: maintenance ended';
    status_is $at->(2030, 12, 1,  $lts), 'D', 'the end of life outranks the end of maintenance';
};

subtest '3: DebugMode' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Core::debug_mode;
    status_is $check->(ctx()), 'A', 'unset';
    status_is $check->(ctx(config => { DebugMode => 0 })), 'A', 'set to 0';
    status_is $check->(ctx(config => { DebugMode => 2 })), 'D', 'set to 2';
};

subtest '4-7: scripts that must not run' => sub {
    my $wizard = \&MT::Plugin::SecurityJoseki::Check::CGI::wizard;
    status_is $wizard->(ctx(mt_dir => dir_with(), psgi => 0)), 'A', 'absent';
    status_is $wizard->(ctx(mt_dir => dir_with('mt-wizard.cgi' => 0644), psgi => 0)), 'A', 'no execute bit';
    status_is $wizard->(ctx(mt_dir => dir_with('mt-wizard.cgi' => 0755), psgi => 0)), 'D', 'executable';
    status_is $wizard->(ctx(mt_dir => dir_with('mt-wizard.cgi' => 0700), psgi => 0)),
        'D', 'owner-only execute bit still counts';
    status_is $wizard->(ctx(mt_dir => dir_with('mt-wizard.cgi' => 0755), windows => 1, psgi => 0)),
        'M', 'execute bit is meaningless on Windows';

    my %psgi = (psgi => 1, apps => { wizard => 1, upgrade => 1 });
    status_is $wizard->(ctx(mt_dir => dir_with(), %psgi)), 'D', 'PSGI serves it even without a file';
    status_is $wizard->(ctx(mt_dir => dir_with('mt-wizard.cgi' => 0755), %psgi, config => { RestrictedPSGIApp => ['wizard'] })),
        'A', 'PSGI with RestrictedPSGIApp';

    my $cli = $wizard->(ctx(mt_dir => dir_with(), runtime => 'cli'));
    status_is $cli, 'A', 'CLI falls back to the file';
    is scalar @{ $cli->details }, 1, 'and says the verdict is file-based';

    my $upgrade = \&MT::Plugin::SecurityJoseki::Check::CGI::upgrade;
    status_is $upgrade->(ctx(mt_dir => dir_with('mt-upgrade.cgi' => 0755), psgi => 0)), 'D', 'upgrade executable';
    status_is $upgrade->(ctx(mt_dir => dir_with('up.cgi' => 0644, 'mt-upgrade.cgi' => 0755), psgi => 0, config => { UpgradeScript => 'up.cgi' })),
        'D', 'renamed, but the default-named file was left executable';
    status_is $upgrade->(ctx(mt_dir => dir_with('up.cgi' => 0644), psgi => 0, config => { UpgradeScript => 'up.cgi' })),
        'A', 'renamed and not executable';

    status_is MT::Plugin::SecurityJoseki::Check::CGI::check(ctx(mt_dir => dir_with('mt-check.cgi' => 0755), psgi => 0)), 'D', 'mt-check.cgi';
    status_is MT::Plugin::SecurityJoseki::Check::CGI::xmlrpc(ctx(mt_dir => dir_with('mt-xmlrpc.cgi' => 0755), psgi => 1)),
        'D', 'an unregistered app under PSGI is judged by its file';
};

subtest '8: legacy scripts' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::CGI::legacy;
    status_is $check->(ctx(mt_dir => dir_with('mt.cgi' => 0755))), 'A', 'none';
    status_is $check->(ctx(mt_dir => dir_with('mt-tb.cgi' => 0644))), 'C', 'present, not executable';
    my $result = $check->(ctx(mt_dir => dir_with('mt-tb.cgi' => 0644, 'mt-atom.cgi' => 0755)));
    status_is $result, 'D', 'one executable';
    is_deeply [sort @{ $result->details }], ['mt-atom.cgi', 'mt-tb.cgi'], 'lists every leftover';

    my $leftover = dir_with('mt-cp.cgi' => 0755);
    status_is $check->(ctx(mt_dir => $leftover, psgi => 1)), 'C', 'PSGI does not serve a leftover file';
    status_is $check->(ctx(mt_dir => $leftover, psgi => 0)), 'D', 'CGI does';
    my $trackback = dir_with('mt-tb.cgi' => 0755);
    status_is $check->(ctx(mt_dir => $trackback, app_scripts => { 'mt-tb.cgi' => 'tb' })), 'A',
        'a script of a registered application is not a leftover';
};

subtest '9: search' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::CGI::search;
    my $open  = dir_with('mt-search.cgi' => 0755, 'mt-cdsearch.cgi' => 0644);
    status_is $check->(ctx(mt_dir => dir_with('mt-search.cgi' => 0644), psgi => 0)), 'A', 'not runnable';
    status_is $check->(ctx(mt_dir => $open, psgi => 0)), 'C', 'runnable and unreferenced';
    status_is $check->(ctx(mt_dir => $open, psgi => 0, template_refs => 2)), 'A', 'runnable and referenced';
};

subtest '10: comments' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::CGI::comments;
    my $open  = dir_with('mt-comments.cgi' => 0755);
    status_is $check->(ctx(mt_dir => dir_with(), psgi => 0)), 'A', 'absent';
    status_is $check->(ctx(mt_dir => $open, psgi => 0)), 'C', 'plugin disabled';
    my %on = (mt_dir => $open, psgi => 0, components => { Comments => 1 });
    status_is $check->(ctx(%on)), 'M', 'usage unreadable';
    status_is $check->(ctx(%on, comment_sites => 0)), 'C', 'no site accepts comments';
    status_is $check->(ctx(%on, comment_sites => 3)), 'A', 'in use';
};

subtest '11: shared preview' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::CGI::shared_preview;
    my %on    = (mt_dir => dir_with('mt-shared-preview.cgi' => 0755), psgi => 0, components => { SharedPreview => 1 });
    status_is $check->(ctx(mt_dir => dir_with(), psgi => 0)), 'A', 'absent';
    status_is $check->(ctx(%on, components => {})), 'C', 'plugin disabled';
    status_is $check->(ctx(%on, previews => 0)), 'C', 'no preview';
    status_is $check->(ctx(%on, previews => 4)), 'A', 'in use';
};

subtest '12: RestrictedPSGIApp' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::CGI::psgi_restricted;
    status_is $check->(ctx(runtime => 'cli')), 'M', 'CLI cannot tell';
    status_is $check->(ctx(psgi    => 0)),     'A', 'not PSGI';
    status_is $check->(ctx(psgi    => 1)),     'D', 'PSGI, nothing listed';
    status_is $check->(ctx(psgi => 1, config => { RestrictedPSGIApp => ['wizard'] })), 'D', 'upgrade missing';
    status_is $check->(ctx(psgi => 1, config => { RestrictedPSGIApp => [qw(wizard upgrade)] })), 'A', 'both listed';
};

subtest '13: script names' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Admin::script_names;
    status_is $check->(ctx()), 'C', 'both default';
    status_is $check->(ctx(config => { AdminScript => 'a.cgi', UpgradeScript => 'mt-upgrade.cgi' })), 'C', 'one default';
    status_is $check->(ctx(config => { AdminScript => 'a.cgi', UpgradeScript => 'u.cgi' })), 'A', 'both renamed';
};

subtest '14: HTTPS' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Admin::https;
    status_is $check->(ctx(https => 1)), 'A', 'https';
    status_is $check->(ctx(https => 0)), 'C', 'http';
    status_is $check->(ctx(runtime => 'cli', config => { CGIPath => '/cgi-bin/mt/' })), 'M', 'relative path';
    status_is $check->(ctx(runtime => 'cli', config => { CGIPath => 'https://example.com/mt/' })), 'A', 'CLI, https URL';
    status_is $check->(ctx(runtime => 'cli', config => { CGIPath => 'https://example.com/mt/', AdminCGIPath => 'http://example.com/mt/' })),
        'C', 'AdminCGIPath wins over CGIPath';
};

subtest '17: MFA' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Account::mfa;
    my @users = (
        { id => 1, name => 'alice', is_superuser => 1, mfa => 1 },
        { id => 2, name => 'bob',   is_superuser => 1, mfa => 0 },
        { id => 3, name => 'carol', is_superuser => 0, mfa => 0 },
    );
    # Registered under its directory name, not the id in its config.yaml.
    my %on = (components => { MFA => 1, 'MFA-TOTP' => 1 });
    status_is $check->(ctx(users => \@users)), 'C', 'MFA plugin disabled';
    status_is $check->(ctx(users => \@users, components => { MFA => 1 })), 'C', 'MFA-TOTP disabled';
    my $result = $check->(ctx(users => \@users, %on));
    status_is $result, 'C', 'an administrator without a device';
    is_deeply $result->details, ['bob'], 'names only administrators';
    status_is $check->(ctx(users => [$users[0], $users[2]], %on)), 'A', 'every administrator has a device';
};

subtest '67: MFA enforcement' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Account::mfa_enforcement;
    my %on    = (components => { MFA => 1 });
    status_is $check->(ctx(plugin_settings => { MFA => { mfa_enforcement => 1 } })), 'C', 'MFA plugin disabled, whatever is stored';
    status_is $check->(ctx(%on, plugin_settings => { MFA => { mfa_enforcement => 0 } })), 'C', 'not enforced';
    status_is $check->(ctx(%on, plugin_settings => { MFA => { mfa_enforcement => 1 } })), 'A', 'enforced';
    status_is $check->(ctx(%on, plugin_settings => { MFA => {} })), 'M', 'a plugin version without the setting is not "off"';
    status_is $check->(ctx(%on)), 'M', 'the setting could not be read';
};

subtest '18: password rules' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Account::password_rules;
    status_is $check->(ctx()), 'C', 'no rule';
    status_is $check->(ctx(config => { UserPasswordValidation => ['letternumber'], UserPasswordMinLength => 6 })), 'C', 'short minimum';
    status_is $check->(ctx(config => { UserPasswordValidation => ['letternumber'], UserPasswordMinLength => 12 })), 'A', 'rules set';
};

subtest '19: lockout' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Account::lockout;
    status_is $check->(ctx()), 'A', 'defaults';
    status_is $check->(ctx(config => { UserLockoutLimit => 0 })),      'C', 'user lockout off';
    status_is $check->(ctx(config => { IPLockoutLimit   => 50 })),     'C', 'higher limit';
    status_is $check->(ctx(config => { UserLockoutInterval => 60 })),  'C', 'shorter interval';
    status_is $check->(ctx(config => { UserLockoutLimit => 3, IPLockoutInterval => 3600 })), 'A', 'stricter';
};

subtest '20: inactive users' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Account::inactive_users;
    my $old   = $NOW - 400 * $DAY;
    my @users = (
        { id => 1, name => 'alice', created_on => $old },
        { id => 2, name => 'bob',   created_on => $old },
        { id => 3, name => 'new',   created_on => $NOW - 10 * $DAY },
    );
    my %recent = (1 => $NOW - $DAY, 2 => $NOW - 2 * $DAY);

    status_is $check->(ctx(users => \@users, login_history => { last_login => \%recent, since => $NOW - 30 * $DAY })),
        'A', 'everyone signed in recently, even with a short log';
    my $result = $check->(ctx(users => \@users, login_history => { last_login => { 1 => $NOW - $DAY }, since => $old }));
    status_is $result, 'C', 'log reaches back far enough';
    is_deeply $result->details, ['bob'], 'new users are not reported';
    status_is $check->(ctx(users => \@users, login_history => { last_login => { 1 => $NOW - $DAY }, since => $NOW - 30 * $DAY })),
        'M', 'log too short to judge';
    status_is $check->(ctx(users => \@users)), 'M', 'empty log';
    status_is $check->(ctx(users => \@users, data => { inactive_days => 1 }, login_history => { last_login => \%recent, since => $old })),
        'C', 'threshold comes from security_joseki_data';
};

subtest '21: guessable names' => sub {
    my $check  = \&MT::Plugin::SecurityJoseki::Check::Account::guessable_names;
    my $result = $check->(ctx(users => [{ id => 1, name => 'Admin' }, { id => 2, name => 'taro' }]));
    status_is $result, 'C', 'case-insensitive match';
    is_deeply $result->details, ['Admin'];
    status_is $check->(ctx(users => [{ id => 2, name => 'taro' }])), 'A', 'no match';
};

subtest '22: Data API' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::API::data_api;
    my $open  = dir_with('mt-data-api.cgi' => 0755);
    status_is $check->(ctx(mt_dir => $open, psgi => 0, config => { DisableDataAPI => 1 })), 'A', 'disabled';
    status_is $check->(ctx(mt_dir => dir_with('mt-data-api.cgi' => 0644), psgi => 0)), 'A', 'not runnable';
    status_is $check->(ctx(mt_dir => $open, psgi => 0)), 'M', 'enabled: usage is not visible';
    status_is $check->(ctx(mt_dir => $open, psgi => 1, apps => { data_api => 1 }, config => { RestrictedPSGIApp => ['data_api'] })),
        'A', 'restricted under PSGI';
};

subtest '24: DynamicTemplateAllowPHP' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::API::dynamic_php;
    status_is $check->(ctx()), 'A', 'unset';
    status_is $check->(ctx(config => { DynamicTemplateAllowPHP => 1 })), 'D', 'on';
};

subtest '33: config backups' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Files::config_backups;
    my $clean = dir_with('mt-config.cgi' => 0644, 'mt-config.cgi-original' => 0644, 'mt.cgi' => 0755);
    status_is $check->(ctx(mt_dir => $clean, config_file => "$clean/mt-config.cgi")), 'A', 'shipped files only';

    my $dirty  = dir_with('mt-config.cgi' => 0644, 'mt-config.cgi.bak' => 0644, 'mt-config.cgi~' => 0644, '.mt-config.cgi.swp' => 0644);
    my $result = $check->(ctx(mt_dir => $dirty, config_file => "$dirty/mt-config.cgi"));
    status_is $result, 'D', 'copies found';
    is_deeply $result->details, ['.mt-config.cgi.swp', 'mt-config.cgi.bak', 'mt-config.cgi~'];

    my $custom = dir_with('mt-config-prod.cgi' => 0644);
    status_is $check->(ctx(mt_dir => $custom, config_file => "$custom/mt-config-prod.cgi")), 'A', 'the active file under another name';
};

subtest '59: leftover dumps' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Files::leftover_dumps;
    my $site  = dir_with('index.html' => 0644, 'blog/entry.html' => 0644);
    my $temp  = dir_with('other.sql' => 0644);
    status_is $check->(ctx(site_paths => [$site], config => { TempDir => $temp })), 'A', 'clean; foreign files in TempDir ignored';

    my $dirty  = dir_with('index.html' => 0644, 'old/site-backup.zip' => 0644, 'db.sql.gz' => 0644);
    my $result = $check->(ctx(site_paths => [$dirty, '/nonexistent/path']));
    status_is $result, 'D', 'dumps under a site path';
    is scalar @{ $result->details }, 2, 'both reported';

    my $mt_temp = dir_with('Movable_Type-2026-12-01-10-00-00-Backup.tar.gz' => 0644);
    status_is $check->(ctx(config => { TempDir => $mt_temp })), 'D', 'MT backup left in TempDir';
};

subtest '66: unknown directives' => sub {
    my $check = \&MT::Plugin::SecurityJoseki::Check::Files::unknown_directives;
    my $dir   = tempdir(CLEANUP => 1);
    my $file  = "$dir/mt-config.cgi";
    open my $fh, '>', $file or die $!;
    print $fh "# comment\nCGIPath /mt/\n\nDBPassword secret\nRestrictedPSGIApps wizard\n";
    close $fh;
    my %known = map { $_ => 1 } qw(cgipath dbpassword restrictedpsgiapp);

    my $result = $check->(ctx(config_file => $file, known => \%known));
    status_is $result, 'D', 'misspelled directive';
    is_deeply $result->details, [['[_1] (line [_2])', 'RestrictedPSGIApps', 5]], 'name and line, never the value';
    status_is $check->(ctx(config_file => $file, known => { %known, restrictedpsgiapps => 1 })), 'A', 'all known';
    status_is $check->(ctx(config_file => "$dir/missing.cgi")), 'M', 'unreadable file';
};

done_testing;
