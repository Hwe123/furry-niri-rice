use crate::util;
use std::collections::HashSet;
use std::fs;

const KEEP_DEFAULT: &[&str] = &[
    "wallpaper.default",
    "wallpaper.last",
    "wallpaper.monitors",
    "location",
    "weather",
];

fn parse_header_name(line: &str) -> Option<String> {
    let t = line.trim();
    if !t.starts_with('[') {
        return None;
    }
    let inner = if let Some(rest) = t.strip_prefix("[[") {
        let end = rest.find("]]")?;
        &rest[..end]
    } else {
        let rest = &t[1..];
        let end = rest.find(']')?;
        &rest[..end]
    };
    let parts: Vec<String> = inner
        .split('.')
        .map(|s| s.trim().trim_matches('"').to_string())
        .collect();
    Some(parts.join("."))
}

pub fn run(args: &[String]) -> i32 {
    if args.iter().any(|a| a == "-h" || a == "--help") {
        println!(
            "\
🐾 furry-rice-state-clean (Rust) — drop Noctalia GUI overrides from settings.toml

Usage:
  furry-rice-state-clean                   remove [bar] [widget] [theme] overrides
  furry-rice-state-clean desktop_widgets   drop desktop-widget layout overrides
  furry-rice-state-clean --all             remove ALL overrides except wallpaper/location/weather
  --keep-theme / --keep-widgets            retain theme / desktop_widgets with --all"
        );
        return 0;
    }

    let everything = args.iter().any(|a| a == "--all");
    let mut keep: Vec<&str> = KEEP_DEFAULT.to_vec();
    if args.iter().any(|a| a == "--keep-theme") {
        keep.push("theme");
    }
    if args.iter().any(|a| a == "--keep-widgets") {
        keep.push("desktop_widgets");
    }

    let mut prefixes: HashSet<String> = args
        .iter()
        .filter(|a| !a.starts_with('-'))
        .cloned()
        .collect();
    if prefixes.is_empty() {
        prefixes.insert("bar".into());
        prefixes.insert("widget".into());
        prefixes.insert("theme".into());
    }

    let state = util::state_dir().join("noctalia/settings.toml");
    let Ok(content) = fs::read_to_string(&state) else {
        return 0;
    };

    let mut out = String::with_capacity(content.len());
    let mut skip = false;
    let mut removed = 0usize;

    for line in content.split_inclusive('\n') {
        if let Some(name) = parse_header_name(line) {
            skip = if everything {
                !keep
                    .iter()
                    .any(|k| name == *k || name.starts_with(&format!("{k}.")))
            } else {
                let first = name.split('.').next().unwrap_or("");
                prefixes.contains(first)
            };
            if skip {
                removed += 1;
            }
        }
        if !skip {
            out.push_str(line);
        }
    }

    if removed > 0 {
        let bak = state.with_extension("toml.furry-bak");
        let _ = fs::copy(&state, &bak);
        if let Err(e) = util::atomic_write(&state, out.as_bytes()) {
            eprintln!("furry-rice-state-clean: failed to write {}: {e}", state.display());
            return 1;
        }
        println!("removed {removed} override table(s) from {}", state.display());
    }
    0
}
