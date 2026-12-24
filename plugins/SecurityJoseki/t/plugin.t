use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use MT::Plugin::SecurityJoseki::Test;
use Test::More;
use MT::Plugin::SecurityJoseki;

$MT::Plugin::SecurityJoseki::Test::env->prepare_fixture('db');

my $plugin = MT::Plugin::SecurityJoseki::plugin();
ok $plugin, 'plugin is loaded';
is $plugin->id, 'SecurityJoseki', 'plugin id';
is $plugin->version, '1.1.0', 'plugin version';

done_testing;
