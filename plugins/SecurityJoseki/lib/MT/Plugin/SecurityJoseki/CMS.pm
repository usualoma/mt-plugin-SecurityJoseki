package MT::Plugin::SecurityJoseki::CMS;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki;
use MT::Plugin::SecurityJoseki::Context;
use MT::Plugin::SecurityJoseki::Runner;
use MT::Plugin::SecurityJoseki::Report;

# __mode=security_joseki: the one admin screen. System scope, system administrators
# only: the report names users, files and settings.
sub security_joseki {
    my $app = shift;

    return $app->return_to_dashboard(redirect => 1) if $app->param('blog_id');

    my $user = $app->user;
    return $app->permission_denied unless $user && $user->is_superuser;

    my $plugin = MT::Plugin::SecurityJoseki::plugin();
    my $run    = MT::Plugin::SecurityJoseki::Runner->new(
        context => MT::Plugin::SecurityJoseki::Context->new(runtime => 'cms', app => $app),
        checks  => MT::Plugin::SecurityJoseki::Runner->registry_checks,
    )->run;
    my $report = MT::Plugin::SecurityJoseki::Report->from_registry;
    my $param  = $report->template_param($report->build($run));
    $param->{screen_id} = 'security_joseki';

    $app->add_breadcrumb($plugin->translate('Security Checkup'));
    return $plugin->load_tmpl('security_joseki.tmpl', $param);
}

1;
