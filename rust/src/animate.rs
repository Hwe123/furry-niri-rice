use crate::util;
use std::collections::HashSet;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use std::time::{Duration, SystemTime};

const VERSION: &str = "2";
const P: &str = "2*PI*n/240";

const STYLES: &[(&str, (&str, &str, &str))] = &[
    ("01-twilight-furry-street", ("rain", "panx", "flicker")),
    ("02-cyber-cat-bedroom", ("bokeh", "drift", "hue")),
    ("03-cozy-raccoon-room", ("snow", "zoom", "flicker")),
    ("04-campfire-fox-friends", ("sparks", "zoom", "flicker")),
    ("05-greenhouse-raccoon", ("fireflies", "panx", "none")),
    ("06-furry-cozy-cafe", ("bokeh", "tilt", "pulse")),
    ("37-anime-jojo", ("sparks", "drift", "hue")),
    ("38-anime-naruto", ("petals", "panx", "pulse")),
    ("39-anime-one-piece", ("stars", "zoom", "pulse")),
    ("40-anime-bleach", ("ash", "zoom", "flicker")),
    ("41-anime-made-in-abyss", ("fireflies", "drift", "pulse")),
    ("42-anime-attack-on-titan", ("ash", "zoom", "flicker")),
    ("43-anime-demon-slayer", ("snow", "drift", "flicker")),
    ("44-anime-jujutsu-kaisen", ("glitch", "zoom", "hue")),
    ("45-anime-chainsaw-man", ("sparks", "drift", "flicker")),
    ("46-anime-cyberpunk-edgerunners", ("stars", "zoom", "pulse")),
    ("47-anime-evangelion", ("bokeh", "panx", "pulse")),
    ("48-anime-death-note", ("rain", "still", "flicker")),
    ("49-anime-berserk", ("sparks", "zoom", "flicker")),
    ("50-anime-solo-leveling", ("sparks", "zoom", "pulse")),
    ("51-anime-tokyo-ghoul", ("bokeh", "drift", "hue")),
    ("52-anime-hunter-x-hunter", ("glitch", "zoom", "flicker")),
    ("53-anime-fullmetal-alchemist", ("fireflies", "panx", "pulse")),
    ("54-anime-frieren", ("petals", "drift", "pulse")),
    ("55-anime-your-name", ("stars", "drift", "pulse")),
    ("56-anime-dragon-ball", ("ash", "zoom", "flicker")),
];

const KEYWORDS: &[(&str, &str)] = &[
    ("rain", "rain"), ("street", "rain"), ("city", "rain"),
    ("snow", "snow"), ("winter", "snow"), ("cozy", "snow"), ("room", "snow"),
    ("glitch", "glitch"), ("neon", "glitch"), ("circuit", "scan"), ("cyber", "scan"),
    ("forest", "fireflies"), ("garden", "fireflies"), ("green", "fireflies"),
    ("fire", "sparks"), ("camp", "sparks"), ("smoke", "ash"),
    ("rose", "petals"), ("flower", "petals"), ("sakura", "petals"),
    ("star", "stars"), ("night", "stars"), ("space", "stars"),
    ("cafe", "bokeh"), ("light", "bokeh"),
];

const EFFECTS: &[&str] = &[
    "sparks", "snow", "rain", "fireflies", "glitch", "petals",
    "fireworks", "ash", "bokeh", "scan", "stars",
];

fn pick_style(name: &str) -> (&'static str, &'static str, &'static str) {
    if let Some((_, s)) = STYLES.iter().find(|(k, _)| *k == name) {
        return *s;
    }
    let h: usize = name.chars().map(|c| c as usize).sum();
    let low = name.to_ascii_lowercase();
    let fx = KEYWORDS
        .iter()
        .find(|(k, _)| low.contains(k))
        .map(|(_, e)| *e)
        .unwrap_or(EFFECTS[h % EFFECTS.len()]);
    let cams = ["drift", "zoom", "panx", "tilt"];
    let lights = ["none", "flicker", "pulse", "hue"];
    (fx, cams[(h / 7) % 4], lights[(h / 3) % 4])
}

fn camera_vf(cam: &str) -> String {
    match cam {
        "panx" => format!("scale=2016:1134:flags=lanczos,crop=1920:1080:x='48+47*sin({P})':y=27"),
        "tilt" => format!("scale=2016:1134:flags=lanczos,crop=1920:1080:x=48:y='27+26*sin({P})'"),
        "still" => "scale=1920:1080:flags=lanczos".to_string(),
        "zoom" => format!("scale=2016:1134:flags=lanczos,scale=w='trunc((1920+110*(1-cos({P}))/2)/2)*2':h=-2:eval=frame,crop=1920:1080"),
        _ => format!("scale=2016:1134:flags=lanczos,crop=1920:1080:x='48+46*sin({P})':y='27+25*cos({P})'"),
    }
}

fn light_vf(light: &str) -> String {
    match light {
        "flicker" => format!(",eq=brightness='0.02*sin({P}*7)+0.012*sin({P}*13)':eval=frame"),
        "pulse" => format!(",eq=saturation='1.08+0.12*sin({P}*2)':brightness='0.015*sin({P}*2)':eval=frame"),
        "hue" => format!(",hue=h='10*sin({P})'"),
        _ => String::new(),
    }
}

fn wait_if_gaming(rt: &Path) {
    while rt.join("furry-rice-gamemode").exists() || rt.join("furry-rice-live.game").exists() {
        thread::sleep(Duration::from_secs(5));
    }
}

fn make_one(still: &Path, dst: &Path, threads: usize, low_io: bool) -> bool {
    let name = util::stem(dst);
    let (fx, cam, light) = pick_style(&name);
    let k = match fx {
        "rain" | "scan" => 0.8,
        "bokeh" => 0.75,
        _ => 1.0,
    };
    let (ar, ag, ab) = util::accent_rgb(still);
    let r = (ar * k * 1000.0).round() / 1000.0;
    let g = (ag * k * 1000.0).round() / 1000.0;
    let b = (ab * k * 1000.0).round() / 1000.0;

    let tmp = dst.with_extension("part.mp4");
    let base = format!("{}{}", camera_vf(cam), light_vf(light));
    let fxfile = util::assets_dir()
        .map(|a| a.join(format!("fx-{fx}.mp4")))
        .filter(|p| p.is_file());

    let mut cmd = if low_io && util::which("ionice") {
        let mut c = Command::new("ionice");
        c.args(["-c", "3", "nice", "-n", "19", "ffmpeg"]);
        c
    } else if low_io && util::which("nice") {
        let mut c = Command::new("nice");
        c.args(["-n", "19", "ffmpeg"]);
        c
    } else {
        Command::new("ffmpeg")
    };

    cmd.args(["-hide_banner", "-loglevel", "error", "-y", "-loop", "1", "-framerate", "30", "-t", "8", "-i"])
        .arg(still);

    if let Some(fxf) = fxfile {
        let fc = format!(
            "[0:v]{base},format=gbrp[bg];[1:v]format=gbrp,colorchannelmixer=rr={r}:rg=0:rb=0:gr=0:gg={g}:gb=0:br=0:bg=0:bb={b}[fx];[bg][fx]blend=all_mode=screen,format=yuv420p"
        );
        cmd.arg("-i").arg(fxf).args(["-filter_complex", &fc]);
    } else {
        cmd.args(["-vf", &format!("{base},format=yuv420p")]);
    }

    let ok = cmd
        .args([
            "-t", "8", "-r", "30", "-threads", &threads.to_string(),
            "-c:v", "libx264", "-crf", "26", "-preset", "veryfast", "-movflags", "+faststart",
        ])
        .arg(&tmp)
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
        && tmp.metadata().map(|m| m.len() > 10_000).unwrap_or(false);

    if ok {
        let _ = fs::rename(&tmp, dst);
        true
    } else {
        let _ = fs::remove_file(&tmp);
        false
    }
}

struct PidLock(PathBuf);
impl Drop for PidLock {
    fn drop(&mut self) {
        let _ = fs::remove_file(&self.0);
    }
}

fn acquire_lock(path: PathBuf) -> Option<PidLock> {
    if let Ok(pid_txt) = fs::read_to_string(&path) {
        if let Ok(pid) = pid_txt.trim().parse::<u32>() {
            if Path::new(&format!("/proc/{pid}")).exists() {
                return None;
            }
        }
        let _ = fs::remove_file(&path);
    }
    let mut f = OpenOptions::new().write(true).create_new(true).open(&path).ok()?;
    let _ = writeln!(f, "{}", std::process::id());
    Some(PidLock(path))
}

pub fn run(args: &[String]) -> i32 {
    if args.iter().any(|a| a == "-h" || a == "--help" || a == "help") {
        println!(
            "\
🐾 furry-rice-animate (Rust) — turn every wallpaper into a seamless 8 s live wallpaper

  furry-rice-animate            render missing videos in background (low priority)
  furry-rice-animate --force    remake all videos
  furry-rice-animate --quiet    no notification at the end
  furry-rice-animate --only N   only wallpaper named N (without extension)"
        );
        return 0;
    }

    let mut force = args.iter().any(|a| a == "--force");
    let quiet = args.iter().any(|a| a == "--quiet");
    let only = args
        .windows(2)
        .find(|w| w[0] == "--only")
        .map(|w| w[1].clone())
        .unwrap_or_default();

    let walls = util::home_dir().join("Pictures/Wallpapers/Furry");
    let out = util::home_dir().join("Pictures/Wallpapers/Live/anim");
    let rt = util::runtime_dir();
    let _ = fs::create_dir_all(&out);

    let lock_path = rt.join(if only.is_empty() {
        "furry-rice-animate.pid"
    } else {
        "furry-rice-animate-only.pid"
    });
    let Some(_guard) = acquire_lock(lock_path) else {
        println!("уже работает");
        return 0;
    };

    let mut stills: Vec<PathBuf> = fs::read_dir(&walls)
        .into_iter()
        .flatten()
        .filter_map(|e| e.ok().map(|e| e.path()))
        .filter(|p| p.is_file() && util::is_image_ext(p))
        .collect();
    stills.sort();

    let names: HashSet<String> = stills.iter().map(|p| util::stem(p)).collect();
    if !only.is_empty() {
        stills.retain(|p| util::stem(p) == only);
    } else {
        // Delete orphaned videos whose source wallpaper was removed
        for entry in fs::read_dir(&out).into_iter().flatten().flatten() {
            let p = entry.path();
            if p.extension().and_then(|e| e.to_str()) == Some("mp4") && !names.contains(&util::stem(&p)) {
                let _ = fs::remove_file(p);
            }
        }
    }

    let vfile = out.join(".version");
    let old_ver = fs::read_to_string(&vfile).unwrap_or_default().trim().to_string();
    if old_ver != VERSION && only.is_empty() {
        force = true;
    }

    let mut todo = Vec::new();
    for src in stills {
        let dst = out.join(format!("{}.mp4", util::stem(&src)));
        let stale = if force || !dst.exists() {
            true
        } else {
            let sm = src.metadata().and_then(|m| m.modified()).unwrap_or(SystemTime::UNIX_EPOCH);
            let dm = dst.metadata().and_then(|m| m.modified()).unwrap_or(SystemTime::UNIX_EPOCH);
            dm < sm
        };
        if stale {
            todo.push((src, dst));
        }
    }

    let playing = fs::read_to_string(rt.join("furry-rice-live.playing"))
        .unwrap_or_default()
        .trim()
        .to_string();
    let live_bin = util::bin_dir().join("furry-rice-live");
    let mut done = 0usize;
    let total = todo.len();

    for (idx, (src, dst)) in todo.into_iter().enumerate() {
        if only.is_empty() {
            wait_if_gaming(&rt);
        }
        println!("[{}/{}] {}", idx + 1, total, src.file_name().unwrap_or_default().to_string_lossy());
        let ok = make_one(&src, &dst, if only.is_empty() { 2 } else { 4 }, only.is_empty());
        if ok {
            done += 1;
            if dst.to_string_lossy() == playing && live_bin.is_file() {
                let _ = Command::new(&live_bin)
                    .arg("reload")
                    .stdout(Stdio::null())
                    .stderr(Stdio::null())
                    .status();
            }
        }
    }

    if only.is_empty() {
        let _ = fs::write(&vfile, format!("{VERSION}\n"));
    }
    if done > 0 && !quiet {
        util::notify(&format!("🎞 Анимировано обоев: {done}"), "Выбор: 🧩 → 🎞 Живые обои (Mod+Ctrl+V)");
    }
    0
}
