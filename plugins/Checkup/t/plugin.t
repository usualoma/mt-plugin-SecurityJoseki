use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/lib";
use MT::Plugin::Checkup::Test;
use Test::More;
use MT::Plugin::Checkup;

$MT::Plugin::Checkup::Test::env->prepare_fixture('db');

my $plugin = MT::Plugin::Checkup::plugin();
ok $plugin, 'plugin is loaded';
is $plugin->id, 'Checkup', 'plugin id';
is $plugin->version, '0.0.1', 'plugin version';

done_testing;
