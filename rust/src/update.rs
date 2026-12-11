use crate::util;
use serde_json::{json, Value};
use std::collections::{BTreeMap, BTreeSet, HashSet};
use std::env;
use std::fs::{self, OpenOptions};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::fs::symlink;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const KEEP: usize = 3;
const MANAGED_DIRS: &[&str] = &["niri", "noctalia", "kitty", "alacritty", "fastfetch", "fuzzel"];
const NIRI_LOCAL: &[&str] = &[
    "cfg/display.kdl",
    "cfg/user.kdl",
    "cfg/keyboard.kdl",
    "cfg/gamemode.kdl",
    "cfg/solid.kdl",
    "cfg/glitch-anim.kdl",
    "cfg/switcher-glow.kdl",
    "noctalia.kdl",
];

static QUIET: AtomicBool = AtomicBool::new(false);
static PROGRESS_ON: AtomicBool = AtomicBool::new(false);

fn repo_url() -> String {
    env::var("FURRY_RICE_REPO").unwrap_or_else(|_| "https://github.com/Hwe123/furry-rice.git".into())
}
fn git_dir() -> PathBuf { util::data_dir().join("furry-rice") }
fn releases_dir() -> PathBuf { util::data_dir().join("furry-rice-updates/releases") }
fn current_link() -> PathBuf { releases_dir().join("current") }
fn state_root() -> PathBuf { util::state_dir().join("furry-rice") }
fn log_path() -> PathBuf { state_root().join("update.log") }
fn history_path() -> PathBuf { state_root().join("history.json") }
fn conflicts_path() -> PathBuf { state_root().join("conflicts.json") }
fn version_file() -> PathBuf { state_root().join("version") }
fn health_path() -> PathBuf { state_root().join("health-pending.json") }
fn rice_cfg() -> PathBuf { util::cfg_dir().join("furry-rice") }
fn conf_path() -> PathBuf { rice_cfg().join("update.conf") }
fn progress_path() -> PathBuf { util::runtime_dir().join("furry-rice-update.progress") }

fn is_owner() -> bool {
    util::cfg_dir().join("systemd/user/furry-rice-autopublish.timer").exists()
        || rice_cfg().join("owner").exists()
}

fn now_str() -> String {
    util::cmd_stdout("date", &["+%Y-%m-%d %H:%M:%S"]).unwrap_or_else(|| "0000-00-00 00:00:00".into())
}

fn unix_secs() -> f64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs_f64())
        .unwrap_or(0.0)
}

fn rotate_log() {
    let lp = log_path();
    if lp.metadata().map(|m| m.len() < 1024 * 1024).unwrap_or(true) {
        return;
    }
    let p2 = PathBuf::from(format!("{}.2", lp.display()));
    let p3 = PathBuf::from(format!("{}.3", lp.display()));
    let p1 = PathBuf::from(format!("{}.1", lp.display()));
    if p2.exists() { let _ = fs::rename(&p2, &p3); }
    if p1.exists() { let _ = fs::rename(&p1, &p2); }
    let _ = fs::rename(&lp, &p1);
}

fn log_msg(msg: &str, level: &str, echo: bool) {
    let _ = fs::create_dir_all(state_root());
    rotate_log();
    let ts = now_str();
    if let Ok(mut f) = OpenOptions::new().create(true).append(true).open(log_path()) {
        for line in msg.lines() {
            let _ = writeln!(f, "{ts} [{level}] {line}");
        }
    }
    if echo && !QUIET.load(Ordering::Relaxed) {
        println!("{msg}");
    }
}

fn notify_upd(title: &str, body: &str, critical: bool) {
    let icon = util::icon_path();
    let urg = if critical { "critical" } else { "normal" };
    let _ = Command::new("notify-send")
        .args(["-a", "Furry Rice", "-u", urg, "-i"])
        .arg(&icon)
        .args([title, body])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
}

fn write_progress(percent: f64, stage: &str, text: &str, scale: (f64, f64)) {
    if !PROGRESS_ON.load(Ordering::Relaxed) {
        return;
    }
    let p = (scale.0 + scale.1 * percent / 100.0).round() as i64;
    let payload = json!({
        "percent": p.clamp(0, 100),
        "stage": stage,
        "text": text,
        "pid": std::process::id(),
        "time": unix_secs(),
    });
    let _ = util::atomic_write(&progress_path(), payload.to_string().as_bytes());
}

#[derive(Debug, Clone)]
struct Conf {
    channel: String,
    auto_apply: String,
}

fn read_conf() -> Conf {
    let mut channel = String::new();
    let mut auto_apply = "yes".to_string();
    if let Ok(txt) = fs::read_to_string(conf_path()) {
        for line in txt.lines() {
            let l = line.trim();
            if l.is_empty() || l.starts_with('#') { continue; }
            if let Some((k, v)) = l.split_once('=') {
                let val = v.trim().trim_matches('"').to_string();
                match k.trim() {
                    "channel" => channel = val,
                    "auto_apply" => auto_apply = val,
                    _ => {}
                }
            }
        }
    }
    if channel != "stable" && channel != "dev" {
        channel = if is_owner() { "dev".into() } else { "stable".into() };
    }
    Conf { channel, auto_apply }
}

fn write_conf(c: &Conf) {
    let _ = fs::create_dir_all(rice_cfg());
    let body = format!(
        "# 🐾 furry-rice-update settings (Update Center changes them too)\n\
         # channel: stable = only releases (git tags vX.Y.Z), dev = every commit on main\n\
         channel = {}\nauto_apply = {}\n",
        c.channel, c.auto_apply
    );
    let _ = util::atomic_write(&conf_path(), body.as_bytes());
}

fn load_json(path: &Path) -> Value {
    fs::read_to_string(path)
        .ok()
        .and_then(|s| serde_json::from_str(&s).ok())
        .unwrap_or(Value::Null)
}

fn save_json(path: &Path, val: &Value) {
    if let Ok(s) = serde_json::to_string_pretty(val) {
        let _ = util::atomic_write(path, s.as_bytes());
    }
}

fn current_release() -> Option<PathBuf> {
    let link = current_link();
    if link.symlink_metadata().map(|m| m.file_type().is_symlink()).unwrap_or(false) {
        fs::canonicalize(&link).ok()
    } else {
        None
    }
}

fn release_info(dir: Option<&Path>) -> Value {
    dir.map(|d| load_json(&d.join(".furry-release.json")))
        .unwrap_or(Value::Null)
}

fn current_version() -> (String, String) {
    // Prefer live git tag in ~/.local/share/furry-rice so new tags show up immediately
    if git_dir().join(".git").is_dir() {
        if let Ok(tag) = git_run(&["describe", "--tags", "--abbrev=0"]) {
            let ver = tag.trim().to_string();
            if !ver.is_empty() {
                let sha = git_run(&["rev-parse", "HEAD"])
                    .unwrap_or_default()
                    .trim()
                    .to_string();
                return (ver, sha);
            }
        }
    }
    let cur = current_release();
    let info = release_info(cur.as_deref());
    if let Some(obj) = info.as_object() {
        let ver = obj.get("version").and_then(Value::as_str).unwrap_or("?").to_string();
        let sha = obj.get("sha").and_then(Value::as_str).unwrap_or("").to_string();
        return (ver, sha);
    }
    let fallback = fs::read_to_string(version_file())
        .ok()
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| "legacy".into());
    (fallback, String::new())
}

fn hold_set(ver: &str) {
    let _ = fs::create_dir_all(state_root());
    let _ = fs::write(state_root().join("hold"), format!("{ver}\n"));
}

fn held() -> String {
    fs::read_to_string(state_root().join("hold"))
        .unwrap_or_default()
        .trim()
        .to_string()
}

fn parse_ver_key(tag: &str) -> Option<(u32, u32, u32)> {
    let rest = tag.strip_prefix('v')?;
    let mut parts = rest.split('.');
    let a = parts.next()?.parse().ok()?;
    let b = parts.next()?.parse().ok()?;
    let c = parts.next()?.parse().ok()?;
    if parts.next().is_some() { return None; }
    Some((a, b, c))
}

fn git_run(args: &[&str]) -> Result<String, String> {
    let out = Command::new("git")
        .arg("-C")
        .arg(git_dir())
        .args(args)
        .output()
        .map_err(|e| format!("git error: {e}"))?;
    let combined = format!(
        "{}{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
    if out.status.success() {
        Ok(combined)
    } else {
        Err(format!("git {} failed: {}", args.join(" "), combined.trim()))
    }
}

fn ensure_clone() -> Result<(), String> {
    if !git_dir().join(".git").is_dir() {
        let url = repo_url();
        log_msg(&format!("Клонирую {url}…"), "INFO", true);
        let st = Command::new("git")
            .args(["clone", "-q", "--filter=blob:none", &url])
            .arg(git_dir())
            .status()
            .map_err(|e| e.to_string())?;
        if !st.success() {
            return Err("Не удалось клонировать репозиторий".into());
        }
    }
    Ok(())
}

fn latest_target(channel: &str) -> Result<(String, String), String> {
    let url = repo_url();
    let out = Command::new("git")
        .args(["ls-remote", "--tags", "--heads", &url])
        .output()
        .map_err(|e| e.to_string())?;
    if !out.status.success() {
        return Err("git ls-remote не удался".into());
    }
    let text = String::from_utf8_lossy(&out.stdout);
    let mut main_sha = String::new();
    let mut tags: BTreeMap<String, String> = BTreeMap::new();
    for line in text.lines() {
        if let Some((sha, reference)) = line.split_once('\t') {
            if reference == "refs/heads/main" {
                main_sha = sha.to_string();
            } else if let Some(name) = reference.strip_prefix("refs/tags/") {
                if let Some(base) = name.strip_suffix("^{}") {
                    tags.insert(base.to_string(), sha.to_string());
                } else {
                    tags.entry(name.to_string()).or_insert_with(|| sha.to_string());
                }
            }
        }
    }
    if channel == "stable" {
        if let Some((best_tag, best_sha)) = tags
            .iter()
            .filter_map(|(t, s)| parse_ver_key(t).map(|k| (k, t, s)))
            .max_by_key(|(k, _, _)| *k)
            .map(|(_, t, s)| (t.clone(), s.clone()))
        {
            return Ok((best_tag, best_sha));
        }
    }
    Ok(("main".into(), main_sha))
}

fn describe_sha(sha: &str) -> String {
    git_run(&["describe", "--tags", "--match", "v[0-9]*", sha])
        .ok()
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| format!("0.0.0-g{}", &sha[..sha.len().min(7)]))
}

fn changelog_between(old_sha: &str, new_sha: &str) -> Vec<String> {
    if old_sha.is_empty() || new_sha.is_empty() {
        return Vec::new();
    }
    let range = format!("{old_sha}..{new_sha}");
    git_run(&["log", "--no-merges", "--format=%s", &range])
        .unwrap_or_default()
        .lines()
        .map(str::trim)
        .filter(|l| !l.is_empty())
        .take(40)
        .map(String::from)
        .collect()
}

fn copy_dir_all(src: &Path, dst: &Path) -> std::io::Result<()> {
    fs::create_dir_all(dst)?;
    for entry in fs::read_dir(src)? {
        let entry = entry?;
        let ty = entry.file_type()?;
        let from = entry.path();
        let to = dst.join(entry.file_name());
        if ty.is_symlink() {
            let target = fs::read_link(&from)?;
            let _ = fs::remove_file(&to);
            symlink(target, &to)?;
        } else if ty.is_dir() {
            copy_dir_all(&from, &to)?;
        } else {
            fs::copy(&from, &to)?;
        }
    }
    Ok(())
}

fn is_unmanaged(rel: &str) -> bool {
    let unmanaged_exact = [
        "niri/cfg/display.kdl",
        "niri/cfg/user.kdl",
        "niri/cfg/keyboard.kdl",
        "niri/cfg/gamemode.kdl",
        "niri/cfg/solid.kdl",
        "niri/cfg/glitch-anim.kdl",
        "niri/cfg/switcher-glow.kdl",
        "niri/noctalia.kdl",
        "noctalia/desktop-widgets.toml",
        "noctalia/owner-settings.toml",
        "kitty/current-theme.conf",
        "fastfetch/config.jsonc",
    ];
    if unmanaged_exact.contains(&rel) {
        return true;
    }
    let prefixes = [
        "niri/fx/",
        "noctalia/palettes/",
        "noctalia/stickers/",
        "kitty/themes/",
        "alacritty/themes/",
        "fuzzel/",
    ];
    if prefixes.iter().any(|p| rel.starts_with(p)) {
        return true;
    }
    let exts = [".png", ".jpg", ".jpeg", ".webp", ".gif", ".mp4", ".pyc", ".bak", ".new", ".orig"];
    exts.iter().any(|e| rel.ends_with(e))
}

fn collect_managed(root: &Path) -> BTreeMap<String, PathBuf> {
    fn walk(base: &Path, dir: &Path, out: &mut BTreeMap<String, PathBuf>) {
        let Ok(rd) = fs::read_dir(dir) else { return };
        for entry in rd.flatten() {
            let p = entry.path();
            let Ok(md) = entry.metadata() else { continue };
            if entry.file_type().map(|t| t.is_symlink()).unwrap_or(false) { continue; }
            if md.is_dir() {
                if p.file_name().and_then(|n| n.to_str()) == Some("__pycache__") { continue; }
                walk(base, &p, out);
            } else if md.is_file() && md.len() <= 512 * 1024 {
                let Ok(rel_p) = p.strip_prefix(base) else { continue };
                let rel = rel_p.to_string_lossy().to_string();
                if is_unmanaged(&rel) { continue; }
                if let Ok(bytes) = fs::read(&p) {
                    if !bytes.iter().take(4096).any(|&b| b == 0) {
                        out.insert(rel, p);
                    }
                }
            }
        }
    }
    let mut out = BTreeMap::new();
    for &d in MANAGED_DIRS {
        let sub = root.join(d);
        if sub.is_dir() {
            walk(root, &sub, &mut out);
        }
    }
    out
}

fn files_equal(a: &Path, b: &Path) -> bool {
    match (fs::read(a), fs::read(b)) {
        (Ok(ba), Ok(bb)) => ba == bb,
        _ => false,
    }
}

fn snapshot_live(dest: &Path) {
    let _ = fs::create_dir_all(dest.join("config"));
    let _ = fs::create_dir_all(dest.join("bin"));
    let cfg = util::cfg_dir();
    for &d in MANAGED_DIRS {
        let src = cfg.join(d);
        if src.is_dir() {
            let _ = copy_dir_all(&src, &dest.join("config").join(d));
        }
    }
    let bin = util::bin_dir();
    if let Ok(rd) = fs::read_dir(&bin) {
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().to_string();
            if name.starts_with("furry-")
                || name.starts_with("noctalia-fastfetch")
                || name.starts_with("fastfetch-")
                || name == "copy-image"
                || name == "ffmpeg-downloader"
                || name == "system-check"
            {
                let p = e.path();
                if p.is_file() {
                    let _ = fs::copy(&p, dest.join("bin").join(&name));
                }
            }
        }
    }
}

fn restore_snapshot(snap: &Path) {
    let cfg = util::cfg_dir();
    for &d in MANAGED_DIRS {
        let src = snap.join("config").join(d);
        if src.is_dir() {
            let _ = fs::remove_dir_all(cfg.join(d));
            let _ = copy_dir_all(&src, &cfg.join(d));
        }
    }
    let sb = snap.join("bin");
    let bin = util::bin_dir();
    if let Ok(rd) = fs::read_dir(&sb) {
        for e in rd.flatten() {
            let p = e.path();
            if p.is_file() {
                let _ = fs::copy(&p, bin.join(e.file_name()));
            }
        }
    }
}

fn save_deployed(release_dir: &Path, from_tree: bool) {
    let dep = release_dir.join(".deployed");
    let _ = fs::remove_dir_all(&dep);
    let src_root = if from_tree { release_dir.join("config") } else { util::cfg_dir() };
    let home = util::home_dir().to_string_lossy().to_string();
    for (rel, p) in collect_managed(&src_root) {
        let dst = dep.join(&rel);
        if let Some(par) = dst.parent() { let _ = fs::create_dir_all(par); }
        if from_tree {
            if let Ok(txt) = fs::read_to_string(&p) {
                let _ = fs::write(&dst, txt.replace("@HOME@", &home));
            }
        } else {
            let _ = fs::copy(&p, &dst);
        }
    }
}

fn merge_user_edits(old_release: Option<&Path>, snap: &Path) -> Vec<String> {
    let Some(base_root) = old_release.map(|r| r.join(".deployed")).filter(|p| p.is_dir()) else {
        return Vec::new();
    };
    let ours_root = snap.join("config");
    let cfg = util::cfg_dir();
    let conf_dir = state_root().join("conflicts");
    let mut conflicts = Vec::new();
    let mut kept = Vec::new();
    let mut merged = Vec::new();

    for (rel, base) in collect_managed(&base_root) {
        let ours = ours_root.join(&rel);
        let theirs = cfg.join(&rel);
        if !ours.is_file() || files_equal(&base, &ours) {
            continue;
        }
        if !theirs.is_file() {
            if let Some(par) = theirs.parent() { let _ = fs::create_dir_all(par); }
            let _ = fs::copy(&ours, &theirs);
            kept.push(rel);
            continue;
        }
        if files_equal(&base, &theirs) || files_equal(&ours, &theirs) {
            let _ = fs::copy(&ours, &theirs);
            kept.push(rel);
            continue;
        }
        let tmp = PathBuf::from(format!("{}.furry-merge", theirs.display()));
        let _ = fs::copy(&ours, &tmp);
        let ok = Command::new("git")
            .args(["merge-file", "-L", "мои правки", "-L", "прошлая версия", "-L", "новая версия"])
            .arg(&tmp)
            .arg(&base)
            .arg(&theirs)
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if ok {
            let _ = fs::rename(&tmp, &theirs);
            merged.push(rel);
            continue;
        }
        let dst = conf_dir.join(&rel);
        if let Some(par) = dst.parent() { let _ = fs::create_dir_all(par); }
        let _ = fs::copy(&theirs, format!("{}.new", dst.display()));
        let _ = fs::rename(&tmp, format!("{}.merge", dst.display()));
        let _ = fs::copy(&base, format!("{}.base", dst.display()));
        let _ = fs::copy(&ours, &theirs);
        conflicts.push(rel);
    }

    if !kept.is_empty() {
        log_msg(&format!("Твои правки сохранены: {}", kept.join(", ")), "INFO", true);
    }
    if !merged.is_empty() {
        log_msg(&format!("Твои правки объединены: {}", merged.join(", ")), "INFO", true);
    }
    if !conflicts.is_empty() {
        log_msg(&format!("⚠ Конфликты (оставлен твой файл): {}", conflicts.join(", ")), "WARN", true);
    }
    let mut set: BTreeSet<String> = load_json(&conflicts_path())
        .as_array()
        .map(|a| a.iter().filter_map(|v| v.as_str().map(String::from)).collect())
        .unwrap_or_default();
    for c in &conflicts { set.insert(c.clone()); }
    let arr: Vec<Value> = set.into_iter().map(Value::String).collect();
    save_json(&conflicts_path(), &Value::Array(arr));
    conflicts
}

fn resolve_conflict(rel: &str, choice: &str) -> bool {
    let base = state_root().join("conflicts").join(rel);
    let live = util::cfg_dir().join(rel);
    match choice {
        "new" => { let _ = fs::copy(format!("{}.new", base.display()), &live); }
        "merge" => { let _ = fs::copy(format!("{}.merge", base.display()), &live); }
        "mine" => {}
        _ => { eprintln!("выбор: mine | new | merge"); return false; }
    }
    for ext in [".new", ".merge", ".base"] {
        let _ = fs::remove_file(format!("{}{ext}", base.display()));
    }
    let remaining: Vec<Value> = load_json(&conflicts_path())
        .as_array()
        .map(|a| a.iter().filter(|v| v.as_str() != Some(rel)).cloned().collect())
        .unwrap_or_default();
    save_json(&conflicts_path(), &Value::Array(remaining));
    log_msg(&format!("Конфликт {rel}: выбрано «{choice}»"), "INFO", true);
    if rel.starts_with("niri/") && util::which("niri") {
        return util::cmd_ok("niri", &["validate"]);
    }
    true
}

fn validate_tree(tree: &Path) -> Result<(), String> {
    if util::which("niri") && tree.join("config/niri").is_dir() {
        let tmp = util::runtime_dir().join(format!("furry-validate-{}", std::process::id()));
        let _ = fs::remove_dir_all(&tmp);
        let niri_tmp = tmp.join("niri");
        let _ = copy_dir_all(&tree.join("config/niri"), &niri_tmp);
        let live_niri = util::cfg_dir().join("niri");
        for &rel in NIRI_LOCAL {
            let live = live_niri.join(rel);
            if live.is_file() {
                let dst = niri_tmp.join(rel);
                if let Some(par) = dst.parent() { let _ = fs::create_dir_all(par); }
                let _ = fs::copy(&live, &dst);
            }
        }
        let home = util::home_dir().to_string_lossy().to_string();
        for dir in [&niri_tmp, &niri_tmp.join("cfg")] {
            if let Ok(rd) = fs::read_dir(dir) {
                for e in rd.flatten() {
                    let p = e.path();
                    if p.extension().and_then(|s| s.to_str()) == Some("kdl") {
                        if let Ok(s) = fs::read_to_string(&p) {
                            if s.contains("@HOME@") {
                                let _ = fs::write(&p, s.replace("@HOME@", &home));
                            }
                        }
                    }
                }
            }
        }
        let out = Command::new("niri")
            .args(["validate", "-c"])
            .arg(niri_tmp.join("config.kdl"))
            .output();
        let _ = fs::remove_dir_all(&tmp);
        if let Ok(o) = out {
            if !o.status.success() {
                return Err(format!("niri validate:\n{}", String::from_utf8_lossy(&o.stderr)));
            }
        }
    }
    // Check bash syntax of install.sh
    let inst = tree.join("install.sh");
    if inst.is_file() {
        let ok = Command::new("bash")
            .arg("-n")
            .arg(&inst)
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if !ok {
            return Err("bash -n install.sh failed".into());
        }
    }
    log_msg("✓ Проверка: niri validate и синтаксис install.sh — без ошибок", "INFO", true);
    Ok(())
}

fn stage_release(sha: &str, label: &str, channel: &str) -> Result<(PathBuf, PathBuf, Value), String> {
    let rels = releases_dir();
    let _ = fs::create_dir_all(&rels);
    let version = if parse_ver_key(label).is_some() {
        label.to_string()
    } else {
        describe_sha(sha)
    };
    let final_dir = rels.join(&version);
    let staging = rels.join(format!(".staging-{}", &sha[..sha.len().min(12)]));
    let _ = fs::remove_dir_all(&staging);
    fs::create_dir_all(&staging).map_err(|e| e.to_string())?;

    let mut arch = Command::new("git")
        .arg("-C")
        .arg(git_dir())
        .args(["archive", "--format=tar", sha])
        .stdout(Stdio::piped())
        .spawn()
        .map_err(|e| e.to_string())?;
    let stdout = arch.stdout.take().ok_or("git archive stdout missing")?;
    let tar_ok = Command::new("tar")
        .args(["-x", "-C"])
        .arg(&staging)
        .stdin(Stdio::from(stdout))
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    let arch_ok = arch.wait().map(|s| s.success()).unwrap_or(false);
    if !arch_ok || !tar_ok {
        let _ = fs::remove_dir_all(&staging);
        return Err(format!("git archive {sha} не распаковался"));
    }
    let subject = git_run(&["log", "-1", "--format=%s", sha])
        .unwrap_or_default()
        .trim()
        .to_string();
    let info = json!({
        "version": version,
        "sha": sha,
        "channel": channel,
        "staged": now_str(),
        "subject": subject,
    });
    save_json(&staging.join(".furry-release.json"), &info);
    Ok((staging, final_dir, info))
}

fn switch_current(release_dir: &Path) {
    let cur = current_link();
    let tmp = releases_dir().join("current.new");
    let _ = fs::remove_file(&tmp);
    if let Some(name) = release_dir.file_name() {
        let _ = symlink(name, &tmp);
        let _ = fs::rename(&tmp, &cur);
    }
}

fn kept_versions() -> Vec<Value> {
    let rels = releases_dir();
    let hist = load_json(&history_path());
    let mut seen = HashSet::new();
    let mut out = Vec::new();
    if let Some(arr) = hist.as_array() {
        for h in arr.iter().rev() {
            if let Some(d) = h.get("dir").and_then(Value::as_str) {
                if !d.is_empty() && seen.insert(d.to_string()) && rels.join(d).is_dir() {
                    out.push(h.clone());
                }
            }
        }
    }
    out
}

fn prune_releases() {
    let rels = releases_dir();
    let mut keep_names: Vec<String> = kept_versions()
        .into_iter()
        .take(KEEP)
        .filter_map(|v| v.get("dir").and_then(Value::as_str).map(String::from))
        .collect();
    if let Some(cur) = current_release().and_then(|p| p.file_name().map(|n| n.to_string_lossy().to_string())) {
        if !keep_names.contains(&cur) {
            keep_names.push(cur);
        }
    }
    if let Ok(rd) = fs::read_dir(&rels) {
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().to_string();
            let p = e.path();
            if name == "current" || e.file_type().map(|t| t.is_symlink()).unwrap_or(false) { continue; }
            if p.is_dir() && (name.starts_with(".staging-") || !keep_names.contains(&name)) {
                let _ = fs::remove_dir_all(&p);
            }
        }
    }
}

fn deploy_release(release_dir: &Path) -> Result<(), String> {
    log_msg(&format!("→ install.sh --update из {}", release_dir.file_name().unwrap_or_default().to_string_lossy()), "INFO", false);
    let out = Command::new(release_dir.join("install.sh"))
        .args(["--update", "--auto"])
        .current_dir(release_dir)
        .env("FURRY_RICE_UPDATER", "2")
        .stdin(Stdio::null())
        .output()
        .map_err(|e| e.to_string())?;
    let combined = format!(
        "{}\n{}",
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr)
    );
    for line in combined.lines().filter(|l| !l.trim().is_empty()) {
        log_msg(line, "INFO", false);
    }
    if !out.status.success() {
        return Err(format!("install.sh --update завершился с кодом {:?}", out.status.code()));
    }
    Ok(())
}

fn apply_release_dir(
    release_dir: &Path,
    reason_label: &str,
    new_info: Option<Value>,
    old_sha: &str,
    staged: bool,
    scale: (f64, f64),
) -> Result<Vec<String>, String> {
    let old = current_release();
    let info = new_info.unwrap_or_else(|| release_info(Some(release_dir)));
    let version = info
        .get("version")
        .and_then(Value::as_str)
        .unwrap_or("?")
        .to_string();
    let ts = util::cmd_stdout("date", &["+%Y%m%d-%H%M%S"]).unwrap_or_else(|| "snap".into());
    let snap = state_root().join("snapshots").join(ts);

    write_progress(35.0, "snapshot", "Сохраняю текущие конфиги", scale);
    snapshot_live(&snap);

    let res = (|| -> Result<Vec<String>, String> {
        write_progress(45.0, "deploy", &format!("Устанавливаю {version}"), scale);
        deploy_release(release_dir)?;
        write_progress(75.0, "merge", "Сохраняю твои правки", scale);
        save_deployed(release_dir, false);
        let conflicts = merge_user_edits(
            old.as_deref().filter(|o| *o != release_dir),
            &snap,
        );
        write_progress(85.0, "check", "Проверяю итоговый конфиг niri", scale);
        if util::which("niri") && !util::cmd_ok("niri", &["validate"]) {
            return Err("niri validate после установки не прошёл".into());
        }
        Ok(conflicts)
    })();

    let conflicts = match res {
        Ok(c) => c,
        Err(e) => {
            log_msg(&format!("✗ {reason_label} до {version} не удалось — откат"), "ERROR", true);
            restore_snapshot(&snap);
            if staged { let _ = fs::remove_dir_all(release_dir); }
            let _ = util::cmd_ok("niri", &["msg", "action", "load-config-file"]);
            return Err(e);
        }
    };

    switch_current(release_dir);
    let _ = fs::create_dir_all(state_root());
    let _ = fs::write(version_file(), format!("{version}\n"));

    let mut hist: Vec<Value> = load_json(&history_path())
        .as_array()
        .cloned()
        .unwrap_or_default();
    let sha = info.get("sha").and_then(Value::as_str).unwrap_or("");
    let channel = info.get("channel").and_then(Value::as_str).unwrap_or("");
    hist.push(json!({
        "version": version,
        "dir": release_dir.file_name().unwrap_or_default().to_string_lossy(),
        "sha": sha,
        "channel": channel,
        "date": now_str(),
        "how": reason_label,
        "changes": changelog_between(old_sha, sha),
    }));
    save_json(&history_path(), &Value::Array(hist));
    prune_releases();
    log_msg(&format!("✓ Версия {version} активна ({reason_label})"), "INFO", true);
    Ok(conflicts)
}

fn start_health_watch(version: &str, prev: Option<&Path>) {
    let noct = util::cmd_ok("pgrep", &["-x", "noctalia"]);
    let niri_sock = env::var("NIRI_SOCKET").unwrap_or_default();
    save_json(
        &health_path(),
        &json!({
            "version": version,
            "prev": prev.map(|p| p.to_string_lossy().to_string()).unwrap_or_default(),
            "time": unix_secs(),
            "noctalia": noct,
            "niri_socket": if !niri_sock.is_empty() && Path::new(&niri_sock).exists() { niri_sock } else { String::new() },
        }),
    );
    let me = env::current_exe().unwrap_or_else(|_| util::bin_dir().join("furry-rice-rs"));
    let _ = Command::new("systemd-run")
        .args(["--user", "--collect", "--quiet", &format!("--unit=furry-rice-health-{}", unix_secs() as u64)])
        .arg(&me)
        .args(["update", "--health-watch"])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
}

fn health_watch() -> i32 {
    let h = load_json(&health_path());
    if h.is_null() { return 0; }
    let start_t = h.get("time").and_then(Value::as_f64).unwrap_or(0.0);
    let niri_sock = h.get("niri_socket").and_then(Value::as_str).unwrap_or("");
    let want_noct = h.get("noctalia").and_then(Value::as_bool).unwrap_or(false);
    let ver = h.get("version").and_then(Value::as_str).unwrap_or("?");
    let prev = h.get("prev").and_then(Value::as_str).unwrap_or("");

    let mut reason = "";
    while unix_secs() < start_t + 60.0 {
        thread::sleep(Duration::from_secs(3));
        if !niri_sock.is_empty() && !Path::new(niri_sock).exists() {
            reason = "niri упал";
            break;
        }
        if want_noct && !util::cmd_ok("pgrep", &["-x", "noctalia"]) {
            thread::sleep(Duration::from_secs(4));
            if !util::cmd_ok("pgrep", &["-x", "noctalia"]) {
                reason = "Noctalia упала";
                break;
            }
        }
    }
    let _ = fs::remove_file(health_path());
    if reason.is_empty() {
        log_msg(&format!("✓ {ver}: niri и Noctalia работают 60 с — обновление принято"), "INFO", false);
        return 0;
    }
    log_msg(&format!("✗ {reason} после обновления до {ver} — автоматический откат"), "ERROR", true);
    if !prev.is_empty() && Path::new(prev).is_dir() {
        if apply_release_dir(Path::new(prev), "авто-откат", None, "", false, (0.0, 100.0)).is_ok() {
            hold_set(ver);
        }
    }
    notify_upd("🐾 Обновление откачено", &format!("{reason} после обновления до {ver}."), true);
    1
}

fn busy_reason(for_check: bool) -> &'static str {
    if util::runtime_dir().join("furry-rice-gamemode").exists() {
        return "идёт игра (игровой режим)";
    }
    if for_check {
        if let Ok(rd) = fs::read_dir("/sys/class/power_supply") {
            let mut has_bat = false;
            let mut ac_online = None;
            for e in rd.flatten() {
                let p = e.path();
                let t = fs::read_to_string(p.join("type")).unwrap_or_default();
                match t.trim() {
                    "Mains" => {
                        let on = fs::read_to_string(p.join("online")).unwrap_or_default().trim() == "1";
                        ac_online = Some(ac_online.unwrap_or(false) || on);
                    }
                    "Battery" => {
                        let scope = fs::read_to_string(p.join("scope")).unwrap_or_default();
                        if scope.trim().eq_ignore_ascii_case("device") { continue; }
                        has_bat = true;
                    }
                    _ => {}
                }
            }
            if has_bat && ac_online == Some(false) {
                return "ноутбук на батарее";
            }
        }
    }
    ""
}

fn cmd_status(as_json: bool) -> i32 {
    let conf = read_conf();
    let (ver, sha) = current_version();
    let kept: Vec<Value> = kept_versions()
        .into_iter()
        .map(|h| {
            json!({
                "version": h.get("version").and_then(Value::as_str).unwrap_or(""),
                "date": h.get("date").and_then(Value::as_str).unwrap_or(""),
                "how": h.get("how").and_then(Value::as_str).unwrap_or(""),
            })
        })
        .collect();
    let conflicts = match load_json(&conflicts_path()) {
        Value::Array(a) => Value::Array(a),
        _ => json!([]),
    };
    let last_check = match load_json(&state_root().join("last-check.json")) {
        Value::Object(m) => Value::Object(m),
        _ => json!({}),
    };
    let data = json!({
        "version": ver,
        "sha": sha,
        "channel": conf.channel,
        "auto_apply": conf.auto_apply,
        "owner": is_owner(),
        "kept": kept,
        "conflicts": conflicts,
        "last_check": last_check,
        "hold": held(),
        "log": log_path().to_string_lossy(),
    });
    if as_json {
        println!("{data}");
    } else {
        println!(
            "🐾 Furry Rice {}  ·  канал {}  ·  автоприменение {}{}",
            ver,
            conf.channel,
            conf.auto_apply,
            if is_owner() { "  ·  ПК автора" } else { "" }
        );
    }
    0
}

fn cmd_apply(target_ref: Option<&str>, force: bool, scale: (f64, f64)) -> Result<(), String> {
    PROGRESS_ON.store(true, Ordering::Relaxed);
    let conf = read_conf();
    let channel = conf.channel.clone();
    ensure_clone()?;
    write_progress(5.0, "fetch", "Скачиваю новую версию", scale);
    git_run(&["fetch", "-q", "--tags", "--force", "origin", "+refs/heads/main:refs/remotes/origin/main"])?;

    let (label, sha) = if let Some(r) = target_ref {
        let s = git_run(&["rev-parse", &format!("{r}^{{commit}}")])?.trim().to_string();
        let l = if parse_ver_key(r).is_some() { r.to_string() } else { describe_sha(&s) };
        (l, s)
    } else if channel == "stable" {
        let tags_raw = git_run(&["tag", "-l", "v*"])?;
        let best = tags_raw
            .split_whitespace()
            .filter_map(|t| parse_ver_key(t).map(|k| (k, t.to_string())))
            .max_by_key(|(k, _)| *k)
            .map(|(_, t)| t);
        if let Some(t) = best {
            let s = git_run(&["rev-parse", &format!("{t}^{{commit}}")])?.trim().to_string();
            (t, s)
        } else {
            let s = git_run(&["rev-parse", "origin/main"])?.trim().to_string();
            ("main".into(), s)
        }
    } else {
        let s = git_run(&["rev-parse", "origin/main"])?.trim().to_string();
        (describe_sha(&s), s)
    };

    let (cur_ver, cur_sha) = current_version();
    if sha == cur_sha && !force {
        log_msg(&format!("Уже последняя версия: {cur_ver} ({channel})"), "INFO", true);
        if scale == (0.0, 100.0) {
            write_progress(100.0, "done", "Уже последняя версия", scale);
        }
        return Ok(());
    }

    log_msg(&format!("━━ Обновление {cur_ver} → {label} (канал {channel}) ━━"), "INFO", true);
    write_progress(15.0, "stage", "Готовлю staging", scale);
    let (staging, final_dir, info) = stage_release(&sha, &label, &channel)?;
    write_progress(25.0, "validate", "Проверяю новую версию", scale);
    if let Err(e) = validate_tree(&staging) {
        let _ = fs::remove_dir_all(&staging);
        return Err(e);
    }
    let _ = fs::remove_dir_all(&final_dir);
    fs::rename(&staging, &final_dir).map_err(|e| e.to_string())?;
    let prev = current_release();
    let conflicts = apply_release_dir(&final_dir, "обновление", Some(info.clone()), &cur_sha, true, scale)?;
    let _ = fs::remove_file(state_root().join("hold"));

    let new_ver = info.get("version").and_then(Value::as_str).unwrap_or(&label);
    start_health_watch(new_ver, prev.as_deref());
    if scale == (0.0, 100.0) {
        write_progress(100.0, "done", &format!("Готово: {new_ver}"), scale);
    }
    let mut body = changelog_between(&cur_sha, &sha)
        .into_iter()
        .take(6)
        .map(|c| format!("• {c}"))
        .collect::<Vec<_>>()
        .join("\n");
    if !conflicts.is_empty() {
        body.push_str(&format!("\n⚠ Конфликтов: {} — открой Update Center", conflicts.len()));
    }
    notify_upd(&format!("🐾 Райс обновлён до {new_ver}"), &body, false);
    Ok(())
}

fn cmd_check(force: bool, auto: bool) -> i32 {
    let conf = read_conf();
    if !force {
        let why = busy_reason(true);
        if !why.is_empty() {
            log_msg(&format!("Проверка пропущена: {why}"), "INFO", false);
            return 0;
        }
    }
    let Ok((label, sha)) = latest_target(&conf.channel) else {
        log_msg("Проверка: GitHub недоступен", "WARN", false);
        return 0;
    };
    let (cur_ver, cur_sha) = current_version();
    save_json(
        &state_root().join("last-check.json"),
        &json!({ "time": now_str(), "latest": label, "sha": sha, "current": cur_ver, "channel": conf.channel }),
    );
    if sha.is_empty() || sha == cur_sha {
        log_msg(&format!("Проверка: обновлений нет ({cur_ver}, {})", conf.channel), "INFO", false);
        if !auto {
            notify_upd("🐾 Обновлений нет", &format!("У тебя {cur_ver} · канал {}", conf.channel), false);
        }
        return 0;
    }
    if held() == label {
        log_msg(&format!("Проверка: {label} отложена после отката"), "INFO", false);
        return 0;
    }
    log_msg(&format!("Проверка: есть {label} (у тебя {cur_ver})"), "INFO", true);
    if auto && conf.auto_apply == "yes" && busy_reason(false).is_empty() && !(is_owner() && conf.channel == "dev") {
        return match cmd_apply(None, false, (0.0, 100.0)) {
            Ok(()) => 0,
            Err(e) => { log_msg(&e, "ERROR", true); 1 }
        };
    }
    notify_upd("🐾 Есть обновление райса", &format!("{cur_ver} → {label} · канал {}", conf.channel), false);
    0
}

fn cmd_rollback(version: Option<&str>) -> Result<(), String> {
    let rels = releases_dir();
    let cur = current_release();
    let mut cand: Vec<Value> = kept_versions()
        .into_iter()
        .filter(|h| {
            let d = h.get("dir").and_then(Value::as_str).unwrap_or("");
            cur.as_deref() != Some(rels.join(d).as_path())
        })
        .collect();
    if let Some(v) = version {
        cand.retain(|h| {
            h.get("version").and_then(Value::as_str) == Some(v)
                || h.get("dir").and_then(Value::as_str) == Some(v)
        });
    }
    let target = cand.first().ok_or("Нет сохранённой версии для отката")?;
    let t_dir = target.get("dir").and_then(Value::as_str).unwrap_or("");
    let t_ver = target.get("version").and_then(Value::as_str).unwrap_or(t_dir);
    let (cur_ver, _) = current_version();
    log_msg(&format!("━━ Откат {cur_ver} → {t_ver} ━━"), "INFO", true);
    let full = rels.join(t_dir);
    validate_tree(&full)?;
    apply_release_dir(&full, "откат", None, "", false, (0.0, 100.0))?;
    hold_set(&cur_ver);
    start_health_watch(t_ver, None);
    notify_upd("🐾 Откат выполнен", &format!("{cur_ver} → {t_ver}"), false);
    Ok(())
}

fn stream_cmd(program: &str, args: &[&str], base: f64, span: f64, stage: &str) -> i32 {
    let Ok(mut child) = Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
    else {
        return 127;
    };
    if let Some(stdout) = child.stdout.take() {
        for line in BufReader::new(stdout).lines().flatten() {
            if line.trim().is_empty() { continue; }
            log_msg(&line, "INFO", true);
            write_progress(base + span * 0.5, stage, &line[..line.len().min(80)], (0.0, 100.0));
        }
    }
    child.wait().ok().and_then(|s| s.code()).unwrap_or(1)
}

fn cmd_all() -> i32 {
    PROGRESS_ON.store(true, Ordering::Relaxed);
    let mut report = Vec::new();
    write_progress(1.0, "rice", "Обновляю райс", (0.0, 100.0));
    match cmd_apply(None, false, (0.0, 15.0)) {
        Ok(()) => report.push("✓ райс".to_string()),
        Err(e) => {
            log_msg(&e, "ERROR", true);
            report.push("✗ райс (оставлена старая версия)".to_string());
        }
    }
    write_progress(20.0, "pacman", "Снапшот и pacman -Syu (pkexec)", (0.0, 100.0));
    let helper = util::runtime_dir().join("furry-rice-root-update.sh");
    let script = r#"#!/bin/bash
set -uo pipefail
SNAP_DESC="furry-rice-update: before system upgrade"
if command -v snapper >/dev/null && snapper list-configs 2>/dev/null | grep -q '^root'; then
  snapper -c root create -t single -c number -d "$SNAP_DESC" --print-number || exit 20
elif command -v timeshift >/dev/null; then
  timeshift --create --comments "$SNAP_DESC" --scripted || exit 20
fi
pacman -Syu --noconfirm || exit 21
"#;
    let _ = fs::write(&helper, script);
    let _ = Command::new("chmod").args(["700"]).arg(&helper).status();
    let rc = stream_cmd("pkexec", &["/usr/bin/bash", &helper.to_string_lossy()], 20.0, 50.0, "pacman");
    let _ = fs::remove_file(&helper);
    if rc == 126 || rc == 127 {
        report.push("✗ система: pkexec отменён".into());
        write_progress(100.0, "error", "pkexec отменён", (0.0, 100.0));
        return 1;
    }
    if rc != 0 {
        report.push(format!("✗ система (код {rc})"));
        write_progress(100.0, "error", "Ошибка pacman", (0.0, 100.0));
        return 1;
    }
    report.push("✓ снапшот + pacman -Syu".into());

    if util::which("paru") {
        let rc = stream_cmd("paru", &["-Sua", "--noconfirm", "--sudo", "pkexec"], 70.0, 15.0, "aur");
        report.push(if rc == 0 { "✓ AUR (paru)".into() } else { "✗ AUR (paru)".into() });
    } else if util::which("yay") {
        let rc = stream_cmd("yay", &["-Sua", "--noconfirm", "--sudo", "pkexec", "--sudoflags", ""], 70.0, 15.0, "aur");
        report.push(if rc == 0 { "✓ AUR (yay)".into() } else { "✗ AUR (yay)".into() });
    }
    if util::which("flatpak") {
        let rc = stream_cmd("flatpak", &["update", "-y", "--noninteractive"], 86.0, 8.0, "flatpak");
        report.push(if rc == 0 { "✓ flatpak".into() } else { "✗ flatpak".into() });
    }
    if util::which("fwupdmgr") {
        let _ = util::cmd_ok("fwupdmgr", &["refresh", "--force"]);
        let rc = stream_cmd("fwupdmgr", &["update", "-y", "--no-reboot-check"], 95.0, 4.0, "firmware");
        report.push(if rc == 0 || rc == 2 { "✓ прошивки".into() } else { "✗ прошивки".into() });
    }

    let ok = !report.iter().any(|r| r.starts_with('✗'));
    let txt = report.join("\n");
    log_msg(&format!("Итог «Обновить всё»:\n{txt}"), "INFO", true);
    write_progress(100.0, if ok { "done" } else { "error" }, if ok { "Готово" } else { "Есть ошибки" }, (0.0, 100.0));
    notify_upd(if ok { "🐾 Обновить всё: готово" } else { "🐾 Обновить всё: есть ошибки" }, &txt, !ok);
    if ok { 0 } else { 1 }
}

fn adopt_legacy() {
    if current_release().is_some() || !git_dir().join(".git").is_dir() {
        return;
    }
    let Ok(sha) = git_run(&["rev-parse", "HEAD"]) else { return };
    let sha = sha.trim();
    if sha.is_empty() { return; }
    let label = describe_sha(sha);
    let conf = read_conf();
    if let Ok((staging, final_dir, info)) = stage_release(sha, &label, &conf.channel) {
        let _ = fs::remove_dir_all(&final_dir);
        if fs::rename(&staging, &final_dir).is_ok() {
            save_deployed(&final_dir, true);
            switch_current(&final_dir);
            let ver = info.get("version").and_then(Value::as_str).unwrap_or(&label);
            let _ = fs::create_dir_all(state_root());
            let _ = fs::write(version_file(), format!("{ver}\n"));
            let mut hist = load_json(&history_path()).as_array().cloned().unwrap_or_default();
            hist.push(json!({
                "version": ver,
                "dir": final_dir.file_name().unwrap_or_default().to_string_lossy(),
                "sha": sha,
                "channel": conf.channel,
                "date": now_str(),
                "how": "установлено",
                "changes": [],
            }));
            save_json(&history_path(), &Value::Array(hist));
        }
    }
}

pub fn run(raw_args: &[String]) -> i32 {
    // Keep compatibility marker for older scripts checking for v2 updater
    let _marker = "furry-rice-updater-v2";
    let force = raw_args.iter().any(|a| a == "--force");
    let has_progress = raw_args.iter().any(|a| a == "--progress");
    let has_json = raw_args.iter().any(|a| a == "--json");
    let has_notify = raw_args.iter().any(|a| a == "--notify");
    let args: Vec<&str> = raw_args
        .iter()
        .map(String::as_str)
        .filter(|a| !matches!(*a, "--force" | "--yes" | "--progress" | "--json" | "--notify"))
        .collect();

    let cmd = args.first().copied().unwrap_or("--apply");
    match cmd {
        "-h" | "--help" => {
            println!(
                "\
🐾 furry-rice-update (Rust, furry-rice-updater-v2)

  furry-rice-update                 update rice (--apply)
  furry-rice-update --check         check GitHub for updates
  furry-rice-update --login         post-login health check + update check
  furry-rice-update --apply [REF]   stage → validate → deploy → 3-way merge
  furry-rice-update --all           rice + snapshot + pacman + AUR + flatpak + firmware
  furry-rice-update --rollback [V]  rollback to previous kept version
  furry-rice-update --channel stable|dev
  furry-rice-update --auto-apply on|off
  furry-rice-update --version       print version + channel
  furry-rice-update --status [--json]
  furry-rice-update --resolve <file> <mine|new|merge>
  furry-rice-update --log | --gui"
            );
            0
        }
        "--health-watch" => {
            QUIET.store(true, Ordering::Relaxed);
            health_watch()
        }
        "--version" => {
            let (ver, _) = current_version();
            println!("{ver} · {}", read_conf().channel);
            0
        }
        "--status" => cmd_status(has_json),
        "--log" => {
            if let Ok(txt) = fs::read_to_string(log_path()) {
                print!("{txt}");
            }
            0
        }
        "--gui" => {
            let _ = util::cmd_ok("qs", &["-c", "furry", "ipc", "call", "furry", "toggle", "update"]);
            0
        }
        "--channel" => {
            let Some(ch) = args.get(1).copied().filter(|c| *c == "stable" || *c == "dev") else {
                eprintln!("furry-rice-update --channel stable|dev");
                return 2;
            };
            let mut c = read_conf();
            c.channel = ch.to_string();
            write_conf(&c);
            log_msg(&format!("Канал обновлений: {ch}"), "INFO", true);
            0
        }
        "--auto-apply" => {
            let mut c = read_conf();
            c.auto_apply = if args.get(1).copied() == Some("on") { "yes".into() } else { "no".into() };
            write_conf(&c);
            log_msg(&format!("Автоприменение: {}", c.auto_apply), "INFO", true);
            0
        }
        "--resolve" => {
            if args.len() < 3 { return 2; }
            if resolve_conflict(args[1], args[2]) { 0 } else { 1 }
        }
        "--check" | "--auto" => {
            let _ = ensure_clone();
            adopt_legacy();
            cmd_check(force, cmd == "--auto" || !has_notify)
        }
        "--login" => {
            let h = load_json(&health_path());
            if let Some(prev) = h.get("prev").and_then(Value::as_str).filter(|s| !s.is_empty()) {
                let t = h.get("time").and_then(Value::as_f64).unwrap_or(0.0);
                if unix_secs() - t < 600.0 && Path::new(prev).is_dir() {
                    let ver = h.get("version").and_then(Value::as_str).unwrap_or("?");
                    let _ = fs::remove_file(health_path());
                    if apply_release_dir(Path::new(prev), "авто-откат", None, "", false, (0.0, 100.0)).is_ok() {
                        hold_set(ver);
                    }
                    notify_upd("🐾 Обновление откачено", &format!("Сессия упала после {ver}"), true);
                    return 0;
                }
            }
            thread::sleep(Duration::from_secs(20));
            cmd_check(false, true)
        }
        "--apply" => {
            PROGRESS_ON.store(true, Ordering::Relaxed);
            adopt_legacy();
            match cmd_apply(args.get(1).copied(), force, (0.0, 100.0)) {
                Ok(()) => 0,
                Err(e) => {
                    log_msg(&e, "ERROR", true);
                    write_progress(100.0, "error", &e[..e.len().min(120)], (0.0, 100.0));
                    notify_upd("🐾 Обновление не применено", &e, true);
                    1
                }
            }
        }
        "--rollback" => {
            PROGRESS_ON.store(true || has_progress, Ordering::Relaxed);
            match cmd_rollback(args.get(1).copied()) {
                Ok(()) => 0,
                Err(e) => {
                    log_msg(&e, "ERROR", true);
                    notify_upd("🐾 Откат не удался", &e, true);
                    1
                }
            }
        }
        "--all" => {
            let _ = ensure_clone();
            adopt_legacy();
            cmd_all()
        }
        _ => {
            eprintln!("furry-rice-update: unknown flag '{cmd}'");
            2
        }
    }
}
