use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/lib";
use MT::Plugin::Checkup::Test;
use Test::More;

# Runs all 25 checks against a real Movable Type (the test fixture), so a
# check that misuses an MT API fails here even though it passes with mocks.

use MT::Plugin::Checkup::Context;
use MT::Plugin::Checkup::Runner;
use MT::Plugin::Checkup::Report;

$MT::Plugin::Checkup::Test::env->prepare_fixture('db');

my $checks = MT::Plugin::Checkup::Runner->registry_checks;
is scalar @$checks, 25, 'the registry holds 25 items';

my $run = MT::Plugin::Checkup::Runner->new(
    context => MT::Plugin::Checkup::Context->new(runtime => 'cli'),
    checks  => $checks,
)->run;
is scalar @{ $run->{results} }, 25, '25 results';

for my $entry (@{ $run->{results} }) {
    my ($check, $result) = @{$entry}{qw(check result)};
    unlike $result->message->[0], qr/could not be completed/, "#$check->{number} $check->{id} ran"
        or diag $result->message->[1];
}

my $report = MT::Plugin::Checkup::Report->from_registry;
MT->set_language('ja');
my $data = $report->build($run);
like $report->as_text($data), qr/^総合判定: [ACD] /m, 'the report is translated';
ok !grep({ $_->{label} =~ /^[\x20-\x7e]+$/ } @{ $data->{items} }), 'every item label is translated';

subtest 'command line' => sub {
    my $mt   = $ENV{MT_HOME};
    my $tool = "$FindBin::Bin/../tools/checkup";
    my $json = do {
        local $ENV{MT_HOME} = $mt;
        open my $fh, '-|', $^X, $tool, '--format', 'json' or die $!;
        local $/;
        my $out = <$fh>;
        close $fh;
        $out;
    };
    my $status = $? >> 8;
    ok $status == 0 || $status == 1, "exit status is 0 or 1 (got $status)";
    require JSON::PP;
    my $decoded = eval { JSON::PP->new->utf8->decode($json) };
    ok $decoded, 'prints JSON' or diag $@;
    is scalar @{ $decoded->{items} || [] }, 25, '25 items';
    is $status, ($decoded->{count}{D} ? 1 : 0), 'exit status follows the D count';
};

done_testing;
