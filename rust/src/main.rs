mod animate;
mod clip_sync;
mod fastfetch;
mod state_clean;
mod syscheck;
mod terraria;
mod theme_sync;
mod toml_fix;
mod update;
mod util;
mod voice;
mod wallfx;

use std::env;
use std::path::Path;
use std::process::ExitCode;

fn print_help() {
    println!(
        "\
⚔ furry-rice-rs v4.0 — native Rust backend for Terraria / Furry Rice

Subcommands (also works via symlink/argv[0] multicall):
  terraria <doctor|verify|boss ...>  Terraria v4.0 validator, auto-fixer & boss control
  theme-sync                         Native Rust wallpaper/palette sync (replaces Python hook)
  toml-fix [--check] [files...]      Validate & deduplicate TOML table headers atomically
  update [flags...]                  Updater (releases, channels, 3-way merge, rollback, --all)
  voice [setup]                      Offline Russian voice dictation daemon (PipeWire + QML bubble)
  clip-sync                          Wayland <-> Sober sandbox bidirectional clipboard sync
  wallfx <preview|static|live> ...   Wallpaper & effects FFmpeg renderer
  animate [--force] [--quiet] [--only NAME]
                                     Batch live-wallpaper animator
  state-clean [--all] [--keep-theme] [--keep-widgets] [tables...]
                                     Clean Noctalia GUI overrides from settings.toml
  fastfetch-ansi-logo [img] [out]    2x3 sextant / 2x2 quadrant ANSI wallpaper renderer
  fastfetch-photo [img]              708x600 rounded-fade PNG renderer for Kitty fastfetch
  system-check [--quick] [--json] [--notify]
                                     Native system & Terraria v4.0 health diagnostics"
    );
}

fn main() -> ExitCode {
    let args: Vec<String> = env::args().collect();
    let prog = args
        .first()
        .and_then(|s| Path::new(s).file_name())
        .and_then(|s| s.to_str())
        .unwrap_or("furry-rice-rs");

    // Multicall dispatch when invoked via symlink name
    let (cmd, rest): (&str, &[String]) = match prog {
        "furry-rice-update" => ("update", &args[1..]),
        "furry-rice-voice" => ("voice", &args[1..]),
        "clip-sync" => ("clip-sync", &args[1..]),
        "furry-rice-wallfx" => ("wallfx", &args[1..]),
        "furry-rice-animate" => ("animate", &args[1..]),
        "furry-rice-state-clean" => ("state-clean", &args[1..]),
        "fastfetch-ansi-logo" => ("fastfetch-ansi-logo", &args[1..]),
        "fastfetch-photo" => ("fastfetch-photo", &args[1..]),
        "system-check" => ("system-check", &args[1..]),
        "noctalia-fastfetch-sync" => ("theme-sync", &args[1..]),
        "terraria-doctor" => ("terraria", &args[1..]),
        _ => {
            if args.len() < 2 {
                print_help();
                return ExitCode::SUCCESS;
            }
            (args[1].as_str(), &args[2..])
        }
    };

    let code = match cmd {
        "terraria" => terraria::run(rest),
        "theme-sync" => theme_sync::run(rest),
        "toml-fix" => toml_fix::run(rest),
        "update" => update::run(rest),
        "voice" => voice::run(rest),
        "clip-sync" => clip_sync::run(rest),
        "wallfx" => wallfx::run(rest),
        "animate" => animate::run(rest),
        "state-clean" => state_clean::run(rest),
        "fastfetch-ansi-logo" => fastfetch::run_ansi(rest),
        "fastfetch-photo" => fastfetch::run_photo(rest),
        "system-check" => syscheck::run(rest),
        "-h" | "--help" | "help" => {
            print_help();
            0
        }
        other => {
            eprintln!("furry-rice-rs: unknown subcommand '{other}'");
            print_help();
            2
        }
    };

    ExitCode::from(code.clamp(0, 255) as u8)
}
