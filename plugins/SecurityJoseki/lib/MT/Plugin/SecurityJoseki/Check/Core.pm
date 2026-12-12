package MT::Plugin::SecurityJoseki::Check::Core;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;

my $R = 'MT::Plugin::SecurityJoseki::Result';

# How long the core update-check cache is trusted to say "nothing newer".
my $CACHE_FRESH_DAYS = 7;

# How far ahead an end of support starts to be reported.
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

# 2: Is the series still supported?
sub supported_series {
    my ($ctx) = @_;
    my $current = $ctx->mt_version;
    my $series  = _series($current)
        or return $R->manual('The Movable Type version "[_1]" could not be read.', $current);

    my $end = ($ctx->data('support_end') || {})->{$series}
        or return $R->manual(
        'This plugin has no end-of-support date on record for the [_1] series. Check the lifecycle policy.',
        $series
        );

    my $today  = _date($ctx->now);
    my $warn   = _date($ctx->now + $SUPPORT_WARNING_DAYS * 86400);
    return $R->action('Support for the [_1] series ended on [_2].', $series, $end) if $end lt $today;
    return $R->watch('Support for the [_1] series ends on [_2].', $series, $end)   if $end lt $warn;
    return $R->ok('The [_1] series is supported until [_2].', $series, $end);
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
