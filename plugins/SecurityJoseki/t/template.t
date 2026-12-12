use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../lib", "$FindBin::Bin/lib";
use Test::More;

# Static checks on the admin screen template. They need no Movable Type,
# so they also run where the template cannot be rendered.

use MT::Plugin::SecurityJoseki::Result;
use MT::Plugin::SecurityJoseki::Runner;
use MT::Plugin::SecurityJoseki::Report;
use MT::Plugin::SecurityJoseki::Test::Context;

my $file = "$FindBin::Bin/../tmpl/security_joseki.tmpl";
open my $fh, '<', $file or die "$file: $!";
my $tmpl = do { local $/; <$fh> };
close $fh;

subtest 'block tags are balanced' => sub {
    for my $tag (qw(mt:setvarblock mt:loop mt:if mtapp:statusmsg details dl)) {
        my $open  = () = $tmpl =~ /<\Q$tag\E[\s>]/gi;
        my $close = () = $tmpl =~ m{</\Q$tag\E>}gi;
        is $close, $open, "$tag: $open opened, $close closed";
    }
};

subtest 'every value is escaped' => sub {
    my @unescaped = grep { !/\bescape="html"/ && !/name="layout"/ } $tmpl =~ /(<mt:var\b[^>]*>)/gi;
    is_deeply \@unescaped, [], 'no <mt:var> without escape="html"';
};

subtest 'the template only uses what the report provides' => sub {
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
    my $param = $report->template_param($report->build($run));

    my %provided = (layout => 1);    # set by layout/default.tmpl
    my @queue    = ($param);
    while (my $node = shift @queue) {
        for my $key (keys %$node) {
            $provided{$key} = 1;
            push @queue, grep { ref $_ eq 'HASH' } @{ $node->{$key} } if ref $node->{$key} eq 'ARRAY';
        }
    }
    my %used = map { $_ => 1 } $tmpl =~ /<mt:(?:var|if|loop)\s+name="(\w+)"/gi;
    is_deeply [sort grep { !$provided{$_} } keys %used], [], 'no unknown variable';
    cmp_ok scalar(keys %used), '>', 15, 'the scan found the variables';
};

# MT::Component::load_tmpl wraps a plugin template in a translation section
# for its own component, so the template must not open one itself.
unlike $tmpl, qr/__trans_section/, 'no explicit __trans_section';

done_testing;
