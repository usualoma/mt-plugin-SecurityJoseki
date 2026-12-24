package MT::Plugin::SecurityJoseki::Context;

# Everything a check is allowed to look at. This class only ever reads:
# no config or file is changed, nothing is saved to the database, and no
# network request is made. Checks talk to this object instead of MT so
# they can be tested against a mock.

use strict;
use warnings;

use File::Spec;

my $MAX_USERS      = 5000;
my $MAX_LOGIN_LOGS = 20000;

sub new {
    my ($class, %args) = @_;
    return bless {%args}, $class;
}

sub _mt {
    require MT;
    return MT->instance;
}

sub runtime    { $_[0]{runtime} || 'cli' }
sub now        { time }
sub is_windows { $^O eq 'MSWin32' ? 1 : 0 }

sub mt_dir     { _mt()->mt_dir }
sub mt_version { require MT; MT->version_id }

## Configuration

# MT::ConfigMgr::get creates an empty definition for a name it has never
# heard of. Asking type() first keeps a read from leaving that trace.
sub config {
    my ($self, $name) = @_;
    my $cfg = _mt()->config;
    return undef unless defined $cfg->type($name);
    my $value = $cfg->get($name);
    return ref $value eq 'ARRAY' ? $value->[0] : $value;
}

sub config_list {
    my ($self, $name) = @_;
    my $cfg = _mt()->config;
    return unless defined $cfg->type($name);
    my @values = $cfg->get($name);
    return grep { defined $_ && $_ ne '' } map { ref $_ eq 'ARRAY' ? @$_ : $_ } @values;
}

sub config_file { _mt()->{cfg_file} }

# Directive names only. Values are deliberately not kept: mt-config.cgi
# holds the database password.
sub config_file_directives {
    my ($self) = @_;
    my $file = $self->config_file or return;
    open my $fh, '<', $file or return;
    my (@directives, $line);
    while (<$fh>) {
        $line++;
        next if !/\S/ || /^#/;
        my ($name) = /^\s*(\S+)\s+.*$/ or next;    # same shape MT::ConfigMgr accepts
        push @directives, { name => $name, line => $line };
    }
    close $fh;
    return @directives;
}

# Every directive some loaded component defines, lowercased.
sub known_directives {
    require MT;
    my $settings = MT->registry('config_settings') || {};
    return { map { lc $_ => 1 } keys %$settings };
}

# Baseline tables shipped with the plugin (config.yaml: security_joseki_data).
sub data {
    my ($self, $key) = @_;
    require MT;
    my $plugin = MT->component('SecurityJoseki') or return;
    return $plugin->registry('security_joseki_data', $key);
}

## How MT is being served

# 1 / 0, or undef when it cannot be known (the CLI cannot see the web server).
sub is_psgi {
    my ($self) = @_;
    return $self->{psgi} if defined $self->{psgi};
    return undef unless $self->runtime eq 'cms';
    return $ENV{'psgi.input'} ? 1 : 0;
}

sub is_https {
    my ($self) = @_;
    if ($self->runtime eq 'cms' && $self->{app}) {
        return $self->{app}->is_secure ? 1 : 0;
    }
    my $path = $self->admin_cgi_path;
    return 1     if defined $path && $path =~ m{^https://}i;
    return 0     if defined $path && $path =~ m{^http://}i;
    return undef;
}

sub admin_cgi_path {
    my ($self) = @_;
    return $self->config('AdminCGIPath') || $self->config('CGIPath');
}

# Only registered applications are mounted by mt.psgi.
sub app_registered {
    my ($self, $id) = @_;
    require MT;
    return MT->registry('applications', $id) ? 1 : 0;
}

# Script file name => application id, for every registered application.
# Under PSGI these are the only scripts Movable Type serves.
sub app_scripts {
    my ($self) = @_;
    require MT;
    my %scripts;
    for my $apps (@{ MT::Component->registry('applications') || [] }) {
        for my $id (keys %$apps) {
            next unless ref $apps->{$id} eq 'HASH';
            my $script = $apps->{$id}{script} or next;
            $script = eval { MT->handler_to_coderef($script) } unless ref $script;
            my $name = ref $script eq 'CODE' ? eval { $script->() } : undef;
            next unless defined $name && length $name;
            $name =~ s{^/}{};
            $scripts{$name} = $id;
        }
    }
    return \%scripts;
}

# Movable Type registers a plugin under its directory name, before it reads
# config.yaml: the "id" written there is not a lookup key (the MFA-TOTP
# plugin's id is MFATOTP, and only "MFA-TOTP" finds it). Pass every name the
# plugin may be registered under.
sub component_enabled {
    my ($self, @names) = @_;
    require MT;
    return (grep { MT->component($_) } @names) ? 1 : 0;
}

# A system-wide setting of another plugin, read through that plugin so its
# declared default applies. Reading does not save anything. undef means the
# value is unknown: the plugin is not loaded, it declares no such setting
# (an older version of it), or reading failed. Callers must not guess which.
sub plugin_setting {
    my ($self, $names, $key) = @_;
    require MT;
    for my $name (@$names) {
        my $plugin = MT->component($name) or next;
        return scalar eval { $plugin->get_config_value($key, 'system') };
    }
    return;
}

## Files

# { exists => 0|1, executable => 0|1|undef }. The execute bit is read from
# the file mode instead of -x, so the answer does not depend on which OS
# user runs the check. On Windows the bit means nothing, hence undef.
sub file_state {
    my ($self, $name) = @_;
    my $path = File::Spec->catfile($self->mt_dir, $name);
    return { exists => 0 } unless -f $path;
    my $mode = (stat $path)[2];
    return {
        exists     => 1,
        executable => $self->is_windows ? undef : ($mode & 0111) ? 1 : 0,
    };
}

sub list_dir {
    my ($self, $dir) = @_;
    opendir my $dh, $dir or return;
    my @names = grep { $_ ne '.' && $_ ne '..' } readdir $dh;
    closedir $dh;
    return @names;
}

# Plain files under $dir, down to $depth levels, as paths relative to $dir.
# Stops after $limit directory entries so a huge site cannot stall the page;
# the second return value says whether the scan was cut short.
sub scan_files {
    my ($self, $dir, $depth, $limit) = @_;
    my (@found, $seen, $truncated);
    my @queue = ([$dir, '', $depth]);
    while (my $item = shift @queue) {
        my ($abs, $rel, $left) = @$item;
        for my $name ($self->list_dir($abs)) {
            if (++$seen > $limit) { $truncated = 1; last }
            my $path = File::Spec->catfile($abs, $name);
            my $relp = $rel eq '' ? $name : "$rel/$name";
            next if -l $path;
            if    (-f $path)             { push @found, $relp }
            elsif (-d $path && $left > 0) { push @queue, [$path, $relp, $left - 1] }
        }
        last if $truncated;
    }
    return (\@found, $truncated ? 1 : 0);
}

sub temp_dir { $_[0]->config('TempDir') }

sub site_paths {
    my ($self) = @_;
    require MT;
    my %seen;
    my $iter = MT->model('blog')->load_iter({ class => '*' });
    while (my $site = $iter->()) {
        for my $path ($site->site_path, $site->archive_path) {
            $seen{$path} = 1 if defined $path && $path ne '';
        }
    }
    return sort keys %seen;
}

## Core update check

# MT's own "Updates" dashboard widget caches what it fetched. Reading that
# cache lets this plugin judge the patch level without making a request of
# its own. Loaded directly: MT::Session::get_unexpired_value would delete an
# expired row, and this plugin does not write.
sub update_check {
    my ($self) = @_;
    require MT;
    my $cache = MT->model('session')->load({ id => 'Update Check', kind => 'DW' })
        or return;
    return {
        checked_at => $cache->start,
        versions   => $cache->get('versions') || [],
    };
}

## Accounts

# Active users: { id, name, is_superuser, created_on (epoch), mfa (0|1) }.
sub active_users {
    my ($self) = @_;
    return @{ $self->{_users} } if $self->{_users};
    require MT;
    require MT::Author;
    require MT::Util;
    my @users;
    my $iter = MT->model('author')->load_iter(
        { type  => MT::Author::AUTHOR(), status => MT::Author::ACTIVE() },
        { limit => $MAX_USERS });
    while (my $author = $iter->()) {
        my $secret  = eval { $author->meta('mfa_totp_base32_secret') };
        my $created = $author->created_on;
        push @users, {
            id           => $author->id,
            name         => $author->name,
            is_superuser => $author->is_superuser ? 1 : 0,
            created_on   => $created ? MT::Util::ts2epoch(undef, $created) : undef,
            mfa          => $secret ? 1 : 0,
        };
    }
    $self->{_users} = \@users;
    return @users;
}

# { last_login => { author_id => epoch }, since => epoch|undef }.
# "since" is how far back the activity log lets us see. A user missing from
# last_login has not signed in since then; whether that is long enough to
# say anything is the check's call.
sub login_history {
    my ($self) = @_;
    require MT;
    require MT::Util;
    my (%last, $scanned, $oldest_scanned);
    my $iter = MT->model('log')->load_iter(
        { class => '*',          category  => 'login_user' },
        { sort  => 'created_on', direction => 'descend', limit => $MAX_LOGIN_LOGS });
    while (my $log = $iter->()) {
        $scanned++;
        my $at = MT::Util::ts2epoch(undef, $log->created_on);
        $oldest_scanned = $at;
        my $id = $log->author_id;
        ($id) = ($log->message || '') =~ /\(ID:(\d+)\)/ unless $id;
        $last{$id} = $at if $id && !exists $last{$id};
    }

    my $since;
    if ($scanned && $scanned >= $MAX_LOGIN_LOGS) {
        $since = $oldest_scanned;
    }
    else {
        my $first = MT->model('log')->load(
            { class => '*' },
            { sort  => 'created_on', direction => 'ascend', limit => 1 });
        $since = MT::Util::ts2epoch(undef, $first->created_on) if $first;
    }
    return { last_login => \%last, since => $since };
}

## "Is this feature in use?" hints

sub templates_referencing {
    my ($self, @needles) = @_;
    require MT;
    my $count = 0;
    $count += MT->model('template')->count({ text => { like => "%$_%" } }) for @needles;
    return $count;
}

# undef when it cannot be read (e.g. the columns are gone in this version).
sub comment_accepting_sites {
    require MT;
    my $count = eval {
        MT->model('blog')->count([
            { class => '*', allow_reg_comments => 1 }, '-or',
            { class => '*', allow_unreg_comments => 1 },
        ]);
    };
    return $@ ? undef : $count;
}

sub shared_preview_count {
    require MT;
    my $model = eval { MT->model('preview') } or return undef;
    my $count = eval { $model->count };
    return $@ ? undef : $count;
}

1;
