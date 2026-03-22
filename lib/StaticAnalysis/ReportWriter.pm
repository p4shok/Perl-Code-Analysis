package StaticAnalysis::ReportWriter;
use strict;
use warnings;
use utf8;
use File::Basename qw(basename);

sub write {
    my ($class, %args) = @_;
    my $root            = $args{root};
    my $metrics_by_file = $args{metrics_by_file};
    my $tree            = $args{tree};
    my $out_file        = $args{out_file};

    open my $fh, '>:raw', $out_file
        or die "Failed to create $out_file: $!\n";
    binmode($fh, ':encoding(UTF-8)');
    print $fh "\x{FEFF}";

    print $fh "METRIC ANALYSIS REPORT FOR PERL PROJECT\n";
    print $fh "=======================================\n\n";
    print $fh "Main file: $root\n\n";

    print $fh "1. FILE HIERARCHY TREE\n";
    print $fh "----------------------\n";
    print $fh _build_ascii_tree($root, "", {}, $tree);
    print $fh "\n";

    print $fh "2. METRICS BY FILE\n";
    print $fh "------------------\n\n";

    my @files = sort keys %{$metrics_by_file};
    for my $file (@files) {
        my $m = $metrics_by_file->{$file};

        print $fh "File: $file\n";
        print $fh "  Unique operators (n1): $m->{operators_unique}\n";
        print $fh "  Unique operands  (n2): $m->{operands_unique}\n";
        print $fh "  Total operators  (N1): $m->{operators_total}\n";
        print $fh "  Total operands   (N2): $m->{operands_total}\n";
        print $fh "  Vocabulary        (n): $m->{vocabulary}\n";
        print $fh "  Program length    (N): $m->{length}\n";
        print $fh sprintf("  Halstead volume   (V): %.3f\n", $m->{volume});
        print $fh sprintf("  Halstead difficulty(D): %.3f\n", $m->{difficulty});
        print $fh sprintf("  Halstead effort   (E): %.3f\n", $m->{effort});
        print $fh "  McCabe complexity (M): $m->{mccabe}\n";
        print $fh "\n";
    }

    my $sum = _summarize_project($metrics_by_file);
    print $fh "3. PROJECT SUMMARY\n";
    print $fh "------------------\n";
    print $fh "File count: $sum->{files}\n";
    print $fh "Total program length: $sum->{length}\n";
    print $fh sprintf("Total Halstead volume: %.3f\n", $sum->{volume});
    print $fh sprintf("Total Halstead effort: %.3f\n", $sum->{effort});
    print $fh "Total McCabe complexity: $sum->{mccabe}\n";

    close $fh;
}

sub _summarize_project {
    my ($metrics_by_file) = @_;
    my %sum = (
        files  => scalar(keys %{$metrics_by_file}),
        length => 0,
        volume => 0,
        effort => 0,
        mccabe => 0,
    );

    for my $file (keys %{$metrics_by_file}) {
        my $m = $metrics_by_file->{$file};
        $sum{length} += $m->{length};
        $sum{volume} += $m->{volume};
        $sum{effort} += $m->{effort};
        $sum{mccabe} += $m->{mccabe};
    }

    return \%sum;
}

sub _build_ascii_tree {
    my ($node, $prefix, $seen, $tree) = @_;
    return "" if $seen->{$node}++;

    my $out = basename($node) . "\n";
    my $children = $tree->{$node} || [];
    my $count = scalar @$children;

    for my $i (0 .. $count - 1) {
        my $child = $children->[$i];
        my $is_last = ($i == $count - 1);
        my $branch = $is_last ? "└── " : "├── ";
        my $next_prefix = $prefix . ($is_last ? "    " : "│   ");

        $out .= $prefix . $branch . basename($child) . "\n";

        if (!$seen->{$child}) {
            my $grand = $tree->{$child} || [];
            if (@$grand) {
                $out .= _build_ascii_tree_children($child, $next_prefix, $seen, $tree);
            }
        }
    }

    return $out;
}

sub _build_ascii_tree_children {
    my ($node, $prefix, $seen, $tree) = @_;
    return "" if $seen->{$node}++;

    my $out = "";
    my $children = $tree->{$node} || [];
    my $count = scalar @$children;

    for my $i (0 .. $count - 1) {
        my $child = $children->[$i];
        my $is_last = ($i == $count - 1);
        my $branch = $is_last ? "└── " : "├── ";
        my $next_prefix = $prefix . ($is_last ? "    " : "│   ");

        $out .= $prefix . $branch . basename($child) . "\n";

        if (!$seen->{$child}) {
            my $grand = $tree->{$child} || [];
            if (@$grand) {
                $out .= _build_ascii_tree_children($child, $next_prefix, $seen, $tree);
            }
        }
    }

    return $out;
}

1;
