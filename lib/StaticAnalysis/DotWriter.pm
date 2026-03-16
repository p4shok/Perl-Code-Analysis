package StaticAnalysis::DotWriter;
use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';

use File::Basename qw(basename);

sub write {
    my ($class, %args) = @_;

    my $root     = $args{root};
    my $tree     = $args{tree};
    my $out_file = $args{out_file} || 'modules_tree.dot';

    open my $fh, '>:encoding(UTF-8)', $out_file
        or die "Не удалось создать $out_file: $!\n";

    print $fh "digraph PerlProject {\n";
    print $fh "    rankdir=TB;\n";
    print $fh "    node [shape=box, fontname=\"Arial\"];\n";

    my %done;
    _emit_dot_edges($fh, $root, \%done, $tree);

    print $fh "}\n";
    close $fh;
}

sub _emit_dot_edges {
    my ($fh, $node, $done, $tree) = @_;
    return if $done->{$node}++;

    my $children = $tree->{$node} || [];
    for my $child (@{$children}) {
        my $n1 = basename($node);
        my $n2 = basename($child);
        print $fh qq{    "$n1" -> "$n2";\n};
        _emit_dot_edges($fh, $child, $done, $tree);
    }
}

1;
