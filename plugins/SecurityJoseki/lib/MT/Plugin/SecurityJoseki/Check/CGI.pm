package MT::Plugin::SecurityJoseki::Check::CGI;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;

my $R = 'MT::Plugin::SecurityJoseki::Result';

# Scripts that current Movable Type no longer ships. Finding one means an
# old release was upgraded in place and never cleaned up.
my @LEGACY_SCRIPTS = qw(
    mt-atom.cgi mt-tb.cgi mt-view.cgi mt-cp.cgi
    mt-add-notify.cgi mt-feed.cgi mt-ftsearch.cgi
);

# Whether a script can be reached, as far as this plugin can see:
#   restricted     PSGI, and the app is listed in RestrictedPSGIApp
#   psgi_open      PSGI, and the app is served
#   absent         no such file
#   not_executable file without any execute bit
#   executable     file with an execute bit
#   unknown        file exists, execute bit unreadable (Windows)
# Web server rules (.htaccess, location blocks) are invisible from here.
sub _exposure {
    my ($ctx, $file, $app_id) = @_;
    if ($ctx->is_psgi && $app_id && $ctx->app_registered($app_id)) {
        my %restricted = map { $_ => 1 } $ctx->config_list('RestrictedPSGIApp');
        return $restricted{$app_id} ? 'restricted' : 'psgi_open';
    }
    my $state = $ctx->file_state($file);
    return 'absent'  unless $state->{exists};
    return 'unknown' unless defined $state->{executable};
    return $state->{executable} ? 'executable' : 'not_executable';
}

sub _is_open { $_[0] eq 'executable' || $_[0] eq 'psgi_open' }

# The CLI cannot tell CGI from PSGI, and under PSGI file permissions decide
# nothing. Say so instead of letting a file-based pass stand unqualified.
sub _notes {
    my ($ctx) = @_;
    return [] if defined $ctx->is_psgi;
    return [['Judged from the file alone. Under PSGI, only RestrictedPSGIApp counts.']];
}

# Shared verdict for scripts that should not be runnable at all.
sub _must_not_run {
    my ($ctx, $file, $app_id) = @_;
    my $exposure = _exposure($ctx, $file, $app_id);
    my $notes    = _notes($ctx);
    return $R->ok('[_1] is blocked by RestrictedPSGIApp.', $file)       if $exposure eq 'restricted';
    return $R->ok('[_1] is not present.',                  $file, $notes) if $exposure eq 'absent';
    return $R->ok('[_1] has no execute permission.',       $file, $notes) if $exposure eq 'not_executable';
    return $R->action('[_1] is served by PSGI and is not listed in RestrictedPSGIApp.', $file)
        if $exposure eq 'psgi_open';
    return $R->action('[_1] is present and executable.', $file, $notes) if $exposure eq 'executable';
    return $R->manual('[_1] is present. Its execute permission cannot be read on this platform.', $file);
}

sub _worst {
    my (@results) = @_;
    my ($worst) = sort {
        ($R->severity($b->status) // 1.5) <=> ($R->severity($a->status) // 1.5)
    } @results;
    return $worst;
}

# 4: mt-wizard.cgi
sub wizard {
    my ($ctx) = @_;
    return _must_not_run($ctx, 'mt-wizard.cgi', 'wizard');
}

# 5: mt-upgrade.cgi (also under its default name, if it was renamed)
sub upgrade {
    my ($ctx) = @_;
    my $script = $ctx->config('UpgradeScript') || 'mt-upgrade.cgi';
    my @results = (_must_not_run($ctx, $script, 'upgrade'));
    push @results, _must_not_run($ctx, 'mt-upgrade.cgi') if $script ne 'mt-upgrade.cgi';
    return _worst(@results);
}

# 6: mt-check.cgi
sub check {
    my ($ctx) = @_;
    my $script = $ctx->config('CheckScript') || 'mt-check.cgi';
    return _must_not_run($ctx, $script, 'check');
}

# 7: mt-xmlrpc.cgi
sub xmlrpc {
    my ($ctx) = @_;
    return _must_not_run($ctx, 'mt-xmlrpc.cgi', 'xmlrpc');
}

# 8: leftovers from in-place upgrades
sub legacy {
    my ($ctx) = @_;

    # A script that a registered application still uses is not a leftover:
    # where the Trackback plugin is installed, mt-tb.cgi is its script.
    my $in_use = $ctx->app_scripts;
    my (@executable, @present, @unknown);
    for my $file (grep { !$in_use->{$_} } @LEGACY_SCRIPTS) {
        my $state = $ctx->file_state($file);
        next unless $state->{exists};
        if    (!defined $state->{executable}) { push @unknown,    $file }
        elsif ($state->{executable})          { push @executable, $file }
        else                                  { push @present,    $file }
    }

    # mt.psgi serves registered applications only, so under PSGI these files
    # cannot be reached through Movable Type, whatever their permissions.
    my @found = (@executable, @present, @unknown);
    return $R->watch(
        '[_1] script(s) from older releases remain. Under PSGI, Movable Type does not serve them, but the web server may.',
        scalar @found, \@found
    ) if @found && $ctx->is_psgi;

    return $R->action('[_1] script(s) from older releases are still executable.',
        scalar @executable, [@executable, @present])
        if @executable;
    return $R->manual('[_1] script(s) from older releases remain. Their execute permission cannot be read on this platform.',
        scalar @unknown, \@unknown)
        if @unknown;
    return $R->watch('[_1] script(s) from older releases remain, without execute permission.',
        scalar @present, \@present)
        if @present;
    return $R->ok('No script from older releases was found.');
}

# 9: mt-search.cgi / mt-cdsearch.cgi while the site does not use search
sub search {
    my ($ctx) = @_;
    my %script = (
        new_search => $ctx->config('SearchScript')            || 'mt-search.cgi',
        cd_search  => $ctx->config('ContentDataSearchScript') || 'mt-cdsearch.cgi',
    );
    my (@open, @unknown);
    for my $app_id (sort keys %script) {
        my $exposure = _exposure($ctx, $script{$app_id}, $app_id);
        push @open,    $script{$app_id} if _is_open($exposure);
        push @unknown, $script{$app_id} if $exposure eq 'unknown';
    }
    return $R->manual('[_1] is present. Its execute permission cannot be read on this platform.',
        join(', ', @unknown))
        if @unknown && !@open;
    return $R->ok('The search scripts cannot be run.', _notes($ctx)) unless @open;

    my $uses = $ctx->templates_referencing('SearchScript', values %script);
    return $R->ok('[_1] can be run, and [_2] template(s) refer to the search script.',
        join(', ', @open), $uses)
        if $uses;
    return $R->watch('[_1] can be run, but no template refers to the search script.', join(', ', @open));
}

# 10: mt-comments.cgi while comments are not used
sub comments {
    my ($ctx) = @_;
    my $script   = $ctx->config('CommentScript') || 'mt-comments.cgi';
    my $exposure = _exposure($ctx, $script, 'comments');
    return $R->manual('[_1] is present. Its execute permission cannot be read on this platform.', $script)
        if $exposure eq 'unknown';
    return $R->ok('[_1] cannot be run.', $script, _notes($ctx)) unless _is_open($exposure);

    return $R->watch('[_1] can be run, but the Comments plugin is not enabled.', $script)
        unless $ctx->component_enabled('Comments');
    my $sites = $ctx->comment_accepting_sites;
    return $R->manual('[_1] can be run. Whether any site accepts comments could not be read.', $script)
        unless defined $sites;
    return $R->ok('[_1] can be run, and [_2] site(s) accept comments.', $script, $sites) if $sites;
    return $R->watch('[_1] can be run, but no site accepts comments.', $script);
}

# 11: mt-shared-preview.cgi while SharedPreview is not used
sub shared_preview {
    my ($ctx) = @_;
    my $script   = $ctx->config('SharedPreviewScript') || 'mt-shared-preview.cgi';
    my $exposure = _exposure($ctx, $script, 'shared_preview');
    return $R->manual('[_1] is present. Its execute permission cannot be read on this platform.', $script)
        if $exposure eq 'unknown';
    return $R->ok('[_1] cannot be run.', $script, _notes($ctx)) unless _is_open($exposure);

    return $R->watch('[_1] can be run, but the SharedPreview plugin is not enabled.', $script)
        unless $ctx->component_enabled('SharedPreview');
    my $previews = $ctx->shared_preview_count;
    return $R->manual('[_1] can be run. Whether shared previews are in use could not be read.', $script)
        unless defined $previews;
    return $R->ok('[_1] can be run, and [_2] shared preview(s) exist.', $script, $previews) if $previews;
    return $R->watch('[_1] can be run, but no shared preview exists.', $script);
}

# 12: RestrictedPSGIApp under PSGI
sub psgi_restricted {
    my ($ctx) = @_;
    my @listed = $ctx->config_list('RestrictedPSGIApp');
    my $psgi   = $ctx->is_psgi;
    return $R->manual(
        'Whether Movable Type runs under PSGI cannot be seen from here. RestrictedPSGIApp currently lists: [_1]',
        @listed ? join(', ', @listed) : '-'
    ) unless defined $psgi;
    return $R->ok('Movable Type is not running under PSGI.') unless $psgi;

    my %listed  = map { $_ => 1 } @listed;
    my @missing = grep { !$listed{$_} } qw(wizard upgrade);
    return $R->action('RestrictedPSGIApp does not list: [_1]', join(', ', @missing)) if @missing;
    return $R->ok('RestrictedPSGIApp lists: [_1]', join(', ', @listed));
}

1;
