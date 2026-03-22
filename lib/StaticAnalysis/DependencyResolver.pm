package StaticAnalysis::DependencyResolver;
use strict;
use warnings;

use File::Spec;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

sub find_dependencies {
    my ($content, $current_file) = @_;
    my %deps;

    my $dir = dirname($current_file);

    while ($content =~ /^\s*use\s+([A-Za-z_]\w*(?:::\w+)*)/mg) {
        my $module = $1;
        next if _is_core_pragma($module);
        my $path = _module_to_path($module, $dir);
        $deps{$path} = 1 if defined $path;
    }

    while ($content =~ /^\s*require\s+([A-Za-z_]\w*(?:::\w+)*)\s*;/mg) {
        my $module = $1;
        my $path = _module_to_path($module, $dir);
        $deps{$path} = 1 if defined $path;
    }

    while ($content =~ /^\s*require\s+["']([^"']+)["']\s*;/mg) {
        my $rel = $1;
        my $path = _resolve_relative_or_inc($rel, $dir);
        $deps{$path} = 1 if defined $path;
    }

    while ($content =~ /^\s*do\s+["']([^"']+)["']\s*;/mg) {
        my $rel = $1;
        my $path = _resolve_relative_or_inc($rel, $dir);
        $deps{$path} = 1 if defined $path;
    }

    return sort keys %deps;
}

sub _is_core_pragma {
    my ($module) = @_;
    return 1 if $module =~ /^(strict|warnings|utf8|feature|constant|lib|base|parent|vars|integer|bytes|open|mro|overload)$/;
    return 0;
}

sub _module_to_path {
    my ($module, $base_dir) = @_;
    my $rel = $module;
    $rel =~ s!::!/!g;
    $rel .= '.pm';
    return _resolve_relative_or_inc($rel, $base_dir);
}

sub _resolve_relative_or_inc {
    my ($rel, $base_dir) = @_;

    my @candidates = (
        File::Spec->catfile($base_dir, $rel),
        map { File::Spec->catfile($_, $rel) } @INC,
    );

    for my $path (@candidates) {
        my $abs = abs_path($path);
        return $abs if defined $abs && -f $abs;
    }

    return undef;
}

1;
