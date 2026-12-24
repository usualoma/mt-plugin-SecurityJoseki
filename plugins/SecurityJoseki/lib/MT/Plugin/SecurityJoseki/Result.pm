package MT::Plugin::SecurityJoseki::Result;

use strict;
use warnings;

# A: no problem found / C: keep an eye on it / D: action required /
# M: the plugin cannot see it, so a human has to check.
use constant {
    OK     => 'A',
    WATCH  => 'C',
    ACTION => 'D',
    MANUAL => 'M',
};

my %SEVERITY = (OK() => 0, WATCH() => 1, ACTION() => 2);

sub new {
    my ($class, %args) = @_;
    return bless {
        status  => $args{status},
        message => $args{message} || [],
        details => $args{details} || [],
    }, $class;
}

# Messages are kept as [phrase, @args] and translated only when shown, so
# checks stay free of MT and can be tested with a mock context.
sub _build {
    my ($class, $status, $phrase, @rest) = @_;
    my $details = ref $rest[-1] eq 'ARRAY' ? pop @rest : [];
    return $class->new(status => $status, message => [$phrase, @rest], details => $details);
}

# A message argument that is itself a phrase, such as "autumn 2027". It is
# blessed so that _build does not take it for a list of details.
sub phrase {
    my ($class, @phrase) = @_;
    return bless [@phrase], "${class}::Phrase";
}

sub ok     { shift->_build(OK,     @_) }
sub watch  { shift->_build(WATCH,  @_) }
sub action { shift->_build(ACTION, @_) }
sub manual { shift->_build(MANUAL, @_) }

sub status  { $_[0]{status} }
sub message { $_[0]{message} }
sub details { $_[0]{details} }

sub severity {
    my ($class, $status) = @_;
    return $SEVERITY{$status};
}

# A check never reports worse than its item's ceiling. MANUAL is not on the
# A/C/D scale and passes through unchanged.
sub capped {
    my ($self, $max) = @_;
    return $self unless defined $max && defined $SEVERITY{$max};
    my $severity = $SEVERITY{ $self->{status} };
    return $self unless defined $severity && $severity > $SEVERITY{$max};
    return ref($self)->new(%$self, status => $max);
}

1;
