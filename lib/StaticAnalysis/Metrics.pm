package StaticAnalysis::Metrics;
use strict;
use warnings;

use StaticAnalysis::Preprocessor;
use StaticAnalysis::Util qw(log2);

my %OPERATOR_WORDS = map { $_ => 1 } qw(
    if elsif else unless while until for foreach given when default
    do eval sub return next last redo goto and or not xor cmp
    lt gt le ge eq ne
    package use require state my our local
);

my @MULTI_CHAR_OPS = qw(
    <<= >>= **= ||= &&= //= += -= *= /= %= .= &= |= ^= x=
    == != <= >= <=> =~ !~ ++ -- && || // -> => ::
    << >> ** ..
);

my @SINGLE_CHAR_OPS = (
    '+', '-', '*', '/', '%', '=', '<', '>', '!', '~',
    '&', '|', '^', '?', ':', '.', ',', ';',
    '(', ')', '[', ']', '{', '}'
);

sub calculate {
    my ($content) = @_;
    my $prepared = StaticAnalysis::Preprocessor::preprocess($content);

    my (%operators, %operands);
    my ($N1, $N2) = (0, 0);

    while ($prepared =~ /\b([A-Za-z_]\w*)\b/g) {
        my $word = $1;
        if ($OPERATOR_WORDS{$word}) {
            $operators{$word}++;
            $N1++;
        }
    }

    my $tmp = $prepared;
    for my $op (sort { length($b) <=> length($a) } @MULTI_CHAR_OPS) {
        my $quoted = quotemeta($op);
        while ($tmp =~ /$quoted/g) {
            $operators{$op}++;
            $N1++;
        }
        $tmp =~ s/$quoted/ /g;
    }

    for my $op (@SINGLE_CHAR_OPS) {
        my $quoted = quotemeta($op);
        while ($tmp =~ /$quoted/g) {
            $operators{$op}++;
            $N1++;
        }
        $tmp =~ s/$quoted/ /g;
    }

    while ($prepared =~ /([\$\@\%][A-Za-z_]\w*)/g) {
        $operands{$1}++;
        $N2++;
    }

    while ($prepared =~ /\b(\d+(?:\.\d+)?)\b/g) {
        $operands{$1}++;
        $N2++;
    }

    while ($prepared =~ /\b(__STR__)\b/g) {
        $operands{$1}++;
        $N2++;
    }

    while ($prepared =~ /\b([A-Za-z_]\w*)\b/g) {
        my $id = $1;
        next if $OPERATOR_WORDS{$id};
        $operands{$id}++;
        $N2++;
    }

    my $n1 = scalar keys %operators;
    my $n2 = scalar keys %operands;
    my $n  = $n1 + $n2;
    my $N  = $N1 + $N2;

    my $volume     = ($n > 0) ? $N * log2($n) : 0;
    my $difficulty = ($n2 > 0) ? ($n1 / 2) * ($N2 / $n2) : 0;
    my $effort     = $difficulty * $volume;
    my $mccabe     = _calculate_mccabe($prepared);

    return {
        operators_unique => $n1,
        operands_unique  => $n2,
        operators_total  => $N1,
        operands_total   => $N2,
        vocabulary       => $n,
        length           => $N,
        volume           => $volume,
        difficulty       => $difficulty,
        effort           => $effort,
        mccabe           => $mccabe,
    };
}

sub _calculate_mccabe {
    my ($code) = @_;
    my $complexity = 1;

    my @patterns = (
        qr/\bif\b/, qr/\belsif\b/, qr/\bunless\b/, qr/\bwhile\b/,
        qr/\buntil\b/, qr/\bfor\b/, qr/\bforeach\b/, qr/\bwhen\b/,
        qr/\bcatch\b/, qr/\band\b/, qr/\bor\b/, qr/\bxor\b/,
        qr/\&\&/, qr/\|\|/, qr/\?/,
    );

    for my $re (@patterns) {
        while ($code =~ /$re/g) {
            $complexity++;
        }
    }

    return $complexity;
}

1;
