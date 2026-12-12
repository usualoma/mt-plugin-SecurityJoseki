use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use MT::Plugin::SecurityJoseki::Test;
use Test::More;
use MT::Test::App;
use MT::Test::Permission;

# The admin screen, on a real Movable Type.

$MT::Plugin::SecurityJoseki::Test::env->prepare_fixture('db');

my $admin = MT->model('author')->load(1);
my $user  = MT::Test::Permission->make_author(name => 'joseki_user', nickname => 'joseki user');

subtest 'system administrator' => sub {
    my $app = MT::Test::App->new('MT::App::CMS');
    $app->login($admin);
    $app->get_ok({ __mode => 'security_joseki' });
    $app->has_no_permission_error;
    $app->content_like(qr/id="security-joseki"/, 'the report is rendered');
    my @items = $app->content =~ /id="joseki-item-\d+"/g;
    is scalar @items, 25, '25 items';
    $app->content_unlike(qr/could not be completed/, 'no check failed');
    $app->content_unlike(qr/<__trans/,               'every phrase went through translation');
};

subtest 'anyone else' => sub {
    my $app = MT::Test::App->new('MT::App::CMS');
    $app->login($user);
    $app->get({ __mode => 'security_joseki' });
    $app->has_permission_error;
    $app->content_unlike(qr/id="security-joseki"/, 'the report is not rendered');
};

subtest 'widget summary' => sub {
    my $app = MT::Test::App->new('MT::App::CMS');
    $app->login($admin);
    $app->get_ok({ __mode => 'security_joseki_summary' });
    $app->content_like(qr/data-joseki-summary/, 'the fragment is rendered');
    $app->content_unlike(qr/<html/i,            'without the page layout');
    $app->content_unlike(qr/<__trans/,          'every phrase went through translation');

    $app->login($user);
    $app->get({ __mode => 'security_joseki_summary' });
    $app->has_permission_error;
    $app->content_unlike(qr/data-joseki-summary/, 'not for other users');

    my $widget = MT->registry('applications', 'cms', 'widgets', 'security_joseki');
    is $widget->{system_permission}, 'administer';
};

subtest 'menu' => sub {
    my $menu = MT->registry('applications', 'cms', 'menus', 'settings:security_joseki');
    is $menu->{mode},              'security_joseki';
    is $menu->{system_permission}, 'administer';
};

done_testing;
