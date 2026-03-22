package StaticAnalysis::DotWriter;
use strict;
use warnings;
use File::Basename qw(basename dirname);

sub write {
    my ($class, %args) = @_;
    my $root     = $args{root};
    my $tree     = $args{tree};
    my $out_file = $args{out_file};

    my $project_root = dirname($root);

    open my $fh, '>:encoding(UTF-8)', $out_file
        or die "Failed to create $out_file: $!\n";

    print $fh "digraph PerlProject {\n";
    print $fh "    rankdir=TB;\n";
    print $fh "    splines=ortho;\n";
    print $fh "    concentrate=true;\n";
    print $fh "    nodesep=0.6;\n";
    print $fh "    ranksep=1.0;\n";
    print $fh "    newrank=true;\n";
    print $fh "    node [shape=box, fontname=\"Arial\", margin=\"0.10,0.06\"];\n";
    print $fh "    edge [arrowsize=0.7];\n";

    my %done;
    my %edges;
    _emit_dot_edges($fh, $root, \%done, \%edges, $tree);

    print $fh "}\n";
    close $fh;
}

sub _emit_dot_edges {
    my ($fh, $node, $done, $edges, $tree) = @_;
    return if $done->{$node}++;

    my $label = basename($node);
    print $fh qq{    "$node" [label="$label"];\n};

    my $children = $tree->{$node} || [];
    for my $child (@$children) {
        my $child_label = basename($child);
        print $fh qq{    "$child" [label="$child_label"];\n};

        my $edge_key = "$node=>$child";
        if (!$edges->{$edge_key}++) {
            print $fh qq{    "$node" -> "$child";\n};
        }

        _emit_dot_edges($fh, $child, $done, $edges, $tree);
    }
}

1;