use strict;
use warnings;
use utf8;
use FindBin;
use lib "$FindBin::Bin/../lib", "$FindBin::Bin/lib";
use Test::More;

# Checks config.yaml and the lexicon against the code, without Movable Type.

BEGIN {
    eval { require YAML::Tiny; 1 } or plan skip_all => 'YAML::Tiny is required';

    # MT::Plugin::L10N comes from Movable Type; the lexicon is all we need.
    unless (eval { require MT::Plugin::L10N; 1 }) {
        $INC{'MT/Plugin/L10N.pm'} = __FILE__;
        @MT::Plugin::L10N::ISA = ();
    }
}

my $root   = "$FindBin::Bin/..";
my $config = YAML::Tiny->read("$root/config.yaml")->[0];
my $checks = $config->{security_joseki_checks};

# The 25 items. Numbers come from the candidate list of the plan, so the gaps
# are intentional. 67 was added after the plan and took the place of 16.
my @NUMBERS = (1 .. 14, 17 .. 22, 24, 33, 59, 66, 67);

is scalar keys %$checks, 25, 'exactly 25 items';
is_deeply [sort { $a <=> $b } map { $_->{number} } values %$checks], \@NUMBERS, 'the planned item numbers';

for my $key (qw(schema_version object_types settings)) {
    ok !exists $config->{$key}, "no $key: installing must not require mt-upgrade.cgi";
}

my %category = %{ $config->{security_joseki_categories} };
is scalar keys %category, 6, 'six categories';

for my $id (sort { $checks->{$a}{number} <=> $checks->{$b}{number} } keys %$checks) {
    my $check = $checks->{$id};
    subtest "#$check->{number} $id" => sub {
        ok $category{ $check->{category} }, 'known category';
        like $check->{max_level}, qr/^[CD]$/, 'ceiling is C or D';
        ok length($check->{$_} || ''), "has $_" for qw(label why fix);
        ok length($check->{origin} || '') || $check->{guide_section}, 'says where it comes from';

        my ($package, $sub) = $check->{handler} =~ /^\$SecurityJoseki::(.+)::(\w+)$/
            or return fail "handler format: $check->{handler}";
        (my $file = "$package.pm") =~ s{::}{/}g;
        ok eval { require $file; 1 }, "loads $package" or diag $@;
        ok $package->can($sub), "$package\::$sub exists";
    };
}

subtest 'baseline tables' => sub {
    my $data = $config->{security_joseki_data};
    for my $series (sort keys %{ $data->{latest_patch} }) {
        like $series, qr/^\d+\.\d+$/, "latest_patch: $series is a series";
        like $data->{latest_patch}{$series}, qr/^\Q$series\E\.\d+$/, "latest_patch: $data->{latest_patch}{$series} belongs to $series";
    }
    my $when = qr/^\d{4}-(?:\d{2}(?:-\d{2})?|autumn)$/;
    for my $series (sort keys %{ $data->{support_end} }) {
        my $entry = $data->{support_end}{$series};
        like $series, qr/^\d+\.\d+$/, "support_end: $series is a series";
        is_deeply [sort keys %$entry], [qw(eol eom)], "support_end: $series has both milestones";
        like $entry->{$_}, $when, "support_end: $series $_ is a day, a month or an autumn" for qw(eom eol);
        cmp_ok substr($entry->{eom}, 0, 4), '<=', substr($entry->{eol}, 0, 4), "support_end: $series ends maintenance first";
    }
    ok $data->{support_end}{$_}, "support_end covers $_, which latest_patch lists" for sort keys %{ $data->{latest_patch} };
    cmp_ok $data->{inactive_days}, '>', 0, 'inactive_days';
};

subtest 'admin screen and widget' => sub {
    my $cms = $config->{applications}{cms};
    for my $mode (sort keys %{ $cms->{methods} }) {
        my ($package, $sub) = $cms->{methods}{$mode} =~ /^\$SecurityJoseki::(.+)::(\w+)$/
            or return fail "handler format: $cms->{methods}{$mode}";
        open my $fh, '<', "$root/lib/" . join('/', split /::/, $package) . '.pm' or return fail "$package: $!";
        my $source = do { local $/; <$fh> };
        like $source, qr/^sub \Q$sub\E\b/m, "__mode=$mode: $package\::$sub exists";
    }
    for my $entry (values %{ $cms->{menus} }, values %{ $cms->{widgets} }) {
        is $entry->{system_permission}, 'administer', "$entry->{label}: system administrators only";
        ok $cms->{methods}{ $entry->{mode} }, "menu mode $entry->{mode} is registered" if $entry->{mode};
        ok -f "$root/tmpl/$entry->{template}", "template $entry->{template} exists" if $entry->{template};
    }
    is $cms->{widgets}{security_joseki}{view}, 'system', 'the widget is for the system dashboard only';
};

subtest 'Japanese lexicon covers every phrase' => sub {
    require MT::Plugin::SecurityJoseki::L10N::ja;
    my %ja = do { no warnings 'once'; %MT::Plugin::SecurityJoseki::L10N::ja::Lexicon };

    my %phrases;
    $phrases{ $_->{label} } = 'category label' for values %category;
    for my $check (values %$checks) {
        $phrases{ $check->{$_} } = "config.yaml $_" for grep { defined $check->{$_} } qw(label why fix origin);
    }
    my ($description) = $config->{description} =~ /phrase="([^"]+)"/;
    $phrases{$description} = 'plugin description';
    $phrases{ $_->{label} } = 'menu or widget label'
        for map { values %{ $config->{applications}{cms}{$_} } } qw(menus widgets);

    # Phrases in templates and translate() calls.
    for my $file (glob("$root/tmpl/*.tmpl"), "$root/lib/MT/Plugin/SecurityJoseki/CMS.pm") {
        open my $fh, '<', $file or die "$file: $!";
        my $text = do { local $/; <$fh> };
        $phrases{$1} = $file while $text =~ /<__trans phrase="([^"]+)"/g;
        $phrases{$1} = $file while $text =~ /->translate\('([^']+)'/g;
    }

    # Phrases in code: the first string of a Result constructor, the first
    # string of a [phrase, args] detail, _t('...') calls and the report labels.
    for my $file (glob("$root/lib/MT/Plugin/SecurityJoseki/Check/*.pm"), map {"$root/lib/MT/Plugin/SecurityJoseki/$_.pm"} qw(Runner Report)) {
        open my $fh, '<', $file or die "$file: $!";
        my $code = do { local $/; <$fh> };
        my $q    = qr/'((?:[^'\\]|\\.)*)'/;
        $phrases{$1} = $file while $code =~ /->(?:ok|watch|action|manual|phrase)\(\s*$q/g;
        $phrases{$1} = $file while $code =~ /\[\s*$q\s*,/g;
        $phrases{$1} = $file while $code =~ /\[\[$q\]\]/g;
        $phrases{$1} = $file while $code =~ /_t\(\s*$q/g;
        $phrases{$1} = $file while $code =~ /^\s+[ACDM] => $q,$/mg;
        $phrases{$1} = $file while $code =~ /\$DISCLAIMER =\s*$q/g;
    }

    cmp_ok scalar(keys %phrases), '>', 150, 'the scan found the phrases';
    my @missing = sort grep { !exists $ja{$_} } keys %phrases;
    is_deeply \@missing, [], 'nothing untranslated';
    my @unused = sort grep { !exists $phrases{$_} } keys %ja;
    is_deeply \@unused, [], 'nothing stale in the lexicon';

    for my $phrase (sort keys %ja) {
        my @in  = sort $phrase       =~ /\[_\d+\]/g;
        my @out = sort $ja{$phrase}  =~ /\[_\d+\]/g;
        is_deeply \@out, \@in, "placeholders match: $phrase" if "@in" ne "@out";
    }
};

done_testing;
