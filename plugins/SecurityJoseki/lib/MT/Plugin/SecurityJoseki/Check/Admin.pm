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

# 16: mt-config.cgi readable over the web. Only a request from outside can
# answer this, and this plugin makes no requests, so it is always manual.
sub config_exposure {
    my ($ctx) = @_;
    my $base = $ctx->admin_cgi_path;
    $base = '' unless defined $base;
    $base .= '/' unless $base =~ m{/$};
    return $R->manual(
        'Open [_1] in a browser while signed out. Anything other than an error page means the file is exposed.',
        $base . 'mt-config.cgi'
    );
}

1;
