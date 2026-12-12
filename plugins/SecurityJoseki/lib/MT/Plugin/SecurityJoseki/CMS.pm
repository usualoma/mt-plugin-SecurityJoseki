package MT::Plugin::SecurityJoseki::CMS;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki;
use MT::Plugin::SecurityJoseki::Context;
use MT::Plugin::SecurityJoseki::Runner;
use MT::Plugin::SecurityJoseki::Report;

# The report names users, files and settings: system administrators only.
sub _is_allowed {
    my ($app) = @_;
    my $user = $app->user;
    return $user && $user->is_superuser ? 1 : 0;
}

sub _run {
    my ($app) = @_;
    my $run = MT::Plugin::SecurityJoseki::Runner->new(
        context => MT::Plugin::SecurityJoseki::Context->new(runtime => 'cms', app => $app),
        checks  => MT::Plugin::SecurityJoseki::Runner->registry_checks,
    )->run;
    my $report = MT::Plugin::SecurityJoseki::Report->from_registry;
    return ($report, $report->build($run));
}

# __mode=security_joseki: the full report. System scope only.
sub security_joseki {
    my $app = shift;

    return $app->return_to_dashboard(redirect => 1) if $app->param('blog_id');
    return $app->permission_denied unless _is_allowed($app);

    my $plugin = MT::Plugin::SecurityJoseki::plugin();
    my ($report, $data) = _run($app);
    my $param = $report->template_param($data);
    $param->{screen_id} = 'security_joseki';

    $app->add_breadcrumb($plugin->translate('Security Checkup'));
    return $plugin->load_tmpl('security_joseki.tmpl', $param);
}

# __mode=security_joseki_summary: an HTML fragment for the dashboard widget.
# The widget fetches it after the dashboard is shown, so the dashboard never
# waits for the checks.
sub summary {
    my $app = shift;

    return $app->permission_denied unless _is_allowed($app);

    my ($report, $data) = _run($app);
    my $param = $report->summary_param($data);
    $param->{page_url} = $app->uri(mode => 'security_joseki');
    return MT::Plugin::SecurityJoseki::plugin()->load_tmpl('security_joseki_summary.tmpl', $param);
}

1;
