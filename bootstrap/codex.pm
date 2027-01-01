use strict;
use warnings;
use feature 'say';

use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Copy qw(copy);
use File::Path qw(make_path);
use File::Temp;
use Time::Piece;

# 共通の Codex 設定を /etc/codex/config.toml に配置する。
#
# ~/.codex/config.toml は Codex 自身が書き込むため管理せず、優先度の低い system 設定に
# 共通部分だけを置く。@HOME@ の置換が必要なので symlink ではなくコピーにする。
# CODEX_SYSTEM_CONFIG を指定すると配置先を変えられる（検証用）。

my $home_dir = $ENV{HOME} or die "HOME is not set\n";

my $script_dir   = dirname(abs_path(__FILE__));
my $dotfiles_dir = abs_path($ENV{DOTFILES} // "$script_dir/..")
  or die "Failed to resolve dotfiles directory\n";

my $src_file  = "$dotfiles_dir/.config/codex/config.toml";
my $dest_file = $ENV{CODEX_SYSTEM_CONFIG} // '/etc/codex/config.toml';
my $dest_dir  = dirname($dest_file);

# TOML の文字列に埋め込むので、エスケープが必要な文字を含む場所は扱わない。
$home_dir !~ /["\\\n]/
  or die "Unsupported characters in HOME: $home_dir\n";

sub slurp {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "Failed to read $path: $!\n";
    local $/;
    my $text = <$fh> // '';
    close $fh;
    return $text;
}

my $content = slurp($src_file);
# 説明コメント内の @HOME@ は残し、設定行だけを置換する。
$content =~ s{^(?!\s*#)(.*)$}{ (my $line = $1) =~ s/\@HOME\@/$home_dir/g; $line }gme;

say "[INFO] SOURCE = $src_file";
say "[INFO] TARGET = $dest_file";

if (!-l $dest_file && -f $dest_file && slurp($dest_file) eq $content) {
    say "[SKIP] $dest_file is up to date";
    exit 0;
}

if (-e $dest_file) {
    my $backup_dir = "$dotfiles_dir/back-up/" . localtime->strftime('%Y%m%d_%H%M%S');
    make_path($backup_dir);
    copy($dest_file, "$backup_dir/codex-config.toml")
      or die "Failed to backup $dest_file: $!\n";
    say "[INFO] Backup : $dest_file -> $backup_dir/codex-config.toml";
}

my $tmp = File::Temp->new;
binmode $tmp;
print {$tmp} $content or die "Failed to write temporary file: $!\n";
close $tmp or die "Failed to write temporary file: $!\n";

# 書き込めない場所（通常の /etc）にだけ sudo を使う。
my $probe = $dest_dir;
$probe = dirname($probe) while !-e $probe;
my @sudo = -w $probe ? () : ('sudo');

system(@sudo, 'mkdir', '-p', $dest_dir) == 0
  or die "Failed to create $dest_dir\n";
system(@sudo, 'install', '-m', '0644', $tmp->filename, $dest_file) == 0
  or die "Failed to install $dest_file\n";

say "[DONE] Installed $dest_file";
