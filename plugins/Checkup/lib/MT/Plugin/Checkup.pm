package MT::Plugin::Checkup;

use strict;
use warnings;

sub plugin { MT->component('Checkup') }
sub translate { plugin()->translate(@_) }

1;
