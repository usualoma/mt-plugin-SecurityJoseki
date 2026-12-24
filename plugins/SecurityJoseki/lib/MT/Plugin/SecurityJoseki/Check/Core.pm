package MT::Plugin::SecurityJoseki::Check::Core;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;

my $R = 'MT::Plugin::SecurityJoseki::Result';

# How long the core update-check cache is trusted to say "nothing newer".
my $CACHE_FRESH_DAYS = 7;

# How far ahead an end of life starts to be reported.
my $SUPPORT_WARNING_DAYS = 90;

sub _tuple {
    my ($version) = @_;
    return unless defined $version && $version =~ /^(\d+)\.(\d+)(?:\.(\d+))?/;
    return ($1, $2, defined $3 ? $3 : 0);
}

sub _cmp {
    my @a = _tuple($_[0]);
    my @b = _tuple($_[1]);
    return $a[0] <=> $b[0] || $a[1] <=> $b[1] || $a[2] <=> $b[2];
}

sub _series {
    my @t = _tuple($_[0]) or return;
    return "$t[0].$t[1]";
}

# 1: Is the core on the latest patch of its series?
sub latest_patch {
    my ($ctx) = @_;
    my $current = $ctx->mt_version;
    my $series  = _series($current)
        or return $R->manual('The Movable Type version "[_1]" could not be read.', $current);

    my $cache = $ctx->update_check;
    if ($cache) {
        my @newer = grep { (_series($_) || '') eq $series && _cmp($_, $current) > 0 }
            map { $_->{version} } @{ $cache->{versions} };
        return $R->action(
            'A newer patch release is available: [_1] (running [_2]).',
            join(', ', @newer), $current
        ) if @newer;

        my $age = int(($ctx->now - ($cache->{checked_at} || 0)) / 86400);
        return $R->ok(
            'Running [_1]. The update check built into Movable Type found no newer [_2] patch [_3] day(s) ago.',
            $current, $series, $age
        ) if $age <= $CACHE_FRESH_DAYS;
    }

    my $baseline = ($ctx->data('latest_patch') || {})->{$series};
    if ($baseline && _cmp($current, $baseline) < 0) {
        return $R->action('Running [_1], which is older than [_2].', $current, $baseline);
    }

    # Being level with a table that was frozen at release time is not proof
    # of being current, so this is never reported as a pass.
    return $R->manual(
        'Running [_1]. No recent update information is available, so compare it with the latest release yourself.',
        $current
    );
}

# The lifecycle policy states a milestone as a day, as a month, or only as
# "autumn". Each becomes the span of days it may fall on, so that a judgment
# never claims more than the policy says. Returns (first day, last day, how
# to show it); the days are only ever compared as strings.
sub _window {
    my ($value) = @_;
    return unless defined $value;
    return ($value, $value, $value) if $value =~ /^\d{4}-\d{2}-\d{2}$/;
    return ("$value-01", "$value-31", $value) if $value =~ /^\d{4}-\d{2}$/;
    return ("$1-09-01", "$1-11-30", $R->phrase('autumn [_1]', $1)) if $value =~ /^(\d{4})-autumn$/;
    return;
}

# 2: Is the series still supported?
sub supported_series {
    my ($ctx) = @_;
    my $current = $ctx->mt_version;
    my $series  = _series($current)
        or return $R->manual('The Movable Type version "[_1]" could not be read.', $current);

    # "eol" ends every fix. "eom" ends regular maintenance: from then on only
    # critical security fixes are provided. A bare value is an end of life.
    my $entry = ($ctx->data('support_end') || {})->{$series};
    $entry = { eol => $entry } if defined $entry && !ref $entry;
    my ($eol_from, $eol_to, $eol) = _window($entry && $entry->{eol})
        or return $R->manual(
        'This plugin has no end-of-life date on record for the [_1] series. Check the lifecycle policy.',
        $series
        );
    my ($eom_from, $eom_to, $eom) = _window($entry->{eom});

    my $today = _date($ctx->now);
    my $warn  = _date($ctx->now + $SUPPORT_WARNING_DAYS * 86400);

    return $R->action('The [_1] series reached its end of life ([_2]) and no longer receives security fixes.',
        $series, $eol)
        if $today gt $eol_to;
    return $R->watch(
        'The [_1] series is scheduled to reach its end of life during [_2]. The exact date is not on record, so check the lifecycle policy.',
        $series, $eol
    ) if $today ge $eol_from && $eol_from ne $eol_to;
    return $R->watch('The [_1] series reaches its end of life soon ([_2]). After that it receives no security fixes.',
        $series, $eol)
        if $warn ge $eol_from;

    if (defined $eom_from) {
        return $R->watch(
            'Regular maintenance of the [_1] series has ended ([_2]). Until its end of life ([_3]), only critical security fixes are provided.',
            $series, $eom, $eol
        ) if $today gt $eom_to;
        return $R->watch(
            'Regular maintenance of the [_1] series is scheduled to end during [_2]. After that, until its end of life ([_3]), only critical security fixes are provided.',
            $series, $eom, $eol
        ) if $today ge $eom_from && $eom_from ne $eom_to;
        return $R->ok(
            'The [_1] series is scheduled to be in regular maintenance until [_2] and to receive security fixes until [_3].',
            $series, $eom, $eol
        );
    }
    return $R->ok('The [_1] series is scheduled to receive security fixes until [_2].', $series, $eol);
}

sub _date {
    my @t = localtime $_[0];
    return sprintf '%04d-%02d-%02d', $t[5] + 1900, $t[4] + 1, $t[3];
}

# 3: Is DebugMode left on?
sub debug_mode {
    my ($ctx) = @_;
    my $mode = $ctx->config('DebugMode') || 0;
    return $R->action('DebugMode is set to [_1].', $mode) if $mode;
    return $R->ok('DebugMode is off.');
}

1;
