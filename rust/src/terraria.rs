use crate::{toml_fix, util};
use std::fs;
use std::path::Path;
use std::process::{Command, Stdio};

const BOSS_IDS: &[(&str, &str)] = &[
    ("eoc", "Глаз Ктулху"),
    ("slime", "Король Слизней"),
    ("skeletron", "Скелетрон"),
    ("moonlord", "Лунный Лорд"),
    ("queenbee", "Королева Пчёл"),
    ("empress", "Императрица Света"),
    ("wof", "Стена Плоти"),
];

const REQUIRED_SPRITES: &[&str] = &[
    "tree", "chest", "heart", "heart_gold", "mana_star", "flame_potion",
    "sun", "moon", "terra_blade", "torch", "peace_candle", "fallen_star",
    "harp", "harp_muted", "wrench", "tombstone", "book", "slime_mini",
    "gem_emerald", "gem_ruby", "gem_sapphire", "gem_amber", "gem_amethyst",
    "boss_eoc_1", "boss_eoc_2", "head_eoc",
    "boss_slime_1", "boss_slime_2", "head_slime",
    "boss_skeletron_1", "boss_skeletron_2", "head_skeletron",
    "boss_moonlord_1", "boss_moonlord_2", "head_moonlord",
    "boss_queenbee_1", "boss_queenbee_2", "head_queenbee",
    "boss_empress_1", "boss_empress_2", "head_empress",
    "boss_wof_1", "boss_wof_2", "head_wof",
    "terraria-fastfetch-logo",
];

/// Strip `//` line comments and `/* ... */` block comments from JSONC safely (preserving strings).
pub fn strip_jsonc_comments(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    let bytes = input.as_bytes();
    let mut i = 0;
    let mut in_str = false;
    let mut esc = false;

    while i < bytes.len() {
        let b = bytes[i];
        if in_str {
            out.push(b as char);
            if esc {
                esc = false;
            } else if b == b'\\' {
                esc = true;
            } else if b == b'"' {
                in_str = false;
            }
            i += 1;
            continue;
        }
        if b == b'"' {
            in_str = true;
            out.push('"');
            i += 1;
            continue;
        }
        if b == b'/' && i + 1 < bytes.len() && bytes[i + 1] == b'/' {
            i += 2;
            while i < bytes.len() && bytes[i] != b'\n' {
                i += 1;
            }
            continue;
        }
        if b == b'/' && i + 1 < bytes.len() && bytes[i + 1] == b'*' {
            i += 2;
            while i + 1 < bytes.len() && !(bytes[i] == b'*' && bytes[i + 1] == b'/') {
                if bytes[i] == b'\n' {
                    out.push('\n');
                }
                i += 1;
            }
            i = (i + 2).min(bytes.len());
            continue;
        }
        out.push(b as char);
        i += 1;
    }
    out
}

pub fn validate_jsonc_file(path: &Path) -> Result<(), String> {
    let text = fs::read_to_string(path).map_err(|e| format!("{e}"))?;
    let stripped = strip_jsonc_comments(&text);
    serde_json::from_str::<serde_json::Value>(&stripped)
        .map(|_| ())
        .map_err(|e| format!("JSON parse error: {e}"))
}

pub fn count_valid_sprites() -> (usize, usize) {
    let dir = util::cfg_dir().join("quickshell/furry/assets/terraria");
    let mut ok = 0usize;
    for name in REQUIRED_SPRITES {
        let p = dir.join(format!("{name}.png"));
        if p.is_file() && image::image_dimensions(&p).is_ok() {
            ok += 1;
        }
    }
    (ok, REQUIRED_SPRITES.len())
}

pub fn check_pixel_fonts() -> Vec<&'static str> {
    let required = ["Pixelify Sans", "Press Start 2P", "Terminess Nerd Font"];
    let families = util::cmd_stdout("fc-list", &[":", "family"]).unwrap_or_default();
    required
        .into_iter()
        .filter(|f| !families.lines().any(|l| l.contains(f)))
        .collect()
}

fn run_doctor(repair: bool) -> i32 {
    let cfg = util::cfg_dir();
    let st = util::state_dir();
    let cache = util::cache_dir();

    let mut ok_n = 0usize;
    let mut fixed_n = 0usize;
    let mut err_n = 0usize;

    // 1. TOML integrity & auto-deduplication
    let tomls = [
        cfg.join("noctalia/config.toml"),
        cfg.join("noctalia/desktop-widgets.toml"),
        cfg.join("noctalia/owner-settings.toml"),
        cfg.join("noctalia/zz-qml-shell.toml"),
        cfg.join("alacritty/alacritty.toml"),
        st.join("noctalia/settings.toml"),
    ];
    let mut reload_noctalia = false;
    for p in &tomls {
        if !p.is_file() {
            continue;
        }
        match toml_fix::repair_file(p, !repair) {
            Ok(rep) => {
                if !rep.syntax_errors.is_empty() {
                    err_n += 1;
                    eprintln!("[ERR ] TOML {}: {}", p.display(), rep.syntax_errors.join("; "));
                } else if rep.fixed {
                    fixed_n += 1;
                    ok_n += 1;
                    if p.starts_with(cfg.join("noctalia")) {
                        reload_noctalia = true;
                    }
                    println!("[FIX ] TOML {}: устранены дубликаты таблиц ({})", p.display(), rep.duplicates.len());
                } else if !rep.duplicates.is_empty() {
                    err_n += 1;
                    eprintln!("[ERR ] TOML {}: {}", p.display(), rep.duplicates.join("; "));
                } else {
                    ok_n += 1;
                    println!("[OK  ] TOML {}", p.display());
                }
            }
            Err(e) => {
                err_n += 1;
                eprintln!("[ERR ] TOML {e}");
            }
        }
    }

    // 2. JSON / JSONC validation
    let jsons = [
        cfg.join("fastfetch/config.jsonc"),
        cfg.join("waybar/config.jsonc"),
        cfg.join("furry-rice/desktop-widgets.json"),
        cache.join("furry-rice/qml-colors.json"),
    ];
    for p in &jsons {
        if !p.is_file() {
            continue;
        }
        match validate_jsonc_file(p) {
            Ok(()) => {
                ok_n += 1;
                println!("[OK  ] JSON {}", p.display());
            }
            Err(e) => {
                err_n += 1;
                eprintln!("[ERR ] JSON {}: {e}", p.display());
            }
        }
    }

    // 3. Niri validation
    if util::cmd_ok("niri", &["validate"]) {
        ok_n += 1;
        println!("[OK  ] Niri config.kdl валиден");
    } else {
        err_n += 1;
        eprintln!("[ERR ] Niri config.kdl содержит ошибки");
    }

    // 4. Terraria pixel sprites (45 PNGs decoded natively via image crate)
    let (sp_ok, sp_total) = count_valid_sprites();
    if sp_ok == sp_total {
        ok_n += 1;
        println!("[OK  ] Спрайты Terraria: {sp_ok}/{sp_total} валидных PNG");
    } else {
        err_n += 1;
        eprintln!("[ERR ] Спрайты Terraria: найдено {sp_ok}/{sp_total}");
    }

    // 5. Pixel fonts
    let missing_fonts = check_pixel_fonts();
    if missing_fonts.is_empty() {
        ok_n += 1;
        println!("[OK  ] Пиксельные шрифты: Pixelify Sans, Press Start 2P, Terminess Nerd Font");
    } else {
        err_n += 1;
        eprintln!("[ERR ] Не найдены шрифты: {}", missing_fonts.join(", "));
    }

    // 6. Live desktop services
    for (name, proc_name) in [("Niri", "niri"), ("Noctalia", "noctalia")] {
        if util::cmd_ok("pgrep", &["-x", proc_name]) {
            ok_n += 1;
            println!("[OK  ] Процесс {name} запущен");
        } else {
            err_n += 1;
            eprintln!("[ERR ] Процесс {name} не запущен");
        }
    }
    if util::cmd_ok("pgrep", &["-f", "qs -c furry"]) {
        ok_n += 1;
        println!("[OK  ] Оболочка Quickshell (qs -c furry) работает");
    } else {
        err_n += 1;
        eprintln!("[ERR ] Оболочка Quickshell (qs -c furry) не запущена");
    }

    if reload_noctalia && util::cmd_ok("pgrep", &["-x", "noctalia"]) {
        let _ = Command::new("noctalia")
            .args(["msg", "config-reload"])
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
        println!("[FIX ] Noctalia перезагрузила исправленный config.toml");
    }

    println!("\n⚔ Terraria v4.0 Doctor (Rust): OK={ok_n}  FIX={fixed_n}  ERR={err_n}");
    if err_n == 0 { 0 } else { 1 }
}

fn run_boss(args: &[String]) -> i32 {
    let action = args.first().map(|s| s.as_str()).unwrap_or("status");
    if action == "list" {
        for (id, name) in BOSS_IDS {
            println!("{id:<10} {name}");
        }
        return 0;
    }
    if let Some(out) = util::cmd_stdout("qs", &["-c", "furry", "ipc", "call", "furry", "boss", action]) {
        println!("{out}");
        return 0;
    }
    let state_path = util::cfg_dir().join("furry-rice/terraria-boss");
    let cur = fs::read_to_string(&state_path)
        .unwrap_or_else(|_| "eoc".into())
        .trim()
        .to_string();
    let idx = BOSS_IDS.iter().position(|(id, _)| *id == cur).unwrap_or(0);
    let next_idx = match action {
        "next" => (idx + 1) % BOSS_IDS.len(),
        "prev" => (idx + BOSS_IDS.len() - 1) % BOSS_IDS.len(),
        "status" => idx,
        other => BOSS_IDS.iter().position(|(id, _)| *id == other).unwrap_or(idx),
    };
    let (id, name) = BOSS_IDS[next_idx];
    if action != "status" {
        let _ = util::atomic_write(&state_path, format!("{id}\n").as_bytes());
    }
    println!("{id} ({name})");
    0
}

pub fn run(args: &[String]) -> i32 {
    let sub = args.first().map(|s| s.as_str()).unwrap_or("doctor");
    match sub {
        "doctor" | "repair" | "fix" => run_doctor(true),
        "verify" | "check" => run_doctor(false),
        "boss" => run_boss(&args[1..]),
        "-h" | "--help" | "help" => {
            println!(
                "\
⚔ furry-rice-rs terraria — Native Rust Terraria v4.0 engine

Subcommands:
  doctor | repair        Validate & auto-fix all TOML/JSON/Niri/sprites/fonts
  verify | check         Read-only validation of all configs & Terraria assets
  boss [next|prev|hit|list|status|<id>]
                         Control the active Terraria Boss Guardian"
            );
            0
        }
        other => {
            eprintln!("terraria: unknown subcommand '{other}'");
            2
        }
    }
}
