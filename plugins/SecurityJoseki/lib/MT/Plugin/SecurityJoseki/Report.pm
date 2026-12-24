package MT::Plugin::SecurityJoseki::Report;

# Turns a Runner result into translated, display-ready data, and renders
# it as text or JSON. The admin screen and the CLI both start from build().

use strict;
use warnings;

my %STATUS_LABEL = (
    A => 'No problem found',
    C => 'Needs monitoring',
    D => 'Action required',
    M => 'Check manually',
);

# Manual items are not a grade, so the text output marks them with "?".
my %STATUS_MARK = (A => 'A', C => 'C', D => 'D', M => '?');

my $DISCLAIMER =
    'This looks at settings and files only. It does not detect vulnerabilities, a clean result is not proof of safety, and it is not an official tool.';

sub new {
    my ($class, %args) = @_;
    return bless {
        translate  => $args{translate},
        categories => $args{categories} || {},
        guide_url  => $args{guide_url},
        versions   => $args{versions} || {},
    }, $class;
}

sub from_registry {
    my ($class) = @_;
    require MT;
    my $plugin = MT->component('SecurityJoseki') or die "SecurityJoseki plugin is not loaded\n";
    return $class->new(
        translate  => sub { $plugin->translate(@_) },
        categories => $plugin->registry('security_joseki_categories') || {},
        guide_url  => scalar $plugin->registry('security_joseki_guide_url'),
        versions   => { plugin => $plugin->version, mt => MT->version_id },
    );
}

sub _t {
    my ($self, $phrase, @args) = @_;
    return '' unless defined $phrase;

    # MT::Component turns every registry value keyed "label" into a closure
    # that translates itself.
    return $phrase->() if ref $phrase eq 'CODE';
    @args = map { ref $_ eq 'MT::Plugin::SecurityJoseki::Result::Phrase' ? $self->_t(@$_) : $_ } @args;
    return $self->{translate}->($phrase, @args) if $self->{translate};
    $phrase =~ s/\[_(\d+)\]/defined $args[$1 - 1] ? $args[$1 - 1] : ''/ge;
    return $phrase;
}

sub build {
    my ($self, $run) = @_;
    my $categories = $self->{categories};
    my @items;
    for my $entry (@{ $run->{results} }) {
        my ($check, $result) = @{$entry}{qw(check result)};
        my $category = $categories->{ $check->{category} || '' } || {};
        my $section  = $check->{guide_section};
        push @items, {
            id             => $check->{id},
            number         => $check->{number},
            category       => $check->{category},
            category_label => $self->_t($category->{label} || $check->{category}),
            category_order => $category->{order} || 0,
            status         => $result->status,
            status_label   => $self->_t($STATUS_LABEL{ $result->status }),
            label          => $self->_t($check->{label}),
            message        => $self->_t(@{ $result->message }),
            details        => [map { ref $_ ? $self->_t(@$_) : $_ } @{ $result->details }],
            why            => $self->_t($check->{why}),
            fix            => $self->_t($check->{fix}),
            origin         => $self->_t($check->{origin}),
            $section
            ? (
                guide_section => $section,
                guide_label   => $self->_t('Security guide, section [_1]', $section),
                guide_url     => $self->{guide_url},
                )
            : (),
        };
    }
    @items = sort { $a->{category_order} <=> $b->{category_order} || $a->{number} <=> $b->{number} } @items;

    return {
        versions      => $self->{versions},
        overall       => $run->{overall},
        overall_label => $self->_t($STATUS_LABEL{ $run->{overall} }),
        count         => { %{ $run->{count} } },
        status_labels => { map { $_ => $self->_t($STATUS_LABEL{$_}) } keys %STATUS_LABEL },
        disclaimer    => $self->_t($DISCLAIMER),
        items         => \@items,
    };
}

# The same data, shaped for the admin screen template: items grouped by
# category, plus the presentation hints a template cannot compute.
my %BADGE = (A => 'badge-success', C => 'badge-warning', D => 'badge-danger', M => 'badge-default');

sub template_param {
    my ($self, $data) = @_;
    my (@categories, %by_id);
    for my $item (@{ $data->{items} }) {
        my $category = $by_id{ $item->{category} };
        if (!$category) {
            $category = $by_id{ $item->{category} } = { label => $item->{category_label}, items => [] };
            push @categories, $category;
        }
        push @{ $category->{items} }, {
            (map { $_ => $item->{$_} } qw(id number status status_label label message why fix origin guide_label guide_url)),
            badge       => $BADGE{ $item->{status} },
            is_ok       => $item->{status} eq 'A' ? 1 : 0,
            has_details => @{ $item->{details} } ? 1 : 0,
            details     => [map { { text => $_ } } @{ $item->{details} }],
        };
    }
    return {
        overall        => $data->{overall},
        overall_label  => $data->{overall_label},
        overall_badge  => $BADGE{ $data->{overall} },
        disclaimer     => $data->{disclaimer},
        plugin_version => $data->{versions}{plugin},
        mt_version     => $data->{versions}{mt},
        counts         => [
            map { { status => $_, label => $data->{status_labels}{$_}, count => $data->{count}{$_} || 0, badge => $BADGE{$_} } }
                qw(D C A M)
        ],
        categories => \@categories,
    };
}

# The short form for the dashboard widget: the totals, and the items graded D.
sub summary_param {
    my ($self, $data) = @_;
    my $param  = $self->template_param($data);
    my @action = grep { $_->{status} eq 'D' } map { @{ $_->{items} } } @{ delete $param->{categories} };
    $param->{action_items}     = [map { { number => $_->{number}, label => $_->{label} } } @action];
    $param->{has_action_items} = @action ? 1 : 0;
    return $param;
}

sub as_json {
    my ($self, $data) = @_;
    require JSON::PP;
    return JSON::PP->new->canonical->pretty->encode($data);
}

# Passing items get one line each; anything else also gets the reason and
# the fix. $opts{all} prints the full block for every item.
sub as_text {
    my ($self, $data, %opts) = @_;
    my $out = '';
    my $v   = $data->{versions};
    $out .= $self->_t('SecurityJoseki [_1] on Movable Type [_2]', $v->{plugin}, $v->{mt}) . "\n"
        if $v->{plugin} || $v->{mt};
    $out .= $self->_t('Overall: [_1]', "$data->{overall} $data->{overall_label}") . "\n";
    $out .= '  ' . join(
        '   ',
        map { "$STATUS_MARK{$_} $data->{status_labels}{$_}: " . ($data->{count}{$_} || 0) } qw(D C A M)
    ) . "\n";

    my $category = '';
    for my $item (@{ $data->{items} }) {
        if ($item->{category_label} ne $category) {
            $category = $item->{category_label};
            $out .= "\n== $category ==\n";
        }
        $out .= "[$STATUS_MARK{ $item->{status} }] #$item->{number} $item->{label}\n";
        $out .= "    $item->{message}\n";
        $out .= "      - $_\n" for @{ $item->{details} };
        next if $item->{status} eq 'A' && !$opts{all};
        $out .= '    ' . $self->_t('Why: [_1]',        $item->{why}) . "\n";
        $out .= '    ' . $self->_t('How to fix: [_1]', $item->{fix}) . "\n";
        my @origin = grep { length } $item->{origin};
        push @origin, "$item->{guide_label} $item->{guide_url}" if $item->{guide_section};
        $out .= '    ' . $self->_t('Origin: [_1]', join(' / ', @origin)) . "\n";
    }
    $out .= "\n$data->{disclaimer}\n";
    return $out;
}

1;
