#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';
use lib 'lib';

use StaticAnalysis::App;

my $main_file = shift @ARGV
    or die "Usage: perl project_metrics.pl <main_file.pl>\n";

StaticAnalysis::App->run($main_file);
