package MT::Plugin::SecurityJoseki::Check::Account;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;

my $R = 'MT::Plugin::SecurityJoseki::Result';

# Movable Type's shipped lockout settings.
my %LOCKOUT_DEFAULT = (
    UserLockoutLimit    => 6,
    UserLockoutInterval => 1800,
    IPLockoutLimit      => 10,
    IPLockoutInterval   => 1800,
);

my $DEFAULT_MIN_PASSWORD_LENGTH = 8;
my $DEFAULT_INACTIVE_DAYS       = 180;

my %GUESSABLE_NAME = map { $_ => 1 } qw(
    admin administrator root user test guest demo
    mt movabletype melody webmaster manager master
);

# 17: system administrators without multi-factor authentication
sub mfa {
    my ($ctx) = @_;
    return $R->watch('The MFA plugin is not enabled.') unless $ctx->component_enabled('MFA');
    return $R->watch('The MFA-TOTP plugin is not enabled, so no authentication device can be set up.')
        unless $ctx->component_enabled('MFA-TOTP', 'MFATOTP');

    my @admins  = grep { $_->{is_superuser} } $ctx->active_users;
    my @without = grep { !$_->{mfa} } @admins;
    return $R->watch(
        '[_1] of [_2] system administrator(s) have no authentication device set up.',
        scalar @without, scalar @admins, [map { $_->{name} } @without]
    ) if @without;
    return $R->ok('All [_1] system administrator(s) have an authentication device set up.', scalar @admins);
}

# 67: setting up multi-factor authentication is not enforced. The setting
# belongs to the MFA plugin (mfa_enforcement, system scope, off by default).
# A version of the plugin without it gives no value, which is not the same
# as "off", so that case is manual.
sub mfa_enforcement {
    my ($ctx) = @_;
    return $R->watch('The MFA plugin is not enabled.') unless $ctx->component_enabled('MFA');

    my $enforced = $ctx->plugin_setting(['MFA'], 'mfa_enforcement');
    return $R->manual(
        'The enforcement setting of the MFA plugin could not be read. Check the multi-factor authentication rules in the system-wide user settings.'
    ) unless defined $enforced;
    return $R->ok('Every user is required to set up multi-factor authentication.') if $enforced;
    return $R->watch(
        'Setting up multi-factor authentication is left to each user. A user who has not set it up signs in with a password alone.'
    );
}

# 18: password validation rules
sub password_rules {
    my ($ctx) = @_;
    my @rules = $ctx->config_list('UserPasswordValidation');
    my $min   = $ctx->config('UserPasswordMinLength');
    $min = $DEFAULT_MIN_PASSWORD_LENGTH unless defined $min;
    return $R->watch('No password validation rule is set (minimum length: [_1]).', $min) unless @rules;
    return $R->watch('The minimum password length is [_1], shorter than the default of [_2].',
        $min, $DEFAULT_MIN_PASSWORD_LENGTH)
        if $min < $DEFAULT_MIN_PASSWORD_LENGTH;
    return $R->ok('Password rules: [_1]; minimum length: [_2].', join(', ', @rules), $min);
}

# 19: lockout disabled, or looser than shipped
sub lockout {
    my ($ctx) = @_;
    my %value = map {
        my $v = $ctx->config($_);
        ($_ => defined $v ? $v : $LOCKOUT_DEFAULT{$_})
    } keys %LOCKOUT_DEFAULT;

    my @problems;
    for my $kind (qw(User IP)) {
        my ($limit, $interval) = ("${kind}LockoutLimit", "${kind}LockoutInterval");
        if (!$value{$limit}) {
            push @problems, ['[_1] is 0, which turns this lockout off.', $limit];
            next;
        }
        push @problems, ['[_1] is [_2] (default: [_3]).', $limit, $value{$limit}, $LOCKOUT_DEFAULT{$limit}]
            if $value{$limit} > $LOCKOUT_DEFAULT{$limit};
        push @problems, ['[_1] is [_2] (default: [_3]).', $interval, $value{$interval}, $LOCKOUT_DEFAULT{$interval}]
            if $value{$interval} < $LOCKOUT_DEFAULT{$interval};
    }
    return $R->watch('Lockout is disabled or looser than the default.', \@problems) if @problems;
    return $R->ok('Lockout is at least as strict as the default.');
}

# 20: active users who have not signed in for a long time
sub inactive_users {
    my ($ctx) = @_;
    my $days   = $ctx->data('inactive_days') || $DEFAULT_INACTIVE_DAYS;
    my $cutoff = $ctx->now - $days * 86400;

    my $history = $ctx->login_history;
    my $last    = $history->{last_login} || {};
    my @stale   = grep {
        my $created = $_->{created_on};
        my $login   = $last->{ $_->{id} };
        (!defined $created || $created < $cutoff) && (!defined $login || $login < $cutoff)
    } $ctx->active_users;

    return $R->ok('Every active user has signed in, or was created, within the last [_1] day(s).', $days)
        unless @stale;

    # No sign-in on record only means something if the log reaches back
    # far enough to have recorded one.
    my $since = $history->{since};
    my $names = [map { $_->{name} } @stale];
    return $R->manual(
        'The activity log does not go back [_1] day(s), so [_2] user(s) without a recorded sign-in cannot be judged.',
        $days, scalar @stale, $names
    ) if !defined $since || $since > $cutoff;

    return $R->watch('[_1] active user(s) have not signed in for [_2] day(s) or more.', scalar @stale, $days, $names);
}

# 21: user names that are defaults or easy to guess
sub guessable_names {
    my ($ctx) = @_;
    my @hits = grep { $GUESSABLE_NAME{ lc $_->{name} } } $ctx->active_users;
    return $R->watch('[_1] active user(s) have an easily guessed name.',
        scalar @hits, [map { $_->{name} } @hits])
        if @hits;
    return $R->ok('No active user has an easily guessed name.');
}

1;
