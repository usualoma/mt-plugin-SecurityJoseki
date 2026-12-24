package MT::Plugin::SecurityJoseki::Test::Context;

# A context fed from a hash, so checks can be tested without Movable Type.
# File access (file_state, list_dir, scan_files, config_file_directives) is
# the real implementation, pointed at temporary directories.

use strict;
use warnings;

use base 'MT::Plugin::SecurityJoseki::Context';

sub new {
    my ($class, %args) = @_;
    return bless { config => {}, %args }, $class;
}

sub runtime    { $_[0]{runtime} || 'cms' }
sub now        { $_[0]{now}     || 1_800_000_000 }
sub is_windows { $_[0]{windows} ? 1 : 0 }
sub mt_dir     { $_[0]{mt_dir} }
sub mt_version { $_[0]{mt_version} || '9.3.2' }

sub config {
    my ($self, $name) = @_;
    my $value = $self->{config}{$name};
    return ref $value eq 'ARRAY' ? $value->[0] : $value;
}

sub config_list {
    my ($self, $name) = @_;
    my $value = $self->{config}{$name};
    return ref $value eq 'ARRAY' ? @$value : defined $value ? ($value) : ();
}

sub config_file      { $_[0]{config_file} }
sub known_directives { $_[0]{known} || {} }
sub data             { $_[0]{data}{ $_[1] } }
sub is_psgi          { $_[0]{psgi} }

sub is_https {
    my ($self) = @_;
    return $self->{https} if exists $self->{https};
    return $self->SUPER::is_https;
}

sub app_registered          { $_[0]{apps}{ $_[1] }       ? 1 : 0 }
sub app_scripts             { $_[0]{app_scripts} || {} }
sub component_enabled       { my ($self, @names) = @_; (grep { $self->{components}{$_} } @names) ? 1 : 0 }
sub plugin_setting {
    my ($self, $names, $key) = @_;
    my ($settings) = grep {$_} map { $self->{plugin_settings}{$_} } @$names;
    return $settings ? $settings->{$key} : undef;
}
sub site_paths              { @{ $_[0]{site_paths} || [] } }
sub update_check            { $_[0]{update_check} }
sub active_users            { @{ $_[0]{users} || [] } }
sub login_history           { $_[0]{login_history} || { last_login => {}, since => undef } }
sub templates_referencing   { $_[0]{template_refs} || 0 }
sub comment_accepting_sites { $_[0]{comment_sites} }
sub shared_preview_count    { $_[0]{previews} }

1;
