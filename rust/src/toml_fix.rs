use crate::util;
use std::collections::{HashMap, HashSet};
use std::fs;
use std::path::Path;

/// Result of checking or repairing a TOML file for duplicate table headers.
#[derive(Debug, Default)]
pub struct TomlReport {
    pub duplicates: Vec<String>,
    pub syntax_errors: Vec<String>,
    pub fixed: bool,
}

/// Extract canonical table name from a TOML header line (`[foo]`, `[a.b."c"]`).
/// Returns `None` for array-of-tables `[[...]]` (which are allowed to repeat in TOML)
/// and non-header lines.
pub fn parse_table_header(line: &str) -> Option<String> {
    let trimmed = line.trim();
    if !trimmed.starts_with('[') || trimmed.starts_with("[[") {
        return None;
    }
    // Strip trailing comment outside quotes
    let mut in_quote = false;
    let mut quote_ch = '\0';
    let mut end_idx = None;
    let mut escape = false;
    for (i, ch) in trimmed.char_indices().skip(1) {
        if escape {
            escape = false;
            continue;
        }
        if ch == '\\' && in_quote && quote_ch == '"' {
            escape = true;
            continue;
        }
        if in_quote {
            if ch == quote_ch {
                in_quote = false;
            }
            continue;
        }
        if ch == '"' || ch == '\'' {
            in_quote = true;
            quote_ch = ch;
            continue;
        }
        if ch == ']' {
            end_idx = Some(i);
            break;
        }
    }
    let end = end_idx?;
    let after = trimmed[end + 1..].trim();
    if !after.is_empty() && !after.starts_with('#') {
        return None;
    }
    let inner = trimmed[1..end].trim();
    if inner.is_empty() {
        return None;
    }

    // Split dotted path respecting quoted segments
    let mut parts = Vec::new();
    let mut cur = String::new();
    let mut q = false;
    let mut qch = '\0';
    for ch in inner.chars() {
        if q {
            if ch == qch {
                q = false;
            } else {
                cur.push(ch);
            }
        } else if ch == '"' || ch == '\'' {
            q = true;
            qch = ch;
        } else if ch == '.' {
            parts.push(cur.trim().to_string());
            cur.clear();
        } else {
            cur.push(ch);
        }
    }
    parts.push(cur.trim().to_string());
    Some(parts.join("."))
}

fn extract_key(line: &str) -> Option<String> {
    let t = line.trim();
    if t.is_empty() || t.starts_with('#') || t.starts_with('[') {
        return None;
    }
    let eq = t.find('=')?;
    let k = t[..eq].trim().trim_matches('"').trim_matches('\'');
    if k.is_empty() || k.contains('[') {
        return None;
    }
    Some(k.to_string())
}

/// Check a TOML string for duplicate `[table]` declarations and basic bracket syntax errors.
pub fn check_toml(text: &str) -> TomlReport {
    let mut rep = TomlReport::default();
    let mut seen: HashSet<String> = HashSet::new();
    let mut in_multiline_array = 0i32;

    for (idx, line) in text.lines().enumerate() {
        let t = line.trim();
        if t.is_empty() || t.starts_with('#') {
            continue;
        }
        if in_multiline_array == 0 {
            if t.starts_with('[') && !t.starts_with("[[") {
                if let Some(name) = parse_table_header(t) {
                    if !seen.insert(name.clone()) {
                        rep.duplicates
                            .push(format!("line {}: duplicate table '[{}]'", idx + 1, name));
                    }
                } else {
                    rep.syntax_errors
                        .push(format!("line {}: malformed table header '{}'", idx + 1, t));
                }
                continue;
            }
        }
        // Track brackets outside quotes to avoid misparsing multiline arrays as headers
        let mut q = false;
        let mut qch = '\0';
        let mut esc = false;
        for ch in t.chars() {
            if esc {
                esc = false;
                continue;
            }
            if ch == '\\' && q && qch == '"' {
                esc = true;
                continue;
            }
            if q {
                if ch == qch {
                    q = false;
                }
                continue;
            }
            if ch == '#' {
                break;
            }
            if ch == '"' || ch == '\'' {
                q = true;
                qch = ch;
            } else if ch == '[' {
                in_multiline_array += 1;
            } else if ch == ']' {
                in_multiline_array = (in_multiline_array - 1).max(0);
            }
        }
    }
    rep
}

/// Deduplicate repeated `[table]` sections by merging duplicate tables into their first
/// occurrence (later key values win, preserving comments and ordering).
pub fn deduplicate_toml(text: &str) -> (String, Vec<String>) {
    struct Block {
        header_key: Option<String>,
        header_line: Option<String>,
        lines: Vec<String>,
    }

    let mut blocks: Vec<Block> = Vec::new();
    let mut current = Block {
        header_key: None,
        header_line: None,
        lines: Vec::new(),
    };
    let mut in_array = 0i32;

    for raw in text.split_inclusive('\n') {
        let line = raw.to_string();
        let t = line.trim();
        if in_array == 0 && t.starts_with('[') && !t.starts_with("[[") {
            if let Some(name) = parse_table_header(t) {
                blocks.push(current);
                current = Block {
                    header_key: Some(name),
                    header_line: Some(line),
                    lines: Vec::new(),
                };
                continue;
            }
        }
        // Update multiline array balance
        let mut q = false;
        let mut qch = '\0';
        let mut esc = false;
        for ch in t.chars() {
            if esc {
                esc = false;
                continue;
            }
            if ch == '\\' && q && qch == '"' {
                esc = true;
                continue;
            }
            if q {
                if ch == qch {
                    q = false;
                }
                continue;
            }
            if ch == '#' {
                break;
            }
            if ch == '"' || ch == '\'' {
                q = true;
                qch = ch;
            } else if ch == '[' {
                in_array += 1;
            } else if ch == ']' {
                in_array = (in_array - 1).max(0);
            }
        }
        current.lines.push(line);
    }
    blocks.push(current);

    let mut merged: Vec<Block> = Vec::new();
    let mut index_by_key: HashMap<String, usize> = HashMap::new();
    let mut removed: Vec<String> = Vec::new();

    for blk in blocks {
        if let Some(ref key) = blk.header_key {
            if let Some(&first_idx) = index_by_key.get(key) {
                removed.push(key.clone());
                let target = &mut merged[first_idx];
                // Merge key=val pairs from duplicate block into first block (later wins)
                for l in blk.lines {
                    if let Some(k) = extract_key(&l) {
                        if let Some(pos) = target
                            .lines
                            .iter()
                            .position(|existing| extract_key(existing).as_deref() == Some(&k))
                        {
                            target.lines[pos] = l;
                        } else {
                            // Insert before trailing blank lines
                            let insert_at = target
                                .lines
                                .iter()
                                .rposition(|s| !s.trim().is_empty())
                                .map(|i| i + 1)
                                .unwrap_or(0);
                            target.lines.insert(insert_at, l);
                        }
                    }
                }
                continue;
            }
            index_by_key.insert(key.clone(), merged.len());
        }
        merged.push(blk);
    }

    let mut out = String::with_capacity(text.len());
    for blk in merged {
        if let Some(h) = blk.header_line {
            out.push_str(&h);
        }
        for l in blk.lines {
            out.push_str(&l);
        }
    }
    (out, removed)
}

/// Check and optionally auto-repair a TOML file on disk atomically.
pub fn repair_file(path: &Path, check_only: bool) -> Result<TomlReport, String> {
    let text = fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let mut rep = check_toml(&text);
    if !rep.duplicates.is_empty() && !check_only {
        let (clean, _) = deduplicate_toml(&text);
        let recheck = check_toml(&clean);
        if recheck.duplicates.is_empty() && recheck.syntax_errors.is_empty() {
            util::atomic_write(path, clean.as_bytes())
                .map_err(|e| format!("write {}: {e}", path.display()))?;
            rep.fixed = true;
        }
    }
    Ok(rep)
}

pub fn run(args: &[String]) -> i32 {
    if args.iter().any(|a| a == "-h" || a == "--help") {
        println!(
            "\
⚔ furry-rice-rs toml-fix — Native Rust TOML validator & duplicate-table fixer

Usage:
  furry-rice-rs toml-fix [--check] [file.toml ...]
  (with no files, checks all Noctalia & Alacritty TOML configs)"
        );
        return 0;
    }

    let check_only = args.iter().any(|a| a == "--check");
    let mut files: Vec<std::path::PathBuf> = args
        .iter()
        .filter(|a| !a.starts_with('-'))
        .map(std::path::PathBuf::from)
        .collect();

    if files.is_empty() {
        let cfg = util::cfg_dir();
        let st = util::state_dir();
        for p in [
            cfg.join("noctalia/config.toml"),
            cfg.join("noctalia/desktop-widgets.toml"),
            cfg.join("noctalia/owner-settings.toml"),
            cfg.join("noctalia/zz-qml-shell.toml"),
            cfg.join("alacritty/alacritty.toml"),
            st.join("noctalia/settings.toml"),
        ] {
            if p.is_file() {
                files.push(p);
            }
        }
    }

    let mut had_error = false;
    for path in files {
        match repair_file(&path, check_only) {
            Ok(rep) => {
                if !rep.syntax_errors.is_empty() {
                    had_error = true;
                    eprintln!("[ERR ] {}: {}", path.display(), rep.syntax_errors.join("; "));
                } else if rep.fixed {
                    println!(
                        "[FIX ] {}: merged {} duplicate table(s)",
                        path.display(),
                        rep.duplicates.len()
                    );
                } else if !rep.duplicates.is_empty() {
                    had_error = true;
                    eprintln!("[DUP ] {}: {}", path.display(), rep.duplicates.join("; "));
                } else {
                    println!("[OK  ] {}", path.display());
                }
            }
            Err(e) => {
                had_error = true;
                eprintln!("[ERR ] {e}");
            }
        }
    }
    if had_error { 1 } else { 0 }
}
