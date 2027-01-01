use strict;
use warnings;
use feature 'say';
use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Path qw(make_path);

# ghtkn agent をログイン時に裏で起動する LaunchAgent を有効化 / 停止する。
#
#   perl bootstrap/ghtkn-agent.pm           # 有効化（登録済みで変更が無ければ何もしない）
#   perl bootstrap/ghtkn-agent.pm uninstall # 停止して plist を削除
#
# agent はロックされた状態で起動する。unlock は config/ghtkn.zsh の関数が必要なときに促す。
# LAUNCHCTL を指定すると launchctl の代わりにそのコマンドを呼ぶ（検証用）。

my $label = 'com.dotfiles.ghtkn-agent';
my $mode  = shift // 'install';
die "Usage: perl $0 [install|uninstall]\n" if $mode !~ /^(?:install|uninstall)$/;

if ($^O ne 'darwin') {
    say '[SKIP] The ghtkn LaunchAgent is available only on macOS';
    exit 0;
}

my $home_dir = $ENV{HOME} or die "HOME is not set\n";
my $script_dir = dirname(abs_path(__FILE__));
my $dotfiles_dir = abs_path($ENV{DOTFILES} // "$script_dir/..")
  or die "Failed to resolve dotfiles directory\n";
my $launchctl = $ENV{LAUNCHCTL} // '/bin/launchctl';
my $domain = "gui/$<";
my $source = "$dotfiles_dir/.config/launchd/$label.plist";
my $target = "$home_dir/Library/LaunchAgents/$label.plist";
my $ghtkn  = "$home_dir/.nix-profile/bin/ghtkn";

sub slurp {
    my ($path) = @_;
    open my $fh, '<', $path or die "Failed to read $path: $!\n";
    local $/;
    my $text = <$fh> // '';
    close $fh;
    return $text;
}

sub loaded {
    return system("$launchctl print $domain/$label >/dev/null 2>&1") == 0;
}

sub bootout {
    return if !loaded();
    system($launchctl, 'bootout', "$domain/$label") == 0
      or die "Failed to stop $label\n";
    # 終了を待たずに bootstrap すると失敗するので、登録が消えるまで待つ。
    for (1 .. 50) {
        if (!loaded()) {
            say "[STOP] $label";
            return;
        }
        select undef, undef, undef, 0.1;
    }
    die "Timed out waiting for $label to stop\n";
}

if ($mode eq 'uninstall') {
    bootout();
    if (-e $target || -l $target) {
        unlink($target) or die "Failed to remove $target: $!\n";
        say "[REMOVE] $target";
    }
    say '[OK] ghtkn agent LaunchAgent disabled';
    exit 0;
}

-x $ghtkn or die "ghtkn is not installed in the Nix profile: $ghtkn\n";

my $plist = slurp($source);
if (loaded()) {
    # 入れ直すとロックされるので、変更が無ければ動いている agent に触らない。
    if (-f $target && slurp($target) eq $plist) {
        say "[SKIP] $label is already enabled";
        exit 0;
    }
    bootout();
} elsif (`"$ghtkn" agent status 2>&1` !~ /not running/) {
    # 二重には起動できない。手動で動かしている agent は勝手に止めない。
    die "Another ghtkn agent is running. Stop it with 'ghtkn agent stop' and retry.\n";
}

make_path(dirname($target), "$home_dir/Library/Logs");
open my $out, '>', $target or die "Failed to write $target: $!\n";
print {$out} $plist;
close $out or die "Failed to write $target: $!\n";
say "[COPY] $target";

system($launchctl, 'bootstrap', $domain, $target) == 0
  or die "Failed to start $label\n";
say '[OK] ghtkn agent starts at login (run ghtkn agent unlock once after each start)';
