#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';
use lib 'lib';

use StaticAnalysis::App;

binmode(STDOUT, ':encoding(UTF-8)');
binmode(STDERR, ':encoding(UTF-8)');

my $main_file = shift @ARGV
    or die "Использование: perl project_metrics.pl <главный_файл.pl>\n";

StaticAnalysis::App->run($main_file);
