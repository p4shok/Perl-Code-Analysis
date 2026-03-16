package StaticAnalysis::ProjectAnalyzer;
use strict;
use warnings;

use StaticAnalysis::DependencyResolver;
use StaticAnalysis::Metrics;
use StaticAnalysis::Util qw(read_file);

sub new {
    my ($class) = @_;
    return bless {
        visited         => {},
        tree            => {},
        metrics_by_file => {},
    }, $class;
}

sub analyze {
    my ($self, $file) = @_;
    return if $self->{visited}{$file}++;

    my $content = read_file($file);

    $self->{metrics_by_file}{$file} = StaticAnalysis::Metrics::calculate($content);

    my @deps = StaticAnalysis::DependencyResolver::find_dependencies($content, $file);
    $self->{tree}{$file} = \@deps;

    for my $dep (@deps) {
        $self->analyze($dep) if -f $dep;
    }
}

sub tree {
    my ($self) = @_;
    return $self->{tree};
}

sub metrics_by_file {
    my ($self) = @_;
    return $self->{metrics_by_file};
}

1;
