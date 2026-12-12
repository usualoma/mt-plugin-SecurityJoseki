package MT::Plugin::SecurityJoseki::Runner;

use strict;
use warnings;

use MT::Plugin::SecurityJoseki::Result;

sub new {
    my ($class, %args) = @_;
    return bless {
        context => $args{context},
        checks  => $args{checks} || [],
    }, $class;
}

# Item definitions live in the plugin registry (config.yaml: security_joseki_checks)
# so the admin screen, the CLI and the tests all read the same 25 items.
sub registry_checks {
    my ($class) = @_;
    require MT;
    my $plugin = MT->component('SecurityJoseki') or die "SecurityJoseki plugin is not loaded\n";
    my $defs   = $plugin->registry('security_joseki_checks') || {};
    my @checks;
    for my $id (keys %$defs) {
        my $def = $defs->{$id};
        next unless ref $def eq 'HASH';
        push @checks, { %$def, id => $id, plugin => undef };
    }
    return [sort { $a->{number} <=> $b->{number} } @checks];
}

sub run {
    my ($self) = @_;
    my $ctx = $self->{context};
    my (@results, %count);
    $count{$_} = 0 for qw(A C D M);

    for my $check (@{ $self->{checks} }) {
        my $result = eval {
            my $code = $self->_coderef($check->{handler})
                or die "No handler for check '$check->{id}'\n";
            my $r = $code->($ctx, $check);
            die "Check '$check->{id}' did not return a result\n"
                unless ref $r && $r->isa('MT::Plugin::SecurityJoseki::Result');
            $r;
        };
        if (my $err = $@) {
            # A broken check must not take the other 24 down with it, and it
            # must not look like a pass either.
            chomp $err;
            $result = MT::Plugin::SecurityJoseki::Result->manual('This check could not be completed: [_1]', $err);
        }
        $result = $result->capped($check->{max_level});
        $count{ $result->status }++;
        push @results, { check => $check, result => $result };
    }

    my $overall = $count{D} ? 'D' : $count{C} ? 'C' : 'A';
    return {
        overall => $overall,
        count   => \%count,
        results => \@results,
    };
}

sub _coderef {
    my ($self, $handler) = @_;
    return $handler if ref $handler eq 'CODE';
    return unless defined $handler;
    require MT;
    return MT->handler_to_coderef($handler);
}

1;
