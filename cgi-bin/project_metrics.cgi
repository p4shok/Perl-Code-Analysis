#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use open ':std', ':encoding(UTF-8)';

use CGI qw(:standard escapeHTML);
use File::Temp qw(tempdir);
use File::Spec;
use File::Path qw(make_path);
use Cwd qw(abs_path getcwd);
use MIME::Base64 qw(encode_base64);
use File::Basename qw(basename dirname);
use lib '/var/www/lib';

use StaticAnalysis::ProjectAnalyzer;
use StaticAnalysis::ReportWriter;
use StaticAnalysis::DotWriter;

my $cgi = CGI->new;
print $cgi->header(-type => 'text/html', -charset => 'UTF-8');

my $method = request_method() || 'GET';
if ($method ne 'POST') {
    print_page(_form_html());
    exit;
}

my $upload_fh = $cgi->upload('main_file');
unless ($upload_fh) {
    print_page(_error_html("Perl file was not uploaded."));
    exit;
}

my $original_name = scalar($cgi->param('main_file')) || 'input.pl';
$original_name =~ s{.*[\\/]}{}g;

unless ($original_name =~ /\.p[lm]$/i) {
    print_page(_error_html("Upload a Perl source file with extension .pl or .pm."));
    exit;
}

my $workdir     = tempdir(CLEANUP => 1);
my $project_dir = File::Spec->catdir($workdir, 'project');
my $output_dir  = File::Spec->catdir($workdir, 'output');

make_path($project_dir, $output_dir);

my $saved_file = File::Spec->catfile($project_dir, $original_name);
unless (_save_upload($upload_fh, $saved_file)) {
    print_page(_error_html("Failed to save uploaded file."));
    exit;
}

my $main_abs = abs_path($saved_file);
unless (defined $main_abs && -f $main_abs) {
    print_page(_error_html("Failed to resolve uploaded file path."));
    exit;
}

my $old_cwd = getcwd();
chdir $project_dir or do {
    print_page(_error_html("Failed to switch to working directory."));
    exit;
};

unshift @INC, $project_dir;
my $local_lib = File::Spec->catdir($project_dir, 'lib');
unshift @INC, $local_lib if -d $local_lib;

my $report_file = File::Spec->catfile($output_dir, 'report.txt');
my $dot_file    = File::Spec->catfile($output_dir, 'modules_tree.dot');
my $png_file    = File::Spec->catfile($output_dir, 'modules_tree.png');

my $analyzer = StaticAnalysis::ProjectAnalyzer->new();
eval {
    $analyzer->analyze($main_abs);

    StaticAnalysis::ReportWriter->write(
        root            => $main_abs,
        metrics_by_file => $analyzer->metrics_by_file,
        tree            => $analyzer->tree,
        out_file        => $report_file,
    );

    StaticAnalysis::DotWriter->write(
        root     => $main_abs,
        tree     => $analyzer->tree,
        out_file => $dot_file,
    );

    system('dot', '-Tpng', $dot_file, '-o', $png_file) == 0
        or die "Graphviz failed to render PNG.";
};
my $err = $@;

chdir $old_cwd;

if ($err) {
    print_page(_error_html("Analysis failed: " . $err));
    exit;
}

my $report_text = _read_text($report_file);
my $dot_text    = _read_text($dot_file);
my $png_base64  = _read_binary_base64($png_file);

my @files = sort keys %{ $analyzer->metrics_by_file };
my $files_list = join "", map { "<li>" . escapeHTML($_) . "</li>" } @files;

my $body = <<"HTML";
<section class="hero">
  <div class="hero__content">
    <h1>Perl Static Analysis</h1>
    <p class="lead">Upload the main Perl file and get a dependency tree, Halstead metrics, and McCabe cyclomatic complexity in one page.</p>
  </div>
</section>

<section class="panel">
  <h2>Analysis completed</h2>
  <p><strong>Main file:</strong> @{[ escapeHTML($original_name) ]}</p>
  <p><strong>Files analyzed:</strong> @{[ scalar @files ]}</p>
  <p class="muted">Note: when only one file is uploaded, the analyzer can fully inspect that file and any dependencies it can resolve in the current environment.</p>
</section>

<section class="panel">
  <h2>Analyzed files</h2>
  <ul>$files_list</ul>
</section>

<section class="panel">
  <h2>Dependency tree image</h2>
  <img alt="Dependency tree" src="data:image/png;base64,$png_base64" />
</section>

<section class="panel">
  <h2>Report</h2>
  <pre>@{[ escapeHTML($report_text) ]}</pre>
</section>

<section class="panel">
  <h2>DOT source</h2>
  <pre>@{[ escapeHTML($dot_text) ]}</pre>
</section>

<p><a class="button" href="/index.html">Run another analysis</a></p>
HTML

print_page($body);

sub _save_upload {
    my ($fh, $target) = @_;
    open my $out, '>:raw', $target or return 0;
    while (my $bytes = read($fh, my $buffer, 8192)) {
        print {$out} $buffer;
    }
    close $out;
    return 1;
}

sub _read_text {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path or die "Failed to open $path";
    local $/;
    my $text = <$fh>;
    close $fh;
    $text =~ s/^\x{FEFF}//;
    return $text;
}

sub _read_binary_base64 {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "Failed to open $path";
    local $/;
    my $bin = <$fh>;
    close $fh;
    return encode_base64($bin, '');
}

sub _form_html {
    return <<'HTML';
<section class="hero">
  <div class="hero__content">
    <span class="badge">CGI + Docker</span>
    <h1>Perl Static Analysis</h1>
    <p class="lead">A web interface for static analysis of Perl programs. Upload the main Perl file and receive a dependency tree, Halstead metrics, and McCabe cyclomatic complexity.</p>
  </div>
</section>

<section class="panel">
  <h2>Start analysis</h2>
  <form action="/cgi-bin/project_metrics.cgi" method="post" enctype="multipart/form-data">
    <label for="main_file">Main Perl file</label>
    <input id="main_file" name="main_file" type="file" accept=".pl,.pm" required />
    <p class="muted">Choose the main <code>.pl</code> file of your Perl program. No manual path entry is required.</p>
    <button type="submit">Analyze file</button>
  </form>
</section>

<section class="panel">
  <h2>What you get</h2>
  <ul class="features">
    <li>Halstead metrics for analyzed Perl source files</li>
    <li>McCabe cyclomatic complexity</li>
    <li>Dependency tree as Graphviz PNG</li>
    <li>Text report and DOT source in the browser</li>
  </ul>
</section>
HTML
}

sub _error_html {
    my ($message) = @_;
    my $escaped = escapeHTML($message);
    return qq{
<section class="hero">
  <div class="hero__content">
    <h1>Perl Static Analysis</h1>
    <p class="lead">The request could not be completed.</p>
  </div>
</section>
<section class="panel">
  <p class="error">$escaped</p>
  <p><a class="button" href="/index.html">Back to home</a></p>
</section>
};
}

sub print_page {
    my ($body) = @_;
    print <<"HTML";
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Perl Static Analysis</title>
  <style>
    :root {
      --bg: #f5f7fb;
      --panel: #ffffff;
      --text: #1f2937;
      --muted: #6b7280;
      --primary: #2563eb;
      --border: #dbe3ef;
      --code: #0f172a;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: Arial, sans-serif;
      background: linear-gradient(180deg, #eef4ff 0%, var(--bg) 220px);
      color: var(--text);
    }
    .page {
      max-width: 1040px;
      margin: 0 auto;
      padding: 24px;
    }
    .hero {
      padding: 48px 0 18px;
    }
    .hero__content {
      background: linear-gradient(135deg, #1d4ed8, #2563eb 60%, #3b82f6);
      color: #fff;
      border-radius: 20px;
      padding: 32px;
      box-shadow: 0 18px 40px rgba(37, 99, 235, 0.20);
    }
    .badge {
      display: inline-block;
      margin-bottom: 12px;
      padding: 6px 10px;
      border-radius: 999px;
      background: rgba(255,255,255,0.15);
      font-size: 12px;
      font-weight: bold;
      letter-spacing: 0.04em;
      text-transform: uppercase;
    }
    h1, h2 { margin-top: 0; }
    h1 { margin-bottom: 10px; font-size: 40px; }
    .lead {
      margin: 0;
      max-width: 760px;
      font-size: 18px;
      line-height: 1.6;
    }
    .panel {
      background: var(--panel);
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 24px;
      margin-bottom: 20px;
      box-shadow: 0 6px 24px rgba(15, 23, 42, 0.05);
    }
    label {
      display: block;
      font-weight: bold;
      margin: 10px 0 8px;
    }
    input[type="file"] {
      width: 100%;
      padding: 12px;
      border: 1px solid #b9c7da;
      border-radius: 10px;
      background: #fff;
    }
    .button, button {
      display: inline-block;
      margin-top: 16px;
      padding: 12px 18px;
      border: none;
      border-radius: 10px;
      background: var(--primary);
      color: #fff;
      text-decoration: none;
      font-weight: bold;
      cursor: pointer;
    }
    .muted {
      color: var(--muted);
    }
    .features {
      margin: 0;
      padding-left: 20px;
      line-height: 1.8;
    }
    pre {
      white-space: pre-wrap;
      word-break: break-word;
      overflow-x: auto;
      background: var(--code);
      color: #e5edf7;
      padding: 16px;
      border-radius: 12px;
    }
    img {
      max-width: 100%;
      height: auto;
      border: 1px solid var(--border);
      border-radius: 12px;
      background: #fff;
    }
    code {
      background: #eef2ff;
      color: #1e3a8a;
      padding: 2px 6px;
      border-radius: 6px;
    }
    .error {
      color: #b91c1c;
      font-weight: bold;
    }
  </style>
</head>
<body>
  <main class="page">
    $body
  </main>
</body>
</html>
HTML
}
