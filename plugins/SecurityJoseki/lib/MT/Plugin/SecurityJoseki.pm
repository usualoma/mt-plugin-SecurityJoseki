package MT::Plugin::SecurityJoseki;

use strict;
use warnings;

sub plugin { MT->component('SecurityJoseki') }
sub translate { plugin()->translate(@_) }

1;
