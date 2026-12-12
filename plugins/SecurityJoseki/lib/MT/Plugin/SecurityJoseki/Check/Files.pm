package MT::Plugin::SecurityJoseki::Check::Files;

use strict;
use warnings;

use File::Basename ();
use File::Spec;

use MT::Plugin::SecurityJoseki::Result;

my $R = 'MT::Plugin::SecurityJoseki::Result';

# Shipped with Movable Type, so not a stray copy.
my %SHIPPED_CONFIG = map { $_ => 1 } qw(mt-config.cgi mt-config.cgi-original);

# Movable Type's own backup naming: Movable_Type-2026-12-12-10-00-00-Backup...
my $MT_BACKUP = qr/^Movable_Type-\d{4}-\d{2}-\d{2}.*Backup/i;

my @DUMP_PATTERNS = (
    $MT_BACKUP,
    qr/\.(?:sql|dump)(?:\.(?:gz|bz2|xz|zip))?$/i,
    qr/(?:backup|bak|export|dump).*\.(?:zip|tar|tgz|tar\.gz|tar\.bz2|7z)$/i,
);

my $SCAN_DEPTH   = 2;
my $SCAN_LIMIT   = 20000;
my $SHOW_AT_MOST = 20;

# 33: copies of mt-config.cgi left in the MT directory
sub config_backups {
    my ($ctx) = @_;
    my %skip = %SHIPPED_CONFIG;
    if (my $file = $ctx->config_file) {
        $skip{ File::Basename::basename($file) } = 1;
    }
    my @copies = sort grep { /^[.#]?mt-config/i && !$skip{$_} } $ctx->list_dir($ctx->mt_dir);
    return $R->action('[_1] copy(ies) of the configuration file found in the MT directory.',
        scalar @copies, \@copies)
        if @copies;
    return $R->ok('No copy of the configuration file was found in the MT directory.');
}

# 59: backup / export files left where the web server or other users can reach
sub leftover_dumps {
    my ($ctx) = @_;
    my (@found, $truncated);

    for my $dir ($ctx->site_paths) {
        next unless -d $dir;
        my ($files, $cut) = $ctx->scan_files($dir, $SCAN_DEPTH, $SCAN_LIMIT);
        $truncated ||= $cut;
        for my $file (@$files) {
            my $name = File::Basename::basename($file);
            push @found, File::Spec->catfile($dir, $file) if grep { $name =~ $_ } @DUMP_PATTERNS;
        }
    }

    # The temp directory is shared with other software, so only files MT
    # itself would have written are reported there.
    my $temp = $ctx->temp_dir;
    if (defined $temp && -d $temp) {
        push @found, map { File::Spec->catfile($temp, $_) } grep { $_ =~ $MT_BACKUP } $ctx->list_dir($temp);
    }

    if (@found) {
        my @shown = sort @found;
        splice @shown, $SHOW_AT_MOST if @shown > $SHOW_AT_MOST;
        return $R->action('[_1] backup or export file(s) found in a published or temporary directory.',
            scalar @found, \@shown);
    }
    return $R->manual('The scan stopped after [_1] entries without finding a backup or export file.', $SCAN_LIMIT)
        if $truncated;
    return $R->ok('No backup or export file was found in the published or temporary directories.');
}

# 66: directives MT does not recognize. MT::ConfigMgr stores them without a
# word, so a misspelled RestrictedPSGIApp simply never takes effect.
sub unknown_directives {
    my ($ctx) = @_;
    my @directives = $ctx->config_file_directives
        or return $R->manual('The configuration file could not be read.');
    my $known   = $ctx->known_directives;
    my @unknown = grep { !$known->{ lc $_->{name} } } @directives;
    return $R->action(
        '[_1] directive(s) in the configuration file are not recognized.',
        scalar @unknown,
        [map { ['[_1] (line [_2])', $_->{name}, $_->{line}] } @unknown]
    ) if @unknown;
    return $R->ok('All [_1] directive(s) in the configuration file are recognized.', scalar @directives);
}

1;
