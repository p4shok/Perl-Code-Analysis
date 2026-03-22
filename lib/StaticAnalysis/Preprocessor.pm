package StaticAnalysis::Preprocessor;
use strict;
use warnings;

sub preprocess {
    my ($code) = @_;

    $code =~ s/^=\w+.*?^=cut\s*//msg;
    $code =~ s/#.*$//mg;
    $code =~ s/'(?:\\.|[^'])*'/ __STR__ /gs;
    $code =~ s/"(?:\\.|[^"])*"/ __STR__ /gs;
    $code =~ s{q[qwxr]?\s*([/\{\[\(<|!#~%]).*?\1}{ __STR__ }gsx;

    return $code;
}

1;
