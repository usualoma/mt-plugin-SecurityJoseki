use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib", "$FindBin::Bin/lib";
use Test::More;

# Static checks on the templates. They need no Movable Type, so they also
# run where the templates cannot be rendered.

use MT::Plugin::SecurityJoseki::Result;
use MT::Plugin::SecurityJoseki::Runner;
use MT::Plugin::SecurityJoseki::Report;
use MT::Plugin::SecurityJoseki::Test::Context;

my $R   = 'MT::Plugin::SecurityJoseki::Result';
my $run = MT::Plugin::SecurityJoseki::Runner->new(
    context => MT::Plugin::SecurityJoseki::Test::Context->new,
    checks  => [{
        id      => 'x', number => 4, category => 'cgi', max_level => 'D', guide_section => 5,
        label   => 'L', why => 'W', fix => 'F', origin => 'O',
        handler => sub { $R->action('m', ['d']) },
    }],
)->run;
my $report = MT::Plugin::SecurityJoseki::Report->new(
    guide_url => 'https://example.com/',
    versions  => { plugin => '1', mt => '9' },
);
my $data = $report->build($run);

# Template => what it is given, besides what Movable Type itself sets.
my %templates = (
    'security_joseki.tmpl'         => { %{ $report->template_param($data) }, layout   => 1 },
    'security_joseki_summary.tmpl' => { %{ $report->summary_param($data) },  page_url => 1 },
    'security_joseki_widget.tmpl'  => { script_url => 1 },
);

is_deeply [sort map { s{.*/}{}r } glob("$FindBin::Bin/../tmpl/*.tmpl")], [sort keys %templates], 'every template is covered';

for my $name (sort keys %templates) {
    subtest $name => sub {
        my $file = "$FindBin::Bin/../tmpl/$name";
        open my $fh, '<', $file or die "$file: $!";
        my $tmpl = do { local $/; <$fh> };
        close $fh;

        for my $tag (qw(mt:setvarblock mt:loop mt:if mtapp:statusmsg mtapp:widget details dl ul script style)) {
            my $open  = () = $tmpl =~ /<\Q$tag\E[\s>]/gi;
            my $close = () = $tmpl =~ m{</\Q$tag\E>}gi;
            is $close, $open, "$tag: $open opened, $close closed";
        }

        my @unescaped = grep { !/\bescape="html"/ && !/name="layout"/ } $tmpl =~ /(<mt:var\b[^>]*>)/gi;
        is_deeply \@unescaped, [], 'no <mt:var> without escape="html"';

        my %provided;
        my @queue = ($templates{$name});
        while (my $node = shift @queue) {
            for my $key (keys %$node) {
                $provided{$key} = 1;
                push @queue, grep { ref $_ eq 'HASH' } @{ $node->{$key} } if ref $node->{$key} eq 'ARRAY';
            }
        }
        my %used = map { $_ => 1 } $tmpl =~ /<mt:(?:var|if|loop)\s+name="(\w+)"/gi;
        is_deeply [sort grep { !$provided{$_} } keys %used], [], 'no unknown variable';
        ok scalar(keys %used), 'the scan found the variables';

        # MT::Component::load_tmpl wraps a plugin template in a translation
        # section for its own component: the template must not open one.
        unlike $tmpl, qr/__trans_section/, 'no explicit __trans_section';

        # Fetched HTML is parsed and one known element is taken from it.
        unlike $tmpl, qr/innerHTML|document\.write|\beval\(/, 'no script writes a string as HTML';
    };
}

done_testing;
