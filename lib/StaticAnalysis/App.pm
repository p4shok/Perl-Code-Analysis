package StaticAnalysis::App;
use strict;
use warnings;
use utf8;

use Cwd qw(abs_path);
use StaticAnalysis::ProjectAnalyzer;
use StaticAnalysis::ReportWriter;
use StaticAnalysis::DotWriter;

sub run {
    my ($class, $main_file) = @_;

    $main_file = abs_path($main_file)
        or die "Failed to resolve absolute path: $main_file\n";

    -f $main_file
        or die "File not found: $main_file\n";

    my $analyzer = StaticAnalysis::ProjectAnalyzer->new();
    $analyzer->analyze($main_file);

    StaticAnalysis::ReportWriter->write(
        root            => $main_file,
        metrics_by_file => $analyzer->metrics_by_file,
        tree            => $analyzer->tree,
        out_file        => 'report.txt',
    );

    StaticAnalysis::DotWriter->write(
        root     => $main_file,
        tree     => $analyzer->tree,
        out_file => 'modules_tree.dot',
    );

    print "Done.\n";
    print "Generated files:\n";
    print "  report.txt\n";
    print "  modules_tree.dot\n";
}

1;
