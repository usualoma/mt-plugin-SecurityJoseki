package MT::Plugin::SecurityJoseki::Check::Admin;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;

my $R = 'MT::Plugin::SecurityJoseki::Result';

my %DEFAULT_SCRIPT = (
    AdminScript   => 'mt.cgi',
    UpgradeScript => 'mt-upgrade.cgi',
);

# 13: AdminScript / UpgradeScript still on their default names
sub script_names {
    my ($ctx) = @_;
    my @default = grep { ($ctx->config($_) || $DEFAULT_SCRIPT{$_}) eq $DEFAULT_SCRIPT{$_} }
        sort keys %DEFAULT_SCRIPT;
    return $R->watch('Still on the default name: [_1]', join(', ', @default)) if @default;
    return $R->ok('AdminScript and UpgradeScript have both been renamed.');
}

# 14: admin screen over HTTPS
sub https {
    my ($ctx) = @_;
    my $https = $ctx->is_https;
    return $R->manual(
        'Whether the admin screen uses HTTPS cannot be seen from here: AdminCGIPath / CGIPath ("[_1]") has no scheme.',
        defined $ctx->admin_cgi_path ? $ctx->admin_cgi_path : ''
    ) unless defined $https;
    return $R->ok('The admin screen is served over HTTPS.') if $https;
    return $R->watch('The admin screen is served over plain HTTP.');
}

1;
