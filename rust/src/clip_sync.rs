use crate::util;
use std::env;
use std::io::Write;
use std::process::{Command, Stdio};
use std::thread;
use std::time::Duration;

/// Lightweight bidirectional text clipboard sync between host Wayland and the isolated Sober sandbox.
/// Native Rust replacement for clip-sync.py (~2 MB RSS instead of ~25 MB Python).
fn get_text(runtime_dir: &str, display: &str) -> Option<String> {
    let types_out = Command::new("wl-paste")
        .arg("--list-types")
        .env("XDG_RUNTIME_DIR", runtime_dir)
        .env("WAYLAND_DISPLAY", display)
        .stderr(Stdio::null())
        .output()
        .ok()?;
    if !types_out.status.success() {
        return None;
    }
    let types = String::from_utf8_lossy(&types_out.stdout);
    let has_text = types.lines().any(|t| {
        t.starts_with("text/plain") || matches!(t, "UTF8_STRING" | "STRING" | "TEXT")
    });
    if !has_text {
        return None;
    }

    let paste = Command::new("wl-paste")
        .arg("--no-newline")
        .env("XDG_RUNTIME_DIR", runtime_dir)
        .env("WAYLAND_DISPLAY", display)
        .stderr(Stdio::null())
        .output()
        .ok()?;
    if paste.status.success() {
        Some(String::from_utf8_lossy(&paste.stdout).into_owned())
    } else {
        None
    }
}

fn set_text(runtime_dir: &str, display: &str, text: &str) {
    if let Ok(mut child) = Command::new("wl-copy")
        .env("XDG_RUNTIME_DIR", runtime_dir)
        .env("WAYLAND_DISPLAY", display)
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
    {
        if let Some(mut stdin) = child.stdin.take() {
            let _ = stdin.write_all(text.as_bytes());
        }
        let _ = child.wait();
    }
}

pub fn run(_args: &[String]) -> i32 {
    let host_display = env::var("HOST_WAYLAND_DISPLAY").unwrap_or_else(|_| "wayland-0".into());
    let sandbox_display =
        env::var("SANDBOX_WAYLAND_DISPLAY").unwrap_or_else(|_| "wayland-sober".into());
    let runtime_path = util::runtime_dir();
    let runtime_dir = runtime_path.to_string_lossy().into_owned();
    let sock_path = runtime_path.join(&sandbox_display);

    // Sync existing host clipboard into sandbox right away on startup
    let mut last_sandbox = get_text(&runtime_dir, &sandbox_display);
    let mut last_host: Option<String> = None;

    while sock_path.exists() {
        let cur_sandbox = get_text(&runtime_dir, &sandbox_display);
        if cur_sandbox.is_some() && cur_sandbox != last_sandbox && cur_sandbox != last_host {
            if let Some(ref txt) = cur_sandbox {
                set_text(&runtime_dir, &host_display, txt);
            }
            last_host = cur_sandbox.clone();
            last_sandbox = cur_sandbox;
        } else {
            let cur_host = get_text(&runtime_dir, &host_display);
            if cur_host.is_some() && cur_host != last_host && cur_host != last_sandbox {
                if let Some(ref txt) = cur_host {
                    set_text(&runtime_dir, &sandbox_display, txt);
                }
                last_sandbox = cur_host.clone();
                last_host = cur_host;
            }
        }
        thread::sleep(Duration::from_millis(350));
    }
    0
}
