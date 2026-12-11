use std::env;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

pub fn home_dir() -> PathBuf {
    env::var_os("HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/tmp"))
}

pub fn xdg_dir(var: &str, fallback_rel: &str) -> PathBuf {
    env::var_os(var)
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| home_dir().join(fallback_rel))
}

pub fn cfg_dir() -> PathBuf {
    xdg_dir("XDG_CONFIG_HOME", ".config")
}

pub fn data_dir() -> PathBuf {
    xdg_dir("XDG_DATA_HOME", ".local/share")
}

pub fn cache_dir() -> PathBuf {
    xdg_dir("XDG_CACHE_HOME", ".cache")
}

pub fn state_dir() -> PathBuf {
    xdg_dir("XDG_STATE_HOME", ".local/state")
}

pub fn runtime_dir() -> PathBuf {
    env::var_os("XDG_RUNTIME_DIR")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/tmp"))
}

pub fn bin_dir() -> PathBuf {
    home_dir().join(".local/bin")
}

pub fn icon_path() -> PathBuf {
    home_dir().join(".local/share/icons/hicolor/256x256/apps/furry-rice.png")
}

pub fn assets_dir() -> Option<PathBuf> {
    let candidates = [
        data_dir().join("furry-rice/assets"),
        bin_dir().join("../assets"),
    ];
    candidates.into_iter().find(|p| p.is_dir())
}

pub fn which(bin: &str) -> bool {
    if let Some(paths) = env::var_os("PATH") {
        for dir in env::split_paths(&paths) {
            let full = dir.join(bin);
            if full.is_file() {
                return true;
            }
        }
    }
    false
}

pub fn cmd_stdout(program: &str, args: &[&str]) -> Option<String> {
    let out = Command::new(program)
        .args(args)
        .stderr(Stdio::null())
        .output()
        .ok()?;
    if out.status.success() {
        Some(String::from_utf8_lossy(&out.stdout).trim().to_string())
    } else {
        None
    }
}

pub fn cmd_ok(program: &str, args: &[&str]) -> bool {
    Command::new(program)
        .args(args)
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
}

pub fn notify(title: &str, body: &str) {
    let icon = icon_path();
    let _ = Command::new("notify-send")
        .args(["-a", "Furry Rice", "-i"])
        .arg(&icon)
        .args([title, body])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
}

pub fn atomic_write(path: &Path, content: &[u8]) -> std::io::Result<()> {
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent)?;
    }
    let tmp = path.with_extension(format!(
        "{}.tmp",
        path.extension().and_then(|e| e.to_str()).unwrap_or("part")
    ));
    fs::write(&tmp, content)?;
    fs::rename(&tmp, path)?;
    Ok(())
}

pub fn safe_name(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    let mut prev_dash = false;
    for ch in text.chars() {
        if ch.is_alphanumeric() || ch == '_' || ch == '.' || ch == '-' {
            out.push(ch);
            prev_dash = false;
        } else if !prev_dash {
            out.push('-');
            prev_dash = true;
        }
    }
    let trimmed = out.trim_matches(|c| c == '-' || c == '.');
    if trimmed.is_empty() {
        "wallpaper".to_string()
    } else {
        trimmed.to_string()
    }
}

pub fn stem(path: &Path) -> String {
    path.file_stem()
        .and_then(|s| s.to_str())
        .unwrap_or("wallpaper")
        .to_string()
}

pub fn pretty_name(path: &Path) -> String {
    let s = stem(path);
    let stripped = s
        .strip_prefix("live-")
        .or_else(|| s.strip_prefix("my-"))
        .or_else(|| s.strip_prefix("fx-"))
        .unwrap_or(&s);
    let spaced = stripped.replace('-', " ");
    let clean = spaced.trim_start_matches(|c: char| c.is_ascii_digit() || c == ' ');
    if clean.is_empty() {
        s
    } else {
        clean.to_string()
    }
}

pub fn is_image_ext(path: &Path) -> bool {
    matches!(
        path.extension()
            .and_then(|e| e.to_str())
            .map(|e| e.to_ascii_lowercase())
            .as_deref(),
        Some("png" | "jpg" | "jpeg" | "webp" | "bmp")
    )
}

/// Extract dominant vibrant accent color from an image via ffmpeg 48x27 RGB24 thumbnail.
pub fn accent_rgb(path: &Path) -> (f64, f64, f64) {
    let raw = Command::new("ffmpeg")
        .args(["-loglevel", "error", "-i"])
        .arg(path)
        .args(["-vf", "scale=48:27", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"])
        .stderr(Stdio::null())
        .output()
        .map(|o| o.stdout)
        .unwrap_or_default();

    let mut best = [0.0_f64; 3];
    let mut tot = 0.0_f64;
    for chunk in raw.chunks_exact(3) {
        let r = chunk[0] as f64 / 255.0;
        let g = chunk[1] as f64 / 255.0;
        let b = chunk[2] as f64 / 255.0;
        let max_c = r.max(g).max(b);
        let min_c = r.min(g).min(b);
        let v = max_c;
        let s = if max_c > 0.0 {
            (max_c - min_c) / max_c
        } else {
            0.0
        };
        let w = (s * v).powi(3);
        best[0] += r * w;
        best[1] += g * w;
        best[2] += b * w;
        tot += w;
    }

    if tot < 1e-3 {
        return (1.0, 0.9, 0.85);
    }
    let c = [best[0] / tot, best[1] / tot, best[2] / tot];
    let m = c[0].max(c[1]).max(c[2]).max(1e-6);
    let r = ((0.25 + 0.75 * (c[0] / m)) * 1000.0).round() / 1000.0;
    let g = ((0.25 + 0.75 * (c[1] / m)) * 1000.0).round() / 1000.0;
    let b = ((0.25 + 0.75 * (c[2] / m)) * 1000.0).round() / 1000.0;
    (r, g, b)
}

pub fn parse_hex_rgb(hex: &str) -> Option<(f64, f64, f64)> {
    let h = hex.strip_prefix('#')?;
    if h.len() != 6 || !h.chars().all(|c| c.is_ascii_hexdigit()) {
        return None;
    }
    let r = u8::from_str_radix(&h[0..2], 16).ok()? as f64 / 255.0;
    let g = u8::from_str_radix(&h[2..4], 16).ok()? as f64 / 255.0;
    let b = u8::from_str_radix(&h[4..6], 16).ok()? as f64 / 255.0;
    Some((
        (r * 1000.0).round() / 1000.0,
        (g * 1000.0).round() / 1000.0,
        (b * 1000.0).round() / 1000.0,
    ))
}

pub fn json_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len() + 8);
    for ch in s.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out
}

pub fn read_meta_wallpaper() -> Option<PathBuf> {
    let meta = cache_dir().join("noctalia-fastfetch-meta.env");
    let text = fs::read_to_string(meta).ok()?;
    for line in text.lines() {
        if let Some(rest) = line.strip_prefix("WALL_IMAGE=") {
            let p = PathBuf::from(rest.trim().trim_matches('"'));
            if p.is_file() {
                return Some(p);
            }
        }
    }
    None
}
