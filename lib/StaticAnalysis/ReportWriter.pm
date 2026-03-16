package StaticAnalysis::ReportWriter;
use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';

use File::Basename qw(basename);

sub write {
    my ($class, %args) = @_;

    my $root            = $args{root};
    my $metrics_by_file = $args{metrics_by_file};
    my $tree            = $args{tree};
    my $out_file        = $args{out_file} || 'report.txt';

    open my $fh, '>:encoding(UTF-8)', $out_file
        or die "Не удалось создать $out_file: $!\n";

    print $fh "\x{FEFF}";

    print $fh "ОТЧЁТ ПО МЕТРИЧЕСКОМУ АНАЛИЗУ PERL-ПРОЕКТА\n";
    print $fh "=========================================\n\n";
    print $fh "Главный файл: $root\n\n";

    print $fh "1. ДЕРЕВО ИЕРАРХИИ ФАЙЛОВ\n";
    print $fh "-------------------------\n";
    print $fh _build_ascii_tree($root, '', {}, $tree);
    print $fh "\n";

    print $fh "2. МЕТРИКИ ПО ФАЙЛАМ\n";
    print $fh "--------------------\n\n";

    my @files = sort keys %{$metrics_by_file};
    for my $file (@files) {
        my $m = $metrics_by_file->{$file};

        print $fh "Файл: $file\n";
        print $fh "  Уникальные операторы (n1): $m->{operators_unique}\n";
        print $fh "  Уникальные операнды  (n2): $m->{operands_unique}\n";
        print $fh "  Всего операторов     (N1): $m->{operators_total}\n";
        print $fh "  Всего операндов      (N2): $m->{operands_total}\n";
        print $fh "  Словарь программы     (n): $m->{vocabulary}\n";
        print $fh "  Длина программы       (N): $m->{length}\n";
        print $fh sprintf("  Объём Холстеда         (V): %.3f\n", $m->{volume});
        print $fh sprintf("  Трудность Холстеда     (D): %.3f\n", $m->{difficulty});
        print $fh sprintf("  Усилие Холстеда        (E): %.3f\n", $m->{effort});
        print $fh "  Сложность МакКейба     (M): $m->{mccabe}\n";
        print $fh "\n";
    }

    my $sum = _summarize_project($metrics_by_file);
    print $fh "3. СУММАРНЫЕ ПОКАЗАТЕЛИ ПРОЕКТА\n";
    print $fh "-------------------------------\n";
    print $fh "Количество файлов: $sum->{files}\n";
    print $fh "Суммарная длина программы: $sum->{length}\n";
    print $fh sprintf("Суммарный объём Холстеда: %.3f\n", $sum->{volume});
    print $fh sprintf("Суммарное усилие Холстеда: %.3f\n", $sum->{effort});
    print $fh "Суммарная сложность МакКейба: $sum->{mccabe}\n";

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
    return '' if $seen->{$node}++;

    my $out = basename($node) . "\n";
    my $children = $tree->{$node} || [];
    my $count = scalar @{$children};

    for my $i (0 .. $count - 1) {
        my $child = $children->[$i];
        my $is_last = ($i == $count - 1);
        my $branch = $is_last ? '└── ' : '├── ';
        my $next_prefix = $prefix . ($is_last ? '    ' : '│   ');

        $out .= $prefix . $branch . basename($child) . "\n";

        if (!$seen->{$child}) {
            my $grand = $tree->{$child} || [];
            if (@{$grand}) {
                my $sub = _build_ascii_tree_children($child, $next_prefix, $seen, $tree);
                $out .= $sub if length $sub;
            }
        }
    }

    return $out;
}

sub _build_ascii_tree_children {
    my ($node, $prefix, $seen, $tree) = @_;
    return '' if $seen->{$node}++;

    my $out = '';
    my $children = $tree->{$node} || [];
    my $count = scalar @{$children};

    for my $i (0 .. $count - 1) {
        my $child = $children->[$i];
        my $is_last = ($i == $count - 1);
        my $branch = $is_last ? '└── ' : '├── ';
        my $next_prefix = $prefix . ($is_last ? '    ' : '│   ');

        $out .= $prefix . $branch . basename($child) . "\n";
        if (!$seen->{$child}) {
            my $grand = $tree->{$child} || [];
            if (@{$grand}) {
                $out .= _build_ascii_tree_children($child, $next_prefix, $seen, $tree);
            }
        }
    }

    return $out;
}

1;
