package MT::Plugin::SecurityJoseki::Check::API;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;
use MT::Plugin::SecurityJoseki::Check::CGI;

my $R = 'MT::Plugin::SecurityJoseki::Result';

# 22: Data API enabled system-wide. Whether an outside client depends on it
# is not something MT records, so an enabled API is handed to a human.
sub data_api {
    my ($ctx) = @_;
    return $R->ok('Data API is disabled system-wide (DisableDataAPI).') if $ctx->config('DisableDataAPI');

    my $script   = $ctx->config('DataAPIScript') || 'mt-data-api.cgi';
    my $exposure = MT::Plugin::SecurityJoseki::Check::CGI::_exposure($ctx, $script, 'data_api');
    return $R->ok('[_1] is blocked by RestrictedPSGIApp.', $script) if $exposure eq 'restricted';
    return $R->ok('[_1] cannot be run.', $script, MT::Plugin::SecurityJoseki::Check::CGI::_notes($ctx))
        if $exposure eq 'absent' || $exposure eq 'not_executable';
    return $R->manual('Data API is enabled and [_1] can be run. If nothing uses it, turn it off.', $script);
}

# 24: PHP allowed in dynamic templates
sub dynamic_php {
    my ($ctx) = @_;
    return $R->action('DynamicTemplateAllowPHP is enabled.') if $ctx->config('DynamicTemplateAllowPHP');
    return $R->ok('DynamicTemplateAllowPHP is off.');
}

1;
