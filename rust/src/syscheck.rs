use crate::{terraria, toml_fix, util};
use std::fs;
use std::path::Path;
use std::process::{Command, Stdio};

#[derive(Clone)]
struct Item {
    section: &'static str,
    level: &'static str, // "ok" | "warn" | "bad"
    message: String,
}

struct Report {
    items: Vec<Item>,
}

impl Report {
    fn new() -> Self {
        Self { items: Vec::new() }
    }
    fn ok(&mut self, section: &'static str, msg: impl Into<String>) {
        self.items.push(Item { section, level: "ok", message: msg.into() });
    }
    fn warn(&mut self, section: &'static str, msg: impl Into<String>) {
        self.items.push(Item { section, level: "warn", message: msg.into() });
    }
    fn bad(&mut self, section: &'static str, msg: impl Into<String>) {
        self.items.push(Item { section, level: "bad", message: msg.into() });
    }
    fn counts(&self) -> (usize, usize, usize) {
        let mut ok = 0;
        let mut warn = 0;
        let mut bad = 0;
        for it in &self.items {
            match it.level {
                "ok" => ok += 1,
                "warn" => warn += 1,
                _ => bad += 1,
            }
        }
        (ok, warn, bad)
    }
}

fn check_services(r: &mut Report) {
    let sys = util::cmd_stdout("systemctl", &["--failed", "--no-legend", "--plain"]).unwrap_or_default();
    let sys_lines: Vec<&str> = sys.lines().filter(|l| !l.trim().is_empty()).collect();
    if sys_lines.is_empty() {
        r.ok("Службы", "Системные юниты systemd: 0 упавших");
    } else {
        r.bad("Службы", format!("Упавших системных юнитов: {} ({})", sys_lines.len(), sys_lines[0]));
    }

    let usr = util::cmd_stdout("systemctl", &["--user", "--failed", "--no-legend", "--plain"]).unwrap_or_default();
    let usr_lines: Vec<&str> = usr.lines().filter(|l| !l.trim().is_empty()).collect();
    if usr_lines.is_empty() {
        r.ok("Службы", "Пользовательские юниты systemd: 0 упавших");
    } else {
        r.bad("Службы", format!("Упавших user-юнитов: {} ({})", usr_lines.len(), usr_lines[0]));
    }
}

fn check_kernel_and_gpu(r: &mut Report) {
    if let Some(rel) = util::cmd_stdout("uname", &["-r"]) {
        r.ok("Ядро", format!("Linux {rel}"));
    }
    if util::which("nvidia-smi") {
        if let Some(out) = util::cmd_stdout(
            "nvidia-smi",
            &["--query-gpu=name,driver_version,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"],
        ) {
            let p: Vec<&str> = out.split(',').map(str::trim).collect();
            if p.len() >= 5 {
                let temp: f64 = p[2].parse().unwrap_or(0.0);
                let msg = format!("{} (драйвер {}) · {:.0}°C · VRAM {} / {} МиБ", p[0], p[1], temp, p[3], p[4]);
                if temp >= 85.0 {
                    r.warn("GPU", msg);
                } else {
                    r.ok("GPU", msg);
                }
            }
        }
    }

    // CPU hwmon temp
    if let Ok(entries) = fs::read_dir("/sys/class/hwmon") {
        for e in entries.flatten() {
            let p = e.path();
            let name = fs::read_to_string(p.join("name")).unwrap_or_default();
            let n = name.trim();
            if matches!(n, "k10temp" | "coretemp" | "zenpower") {
                if let Ok(raw) = fs::read_to_string(p.join("temp1_input")) {
                    if let Ok(mc) = raw.trim().parse::<f64>() {
                        let c = mc / 1000.0;
                        let msg = format!("CPU ({n}): {c:.0}°C");
                        if c >= 85.0 {
                            r.warn("Температура", msg);
                        } else {
                            r.ok("Температура", msg);
                        }
                        break;
                    }
                }
            }
        }
    }
}

fn check_disk_and_mem(r: &mut Report) {
    if let Some(df) = util::cmd_stdout("df", &["-h", "--output=pcent,avail,size,target", "/"]) {
        if let Some(line) = df.lines().nth(1) {
            let p: Vec<&str> = line.split_whitespace().collect();
            if p.len() >= 3 {
                let pct: u32 = p[0].trim_end_matches('%').parse().unwrap_or(0);
                let msg = format!("Корень /: занято {} (свободно {} из {})", p[0], p[1], p[2]);
                if pct >= 90 {
                    r.bad("Диск", msg);
                } else if pct >= 80 {
                    r.warn("Диск", msg);
                } else {
                    r.ok("Диск", msg);
                }
            }
        }
    }

    if let Ok(mi) = fs::read_to_string("/proc/meminfo") {
        let get = |k: &str| -> u64 {
            mi.lines()
                .find(|l| l.starts_with(k))
                .and_then(|l| l.split_whitespace().nth(1))
                .and_then(|v| v.parse().ok())
                .unwrap_or(0)
        };
        let tot = get("MemTotal:");
        let avail = get("MemAvailable:");
        if tot > 0 {
            let used = tot.saturating_sub(avail);
            let pct = (used * 100) / tot;
            let msg = format!(
                "RAM: {:.1} / {:.1} ГиБ ({pct}%)",
                used as f64 / 1048576.0,
                tot as f64 / 1048576.0
            );
            if pct >= 92 {
                r.warn("Память", msg);
            } else {
                r.ok("Память", msg);
            }
        }
    }
}

fn check_desktop(r: &mut Report) {
    if util::which("niri") {
        let ok = util::cmd_ok("niri", &["validate"]);
        if ok {
            r.ok("Niri", "Конфиг ~/.config/niri/config.kdl валиден");
        } else {
            r.bad("Niri", "Ошибка валидации ~/.config/niri/config.kdl (проверь: niri validate)");
        }
    }

    for (proc_name, label) in [
        ("niri", "Композитор Niri"),
        ("noctalia", "Оболочка Noctalia (обои и палитра)"),
        ("qs", "QML-оболочка Quickshell (furry)"),
        ("pipewire", "Звуковой сервер PipeWire"),
    ] {
        if util::cmd_ok("pgrep", &["-x", proc_name]) {
            r.ok("Рабочий стол", format!("{label} работает"));
        } else {
            r.warn("Рабочий стол", format!("{label} не запущен"));
        }
    }

    // Check duplicate qs instances
    if let Some(pids) = util::cmd_stdout("pgrep", &["-x", "qs"]) {
        let count = pids.lines().filter(|l| !l.trim().is_empty()).count();
        if count > 1 {
            r.warn("Рабочий стол", format!("Запущено {count} копий qs — возможна двойная панель"));
        }
    }

    // Check required tools
    for tool in ["kitty", "fish", "ffmpeg", "yt-dlp", "mpvpaper", "wl-copy", "grim"] {
        if util::which(tool) {
            r.ok("Инструменты", format!("{tool} установлен"));
        } else {
            r.warn("Инструменты", format!("{tool} не найден в PATH"));
        }
    }
}

fn check_journal_and_crashes(r: &mut Report) {
    let harmless = [
        "dbus.properties",
        "StatusNotifierItem",
        "no default config other",
        "Wrap-deformer",
        "Inhibiting other than idle",
        "Failed to associate portal window",
    ];
    if let Some(out) = util::cmd_stdout("journalctl", &["--user", "-b", "-p", "err", "--no-pager", "-n", "40", "-o", "cat"]) {
        let errs: Vec<&str> = out
            .lines()
            .filter(|l| !l.trim().is_empty() && !harmless.iter().any(|h| l.contains(h)))
            .collect();
        if errs.is_empty() {
            r.ok("Журнал", "Критических ошибок в пользовательском журнале нет");
        } else {
            r.warn("Журнал", format!("Ошибок в журнале: {} (последняя: {})", errs.len(), errs.last().unwrap_or(&"")));
        }
    }

    if util::which("coredumpctl") {
        let out = Command::new("coredumpctl")
            .args(["list", "--since", "today", "--no-pager", "--no-legend"])
            .stderr(Stdio::null())
            .output()
            .ok();
        let count = out
            .filter(|o| o.status.success())
            .map(|o| String::from_utf8_lossy(&o.stdout).lines().filter(|l| !l.trim().is_empty()).count())
            .unwrap_or(0);
        if count == 0 {
            r.ok("Падения", "Сегодня без coredump-падений");
        } else {
            r.warn("Падения", format!("За сегодня зафиксировано падений: {count}"));
        }
    }
}

fn check_network_and_packages(r: &mut Report, quick: bool) {
    if let Some(out) = util::cmd_stdout("ip", &["-4", "-o", "addr", "show", "scope", "global"]) {
        let first = out.lines().next().unwrap_or("");
        if !first.is_empty() {
            let p: Vec<&str> = first.split_whitespace().collect();
            let iface = p.get(1).copied().unwrap_or("net");
            let addr = p.get(3).copied().unwrap_or("");
            r.ok("Сеть", format!("Активный интерфейс {iface} ({addr})"));
        } else {
            r.warn("Сеть", "Нет глобального IPv4 адреса");
        }
    }

    if !quick {
        if util::which("checkupdates") {
            let n = util::cmd_stdout("checkupdates", &[])
                .map(|s| s.lines().filter(|l| !l.trim().is_empty()).count())
                .unwrap_or(0);
            if n == 0 {
                r.ok("Пакеты", "Система полностью обновлена (pacman)");
            } else {
                r.warn("Пакеты", format!("Доступно обновлений pacman: {n}"));
            }
        }
        if let Some(orphans) = util::cmd_stdout("pacman", &["-Qtdq"]) {
            let n = orphans.lines().filter(|l| !l.trim().is_empty()).count();
            if n == 0 {
                r.ok("Пакеты", "Сиротских пакетов нет");
            } else {
                r.warn("Пакеты", format!("Найдено сиротских пакетов: {n}"));
            }
        }
    }

    if util::which("flatpak") {
        let n = util::cmd_stdout("flatpak", &["list", "--app", "--columns=application"])
            .map(|s| s.lines().filter(|l| !l.trim().is_empty()).count())
            .unwrap_or(0);
        r.ok("Flatpak", format!("Установлено приложений Flatpak: {n}"));
    }

    let sandbox = util::cfg_dir().join("labwc/sober-sandbox");
    if sandbox.is_dir() {
        r.ok("Песочница", "Конфиг песочницы Roblox (Sober) на месте");
    }
}

fn check_terraria_and_toml(report: &mut Report) {
    let cfg = util::cfg_dir();
    let ncfg = cfg.join("noctalia/config.toml");
    if ncfg.is_file() {
        match toml_fix::repair_file(&ncfg, true) {
            Ok(rep) if rep.duplicates.is_empty() && rep.syntax_errors.is_empty() => {
                report.ok("Noctalia", "Конфиг ~/.config/noctalia/config.toml валиден (0 дубликатов)");
            }
            Ok(rep) => {
                let mut msg = rep.duplicates;
                msg.extend(rep.syntax_errors);
                report.bad(
                    "Noctalia",
                    format!("Ошибки в config.toml ({}); исправить: furry-rice-rs toml-fix", msg.join("; ")),
                );
            }
            Err(e) => report.bad("Noctalia", format!("Не удалось прочитать config.toml: {e}")),
        }
    }

    let (ok_sp, total_sp) = terraria::count_valid_sprites();
    if ok_sp == total_sp {
        report.ok("Terraria v4", format!("Пиксельные спрайты и боссы: {ok_sp}/{total_sp}"));
    } else {
        report.warn("Terraria v4", format!("Спрайтов Terraria: {ok_sp}/{total_sp}"));
    }

    let missing_fonts = terraria::check_pixel_fonts();
    if missing_fonts.is_empty() {
        report.ok("Terraria v4", "Пиксельные шрифты (Pixelify Sans, Press Start 2P, Terminess) активны");
    } else {
        report.warn("Terraria v4", format!("Отсутствуют шрифты: {}", missing_fonts.join(", ")));
    }
}

pub fn run(args: &[String]) -> i32 {
    if args.iter().any(|a| a == "-h" || a == "--help") {
        println!(
            "\
🐾 system-check (Rust) — native system diagnostics for Furry Rice

  system-check            open QML diagnostics panel (or run CLI if --cli/--quick/--json)
  system-check --cli      terminal report (+ saves ~/.cache/system-check/latest.txt)
  system-check --quick    fast check without slow package checks
  system-check --json     JSON output for QML SysCheckPanel
  system-check --notify   also send desktop notification"
        );
        return 0;
    }

    let json = args.iter().any(|a| a == "--json");
    let quick = args.iter().any(|a| a == "--quick");
    let notify = args.iter().any(|a| a == "--notify");
    let cli = args.iter().any(|a| a == "--cli") || json || quick || notify;

    if !cli && util::cmd_ok("pgrep", &["-x", "qs"]) {
        if util::cmd_ok("qs", &["-c", "furry", "ipc", "call", "furry", "toggle", "syscheck"]) {
            return 0;
        }
    }

    let mut report = Report::new();
    check_services(&mut report);
    check_kernel_and_gpu(&mut report);
    check_disk_and_mem(&mut report);
    check_desktop(&mut report);
    check_terraria_and_toml(&mut report);
    check_journal_and_crashes(&mut report);
    check_network_and_packages(&mut report, quick);

    let (ok, warn, bad) = report.counts();

    if json {
        print!("{{\"ok\":{ok},\"warn\":{warn},\"bad\":{bad},\"items\":[");
        for (i, it) in report.items.iter().enumerate() {
            if i > 0 {
                print!(",");
            }
            print!(
                "{{\"section\":\"{}\",\"level\":\"{}\",\"message\":\"{}\"}}",
                util::json_escape(it.section),
                it.level,
                util::json_escape(&it.message)
            );
        }
        println!("]}}");
        return if bad > 0 { 1 } else { 0 };
    }

    let mut plain = String::new();
    for it in &report.items {
        let (col, tag) = match it.level {
            "ok" => ("\x1b[32m", "OK  "),
            "warn" => ("\x1b[33m", "WARN"),
            _ => ("\x1b[31m", "BAD "),
        };
        println!("{col}[{tag}]\x1b[0m \x1b[1m{:14}\x1b[0m {}", it.section, it.message);
        plain.push_str(&format!("[{tag}] {:14} {}\n", it.section, it.message));
    }
    let summary = format!("Итог: OK={ok}  WARN={warn}  BAD={bad}");
    println!("\n🐾 {summary}");
    plain.push_str(&format!("\n{summary}\n"));

    let out_dir = util::cache_dir().join("system-check");
    if Path::new(&out_dir).exists() || fs::create_dir_all(&out_dir).is_ok() {
        let _ = fs::write(out_dir.join("latest.txt"), plain);
    }
    if notify {
        util::notify("🩺 Проверка системы", &summary);
    }
    if bad > 0 { 1 } else { 0 }
}
