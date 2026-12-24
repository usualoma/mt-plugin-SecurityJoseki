use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/../lib", "$FindBin::Bin/lib";
use Test::More;

use MT::Plugin::SecurityJoseki::Result;
use MT::Plugin::SecurityJoseki::Runner;
use MT::Plugin::SecurityJoseki::Report;
use MT::Plugin::SecurityJoseki::Test::Context;

my $R = 'MT::Plugin::SecurityJoseki::Result';

sub run_checks {
    my (@checks) = @_;
    my $n = 0;
    $_->{number} ||= ++$n, $_->{id} ||= "check$n" for @checks;
    return MT::Plugin::SecurityJoseki::Runner->new(
        context => MT::Plugin::SecurityJoseki::Test::Context->new,
        checks  => \@checks,
    )->run;
}

subtest 'grading' => sub {
    my $run = run_checks(
        { max_level => 'D', handler => sub { $R->ok('fine') } },
        { max_level => 'C', handler => sub { $R->action('bad') } },
        { max_level => 'D', handler => sub { $R->manual('look') } },
    );
    is_deeply $run->{count}, { A => 1, C => 1, D => 0, M => 1 }, 'counts';
    is $run->{results}[1]{result}->status, 'C', 'a result is capped at the item ceiling';
    is $run->{overall}, 'C', 'overall is the worst grade; manual items do not grade';

    is run_checks({ max_level => 'D', handler => sub { $R->action('bad') } })->{overall}, 'D', 'D wins';
    is run_checks({ max_level => 'D', handler => sub { $R->manual('look') } })->{overall},
        'A', 'only manual items: nothing graded worse than A';
};

subtest 'a failing check does not pass and does not stop the run' => sub {
    my $run = run_checks(
        { max_level => 'D', handler => sub { die "boom\n" } },
        { max_level => 'D', handler => sub { 'not a result' } },
        { max_level => 'D', handler => undef },
        { max_level => 'D', handler => sub { $R->ok('fine') } },
    );
    is_deeply [map { $_->{result}->status } @{ $run->{results} }], [qw(M M M A)], 'failures become manual';
    is $run->{results}[0]{result}->message->[1], 'boom', 'the error is kept';
};

subtest 'checks receive the context and their definition' => sub {
    my @seen;
    run_checks({ max_level => 'D', id => 'x', handler => sub { @seen = @_; $R->ok('fine') } });
    isa_ok $seen[0], 'MT::Plugin::SecurityJoseki::Context';
    is $seen[1]{id}, 'x';
};

subtest 'report' => sub {
    my $run = run_checks(
        {   number => 59, category => 'files', max_level => 'D', label => 'Files', why => 'Because', fix => 'Do this',
            origin => 'Somewhere',
            handler => sub { $R->action('[_1] file(s)', 2, ['a.zip', ['[_1] (line [_2])', 'b', 3]]) },
        },
        {   number => 4, category => 'cgi', max_level => 'D', label => 'Wizard', why => 'W', fix => 'F', origin => 'O',
            guide_section => 5,
            handler       => sub { $R->ok('[_1] is not present.', 'mt-wizard.cgi') },
        },
    );
    my $report = MT::Plugin::SecurityJoseki::Report->new(
        categories => { cgi => { order => 200, label => 'CGI' }, files => { order => 600, label => 'Files' } },
        guide_url  => 'https://example.com/guide',
        versions   => { plugin => '0.0.1', mt => '9.3.2' },
    );
    my $data = $report->build($run);

    is_deeply [map { $_->{number} } @{ $data->{items} }], [4, 59], 'ordered by category, then number';
    is $data->{items}[1]{message}, '2 file(s)', 'message arguments are filled in';
    is_deeply $data->{items}[1]{details}, ['a.zip', 'b (line 3)'], 'details: plain strings and phrases';
    is $data->{items}[0]{guide_url}, 'https://example.com/guide';
    ok !exists $data->{items}[1]{guide_url}, 'no guide link without a section';

    my $nested = $report->build(run_checks(
        { number => 2, category => 'cgi', max_level => 'D', handler => sub { $R->ok('Until [_1].', $R->phrase('autumn [_1]', 2030)) } },
    ));
    is $nested->{items}[0]{message}, 'Until autumn 2030.', 'an argument that is itself a phrase is filled in';

    my $text = $report->as_text($data);
    like $text, qr/^Overall: D Action required$/m, 'overall line';
    like $text, qr/^\[D\] #59 Files\n    2 file\(s\)\n      - a\.zip\n      - b \(line 3\)\n    Why: Because\n    How to fix: Do this\n/m,
        'a failing item prints its reason and fix';
    like $text,   qr/^\[A\] #4 Wizard\n    mt-wizard\.cgi is not present\.\n\n/m, 'a passing item is brief';
    unlike $text, qr/Why: W/, 'and omits the reason';
    like $report->as_text($data, all => 1), qr/Why: W\n    How to fix: F\n    Origin: O \/ Security guide, section 5 https/,
        '--all prints it, with the guide link';
    like $text, qr/not proof of safety/, 'disclaimer is always printed';

    require JSON::PP;
    my $json = JSON::PP->new->decode($report->as_json($data));
    is $json->{overall},          'D';
    is $json->{items}[1]{status}, 'D';

    my $param = $report->template_param($data);
    is_deeply [map { $_->{label} } @{ $param->{categories} }], ['CGI', 'Files'], 'template: items grouped by category';
    is_deeply [map { "$_->{status}=$_->{count}" } @{ $param->{counts} }], [qw(D=1 C=0 A=1 M=0)], 'template: counts, worst first';
    my ($wizard, $files) = map { $_->{items}[0] } @{ $param->{categories} };
    is $wizard->{badge}, 'badge-success';
    ok $wizard->{is_ok} && !$wizard->{has_details}, 'template: a passing item';
    is $files->{badge}, 'badge-danger';
    is_deeply $files->{details}, [{ text => 'a.zip' }, { text => 'b (line 3)' }], 'template: details as loop rows';
    is $param->{overall_badge}, 'badge-danger';

    my $summary = $report->summary_param($data);
    is_deeply $summary->{action_items}, [{ number => 59, label => 'Files' }], 'summary: only the items graded D';
    ok $summary->{has_action_items} && !exists $summary->{categories}, 'summary: no per-item detail';
    is $summary->{overall}, 'D';

    my $ja = MT::Plugin::SecurityJoseki::Report->new(translate => sub { "<$_[0]>" })->build($run);
    is $ja->{overall_label}, '<Action required>', 'labels go through the translator';

    $run->{results}[0]{check}{label} = sub {'localized by the registry'};
    is $report->build($run)->{items}[1]{label}, 'localized by the registry',
        'a label the registry already turned into a closure is called, not printed';
};

done_testing;
