use crate::{toml_fix, util};
use std::collections::HashMap;
use std::fs::{self, OpenOptions};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, SystemTime};

fn parse_hex(h: &str, fb: (f64, f64, f64)) -> (f64, f64, f64) {
    let s = h.trim().trim_matches('"').trim_start_matches('#');
    if s.len() == 6 {
        if let (Ok(r), Ok(g), Ok(b)) = (
            u8::from_str_radix(&s[0..2], 16),
            u8::from_str_radix(&s[2..4], 16),
            u8::from_str_radix(&s[4..6], 16),
        ) {
            return (r as f64, g as f64, b as f64);
        }
    }
    fb
}

fn to_hex(rgb: (f64, f64, f64)) -> String {
    let r = rgb.0.round().clamp(0.0, 255.0) as u8;
    let g = rgb.1.round().clamp(0.0, 255.0) as u8;
    let b = rgb.2.round().clamp(0.0, 255.0) as u8;
    format!("#{r:02x}{g:02x}{b:02x}")
}

fn mix(a: (f64, f64, f64), b: (f64, f64, f64), k: f64) -> (f64, f64, f64) {
    (
        a.0 + (b.0 - a.0) * k,
        a.1 + (b.1 - a.1) * k,
        a.2 + (b.2 - a.2) * k,
    )
}

fn write_if_changed(path: &Path, content: &str) -> bool {
    if let Ok(old) = fs::read_to_string(path) {
        if old == content {
            return false;
        }
    }
    util::atomic_write(path, content.as_bytes()).is_ok()
}

fn read_meta_env(path: &Path) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let Ok(txt) = fs::read_to_string(path) else {
        return map;
    };
    for line in txt.lines() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if let Some((k, v)) = t.split_once('=') {
            let val = v.trim().trim_matches('"').trim_matches('\'').to_string();
            map.insert(k.trim().to_string(), val);
        }
    }
    map
}

/// Acquire a lightweight lockfile in XDG_RUNTIME_DIR (clears stale locks > 30s).
struct DirLock(PathBuf);
impl DirLock {
    fn acquire(path: PathBuf) -> Option<Self> {
        for _ in 0..40 {
            if let Ok(meta) = fs::metadata(&path) {
                if let Ok(modified) = meta.modified() {
                    if SystemTime::now()
                        .duration_since(modified)
                        .unwrap_or(Duration::ZERO)
                        > Duration::from_secs(30)
                    {
                        let _ = fs::remove_file(&path);
                    }
                }
            }
            if OpenOptions::new()
                .write(true)
                .create_new(true)
                .open(&path)
                .is_ok()
            {
                return Some(Self(path));
            }
            std::thread::sleep(Duration::from_millis(50));
        }
        None
    }
}
impl Drop for DirLock {
    fn drop(&mut self) {
        let _ = fs::remove_file(&self.0);
    }
}

/// Update ONLY the `[colors]` section of `fuzzel.ini` (never clobbering `[main] prompt=⚔ `!).
fn sync_fuzzel(fuzzel_ini: &Path, colors: &[(&str, String)]) {
    let Ok(src) = fs::read_to_string(fuzzel_ini) else {
        return;
    };
    let cmap: HashMap<&str, &str> = colors.iter().map(|(k, v)| (*k, v.as_str())).collect();
    let mut section = String::new();
    let mut out = String::with_capacity(src.len() + 64);

    for line in src.split_inclusive('\n') {
        let t = line.trim();
        if t.starts_with('[') && t.ends_with(']') {
            section = t[1..t.len() - 1].trim().to_lowercase();
            out.push_str(line);
            continue;
        }
        if section == "colors" {
            if let Some((k, _)) = t.split_once('=') {
                let key = k.trim();
                if let Some(new_val) = cmap.get(key) {
                    out.push_str(&format!("{key}={new_val}\n"));
                    continue;
                }
            }
        } else if section == "main" {
            if let Some((k, _)) = t.split_once('=') {
                if k.trim() == "icon-theme" {
                    out.push_str("icon-theme=Furry-Dynamic\n");
                    continue;
                }
            }
        }
        out.push_str(line);
    }
    write_if_changed(fuzzel_ini, &out);
}

/// Recolor Papirus-Dark / Breeze-Dark folder SVGs into Furry-Dynamic natively in Rust.
fn sync_folder_icons(icons_dir: &Path, p1: &str, p_dark: &str) {
    let bases: &[(&str, &str, &[(&str, bool)])] = &[
        (
            "Papirus-Dark",
            "/usr/share/icons/Papirus/{s}x{s}/places",
            &[("#5294e2", true), ("#4877b1", false)],
        ),
        (
            "breeze-dark",
            "/usr/share/icons/breeze-dark/places/{s}",
            &[("#3daee9", true), ("#1d99f3", false)],
        ),
    ];

    let Some((base_name, tmpl, repl)) = bases
        .iter()
        .find(|(_, tmpl, _)| Path::new(&tmpl.replace("{s}", "48")).is_dir())
    else {
        return;
    };

    let all_sizes = ["16", "22", "24", "32", "48", "64", "96"];
    let sizes: Vec<&str> = all_sizes
        .iter()
        .copied()
        .filter(|s| Path::new(&tmpl.replace("{s}", s)).is_dir())
        .collect();
    if sizes.is_empty() {
        return;
    }

    let dyn_root = icons_dir.join("Furry-Dynamic");
    let idx_path = dyn_root.join("index.theme");
    if let Ok(old_idx) = fs::read_to_string(&idx_path) {
        if !old_idx.contains(&format!("Inherits={base_name},")) {
            let _ = fs::remove_dir_all(dyn_root.join("places"));
        }
    }

    let dirs_line = sizes
        .iter()
        .map(|s| format!("places/{s}"))
        .collect::<Vec<_>>()
        .join(",");
    let mut idx = format!(
        "[Icon Theme]\nName=Furry-Dynamic\nComment=Dynamic wallpaper-colored icons for Terraria Rice v4.0\nInherits={base_name},Adwaita,hicolor\nDirectories={dirs_line}\n\n"
    );
    for s in &sizes {
        let sz: u32 = s.parse().unwrap_or(32);
        let typ = if sz >= 32 { "Scalable" } else { "Fixed" };
        idx.push_str(&format!(
            "[places/{s}]\nSize={s}\nContext=Places\nType={typ}\nMinSize=16\nMaxSize=256\n\n"
        ));
    }
    write_if_changed(&idx_path, &idx);

    for s in &sizes {
        let sdir = PathBuf::from(tmpl.replace("{s}", s));
        let ddir = dyn_root.join("places").join(s);
        let _ = fs::create_dir_all(&ddir);
        let Ok(entries) = fs::read_dir(&sdir) else {
            continue;
        };
        for ent in entries.flatten() {
            let sp = ent.path();
            if sp.extension().and_then(|e| e.to_str()) != Some("svg") || !sp.is_file() {
                continue;
            }
            let Ok(data) = fs::read_to_string(&sp) else {
                continue;
            };
            if !repl.iter().any(|(hex, _)| data.contains(hex)) {
                continue;
            }
            let mut updated = data;
            for (hex, is_primary) in *repl {
                updated = updated.replace(hex, if *is_primary { p1 } else { p_dark });
            }
            write_if_changed(&ddir.join(ent.file_name()), &updated);
        }
    }
}

pub fn run(args: &[String]) -> i32 {
    if args.iter().any(|a| a == "-h" || a == "--help") {
        println!("⚔ furry-rice-rs theme-sync — Native Rust wallpaper & Terraria v4.0 palette sync (0% Python)");
        return 0;
    }

    let _lock = DirLock::acquire(util::runtime_dir().join("furry-rice-theme-sync.lock"));

    let cfg = util::cfg_dir();
    let cache = util::cache_dir();
    let data = util::data_dir();

    // 1. Always keep ~/.config/noctalia/config.toml free of duplicate tables (e.g. [location])!
    let noctalia_cfg = cfg.join("noctalia/config.toml");
    let mut toml_repaired = false;
    if noctalia_cfg.is_file() {
        if let Ok(rep) = toml_fix::repair_file(&noctalia_cfg, false) {
            if rep.fixed {
                toml_repaired = true;
            }
        }
    }

    let meta = read_meta_env(&cache.join("noctalia-fastfetch-meta.env"));
    let primary_hex = meta
        .get("PRIMARY_HEX")
        .cloned()
        .unwrap_or_else(|| "#f5c842".into());
    let secondary_hex = meta
        .get("SECONDARY_HEX")
        .cloned()
        .unwrap_or_else(|| "#4caf50".into());
    let surface_hex = meta
        .get("SURFACE_HEX")
        .cloned()
        .unwrap_or_else(|| "#141a33".into());

    // 2. Niri glitch window animation in active accent color
    let p_rgb = parse_hex(&primary_hex, (245.0, 200.0, 66.0));
    let s_rgb = parse_hex(&secondary_hex, (76.0, 175.0, 80.0));
    let surf_rgb = parse_hex(&surface_hex, (20.0, 26.0, 51.0));

    let fx_in = cfg.join("niri/fx/glitch-anim.kdl.in");
    let fx_out = cfg.join("niri/cfg/glitch-anim.kdl");
    if let Ok(tmpl) = fs::read_to_string(&fx_in) {
        let rendered = tmpl
            .replace("@R@", &format!("{:.3}", p_rgb.0 / 255.0))
            .replace("@G@", &format!("{:.3}", p_rgb.1 / 255.0))
            .replace("@B@", &format!("{:.3}", p_rgb.2 / 255.0));
        write_if_changed(&fx_out, &rendered);
    }

    // 3. Sync Fuzzel colors + Furry-Dynamic folder icons when palette changes
    let stamp_file = cache.join("noctalia-palette.stamp");
    let palette_key = format!("v4:{primary_hex}:{secondary_hex}:{surface_hex}");
    let prev_key = fs::read_to_string(&stamp_file)
        .unwrap_or_default()
        .trim()
        .to_string();
    let icons_dir = data.join("icons");

    if palette_key != prev_key || !icons_dir.join("Furry-Dynamic/places").is_dir() {
        let p1 = to_hex(p_rgb);
        let p2 = to_hex(s_rgb);
        let p_dark = to_hex(mix(p_rgb, (0.0, 0.0, 0.0), 0.45));
        let p4 = to_hex(mix(p_rgb, (255.0, 255.0, 255.0), 0.28));
        let txt = to_hex(mix(p_rgb, (255.0, 255.0, 255.0), 0.92));
        let base_blue = mix((27.0, 35.0, 69.0), surf_rgb, 0.35);
        let card_bg = to_hex(base_blue);
        let sel_bg = to_hex(mix(base_blue, p_rgb, 0.28));
        let muted = to_hex(mix(p_rgb, (175.0, 185.0, 215.0), 0.58));

        let fuzzel_colors = [
            ("background", format!("{}f0", &card_bg[1..])),
            ("text", format!("{}ff", &txt[1..])),
            ("prompt", format!("{}ff", &p1[1..])),
            ("placeholder", format!("{}ff", &muted[1..])),
            ("input", "fff099ff".to_string()),
            ("match", format!("{}ff", &p2[1..])),
            ("selection", format!("{}ff", &sel_bg[1..])),
            ("selection-text", "fff099ff".to_string()),
            ("selection-match", format!("{}ff", &p1[1..])),
            ("counter", format!("{}ff", &p4[1..])),
            ("border", format!("{}ff", &p1[1..])),
        ];
        sync_fuzzel(&cfg.join("fuzzel/fuzzel.ini"), &fuzzel_colors);
        sync_folder_icons(&icons_dir, &p1, &p_dark);

        let _ = util::atomic_write(&stamp_file, format!("{palette_key}\n").as_bytes());

        if util::which("gtk-update-icon-cache") && icons_dir.join("Furry-Dynamic").is_dir() {
            let _ = Command::new("gtk-update-icon-cache")
                .args(["-q", "-f", "-t"])
                .arg(icons_dir.join("Furry-Dynamic"))
                .stdout(Stdio::null())
                .stderr(Stdio::null())
                .status();
        }
        if util::which("gsettings") {
            let _ = Command::new("gsettings")
                .args(["set", "org.gnome.desktop.interface", "icon-theme", "Adwaita"])
                .stdout(Stdio::null())
                .stderr(Stdio::null())
                .status();
            let _ = Command::new("gsettings")
                .args(["set", "org.gnome.desktop.interface", "icon-theme", "Furry-Dynamic"])
                .stdout(Stdio::null())
                .stderr(Stdio::null())
                .status();
        }
        let _ = Command::new("pkill")
            .args(["-USR1", "-x", "kitty"])
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
    }

    // 4. Reload Noctalia only if we repaired config.toml and it is valid
    if toml_repaired && util::cmd_ok("pgrep", &["-x", "noctalia"]) {
        let _ = Command::new("noctalia")
            .args(["msg", "config-reload"])
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
    }

    // 5. Update pretty biome/wallpaper name for Fastfetch & keep Terraria pixel logo intact
    let wall = meta
        .get("WALL_IMAGE")
        .filter(|s| !s.is_empty() && Path::new(s).is_file())
        .cloned()
        .or_else(|| util::cmd_stdout("noctalia", &["msg", "wallpaper-get"]))
        .unwrap_or_default();

    if !wall.is_empty() {
        let pretty = util::pretty_name(Path::new(&wall));
        let _ = util::atomic_write(
            &cache.join("noctalia-wall-name.txt"),
            format!("{pretty}\n").as_bytes(),
        );
    }

    let terraria_logo = cfg.join("quickshell/furry/assets/terraria/terraria-fastfetch-logo.png");
    let out_logo = cache.join("noctalia-fastfetch-logo.png");
    if terraria_logo.is_file() {
        let _ = fs::copy(&terraria_logo, &out_logo);
    }

    0
}
