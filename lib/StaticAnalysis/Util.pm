package StaticAnalysis::Util;
use strict;
use warnings;
use utf8;
use Exporter 'import';
use Encode qw(decode);

our @EXPORT_OK = qw(read_file log2);

sub read_file {
    my ($file) = @_;

    open my $fh, '<:raw', $file or die "Не удалось открыть $file: $!\n";
    local $/;
    my $raw = <$fh>;
    close $fh;

    my $text;
    eval { $text = decode('UTF-8', $raw, 1) };
    $text = $raw if $@;

    return $text;
}

sub log2 {
    my ($x) = @_;
    return log($x) / log(2);
}

1;
