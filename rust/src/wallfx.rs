use crate::util;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

const P: &str = "2*PI*n/240";
const OVERSCAN: &str = "scale=2048:1152:force_original_aspect_ratio=increase:flags=lanczos,crop=2048:1152";

struct FxSpec {
    id: &'static str,
    overlays: &'static [&'static str],
    post_vf: &'static str,
    extra: Option<&'static str>,
}

const FX_SPECS: &[FxSpec] = &[
    FxSpec { id: "rain",         overlays: &["rain"],                  post_vf: "", extra: None },
    FxSpec { id: "storm",        overlays: &["rain", "rain"],          post_vf: "eq=brightness='0.14*gt(sin(2*PI*n/240*5+0.4)*sin(2*PI*n/240*17),0.86)':eval=frame", extra: None },
    FxSpec { id: "neon_rain",    overlays: &["rain", "bokeh"],         post_vf: "", extra: None },
    FxSpec { id: "blood_rain",   overlays: &["rain", "glitch"],        post_vf: "", extra: None },
    FxSpec { id: "snow",         overlays: &["snow"],                  post_vf: "", extra: None },
    FxSpec { id: "blizzard",     overlays: &["snow"],                  post_vf: "", extra: Some("fast2x") },
    FxSpec { id: "frost_stars",  overlays: &["snow", "stars"],         post_vf: "", extra: None },
    FxSpec { id: "winter_bokeh", overlays: &["snow", "bokeh"],         post_vf: "", extra: None },
    FxSpec { id: "sparks",       overlays: &["sparks"],                post_vf: "", extra: None },
    FxSpec { id: "inferno",      overlays: &["sparks", "ash"],         post_vf: "eq=saturation=1.18:contrast=1.08", extra: None },
    FxSpec { id: "embers_glow",  overlays: &["sparks", "bokeh"],       post_vf: "", extra: None },
    FxSpec { id: "fireflies",    overlays: &["fireflies"],             post_vf: "", extra: None },
    FxSpec { id: "enchanted",    overlays: &["fireflies", "stars"],    post_vf: "", extra: None },
    FxSpec { id: "glitch",       overlays: &["glitch"],                post_vf: "", extra: None },
    FxSpec { id: "rgb_glitch",   overlays: &["glitch"],                post_vf: "rgbashift=rh=6:bh=-6:rv=-2:bv=2", extra: None },
    FxSpec { id: "speed_glitch", overlays: &["glitch"],                post_vf: "rgbashift=rh=8:bh=-8", extra: Some("fast2x") },
    FxSpec { id: "vhs",          overlays: &[],                        post_vf: "rgbashift=rh=5:bh=-5,noise=alls=14:allf=t+u,drawgrid=w=0:h=4:t=1:c=black@0.22,vignette=PI/4", extra: None },
    FxSpec { id: "crt",          overlays: &[],                        post_vf: "drawgrid=w=0:h=3:t=1:c=black@0.32,rgbashift=rh=2:bh=-2,vignette=PI/3.5", extra: None },
    FxSpec { id: "hologram",     overlays: &["scan"],                  post_vf: "drawgrid=w=0:h=4:t=1:c=cyan@0.18,rgbashift=rh=4:bh=-4", extra: None },
    FxSpec { id: "petals",       overlays: &["petals"],                post_vf: "", extra: None },
    FxSpec { id: "sakura_dream", overlays: &["petals", "bokeh"],       post_vf: "", extra: None },
    FxSpec { id: "sakura_wind",  overlays: &["petals", "fireflies"],   post_vf: "", extra: Some("fast2x") },
    FxSpec { id: "fireworks",    overlays: &["fireworks"],             post_vf: "", extra: None },
    FxSpec { id: "festival",     overlays: &["fireworks", "sparks"],   post_vf: "", extra: None },
    FxSpec { id: "ash",          overlays: &["ash"],                   post_vf: "", extra: None },
    FxSpec { id: "fallout",      overlays: &["ash"],                   post_vf: "noise=alls=10:allf=t,vignette=PI/4", extra: None },
    FxSpec { id: "bokeh",        overlays: &["bokeh"],                 post_vf: "", extra: None },
    FxSpec { id: "dream_glow",   overlays: &["bokeh"],                 post_vf: "", extra: Some("bloom") },
    FxSpec { id: "scan",         overlays: &["scan"],                  post_vf: "", extra: None },
    FxSpec { id: "stars",        overlays: &["stars"],                 post_vf: "", extra: None },
    FxSpec { id: "galaxy",       overlays: &["stars", "fireflies"],    post_vf: "", extra: Some("bloom") },
    FxSpec { id: "aurora",       overlays: &["stars"],                 post_vf: "hue=h='35*sin(2*PI*n/240)':s=1.22", extra: None },
    FxSpec { id: "neon_edges",   overlays: &[],                        post_vf: "", extra: Some("edges") },
    FxSpec { id: "prism",        overlays: &["stars"],                 post_vf: "rgbashift=rh=10:rv=4:bh=-10:bv=-4", extra: None },
    FxSpec { id: "film_grain",   overlays: &[],                        post_vf: "noise=alls=12:allf=t+u,vignette=PI/4", extra: None },
    FxSpec { id: "spotlight",    overlays: &[],                        post_vf: "vignette=angle='PI/3.2+0.12*sin(2*PI*n/240)':eval=frame", extra: None },
    FxSpec { id: "mirror",       overlays: &["bokeh"],                 post_vf: "", extra: Some("mirror") },
    FxSpec { id: "pixel_arcade", overlays: &[],                        post_vf: "scale=320:180:flags=neighbor,scale=1920:1080:flags=neighbor,drawgrid=w=0:h=4:t=1:c=black@0.25", extra: None },
    FxSpec { id: "none",         overlays: &[],                        post_vf: "", extra: None },
];

fn camera_vf(cam: &str) -> String {
    match cam {
        "panx" => format!("{OVERSCAN},crop=1920:1080:x='64+60*sin({P})':y=36"),
        "tilt" => format!("{OVERSCAN},crop=1920:1080:x=64:y='36+34*sin({P})'"),
        "orbit" => format!("{OVERSCAN},crop=1920:1080:x='64+50*cos({P})':y='36+30*sin({P})'"),
        "sway" => format!("{OVERSCAN},crop=1920:1080:x='64+42*sin({P}*2)':y='36+18*sin({P})'"),
        "shake" => format!("{OVERSCAN},crop=1920:1080:x='64+10*sin({P}*11)+6*cos({P}*17)':y='36+8*sin({P}*13)'"),
        "still" => "scale=1920:1080:force_original_aspect_ratio=increase:flags=lanczos,crop=1920:1080".to_string(),
        "zoom" => format!("{OVERSCAN},scale=w='trunc((1920+120*(1-cos({P}))/2)/2)*2':h=-2:eval=frame,crop=1920:1080"),
        "zoom_out" => format!("{OVERSCAN},scale=w='trunc((2040-120*(1-cos({P}))/2)/2)*2':h=-2:eval=frame,crop=1920:1080"),
        _ => format!("{OVERSCAN},crop=1920:1080:x='64+58*sin({P})':y='36+32*cos({P})'"),
    }
}

fn light_vf(light: &str) -> String {
    match light {
        "flicker" => format!(",eq=brightness='0.022*sin({P}*7)+0.014*sin({P}*13)':eval=frame"),
        "pulse" => format!(",eq=saturation='1.08+0.14*sin({P}*2)':brightness='0.018*sin({P}*2)':eval=frame"),
        "hue" => format!(",hue=h='14*sin({P})'"),
        "rainbow" => ",hue=h='360*n/240'".to_string(),
        "breathe" => format!(",eq=brightness='0.06*sin({P})':eval=frame"),
        "strobe" => format!(",eq=brightness='0.09*gt(sin({P}*8),0.75)':eval=frame"),
        "cyber_glow" => format!(",eq=contrast='1.08+0.10*sin({P}*2)':saturation='1.12+0.15*cos({P}*2)':eval=frame"),
        _ => String::new(),
    }
}

pub fn filter_vf(flt: &str) -> &'static str {
    match flt {
        "neon" => "eq=contrast=1.18:saturation=1.45:brightness=0.02",
        "crimson" => "colorchannelmixer=rr=1.24:rg=0.08:rb=0.05:gr=0.0:gg=0.70:gb=0.05:br=0.05:bg=0.0:bb=0.76,eq=contrast=1.14:saturation=1.22",
        "blood_noir" => "colorchannelmixer=rr=1.30:rg=0.0:rb=0.0:gr=0.0:gg=0.45:gb=0.0:br=0.0:bg=0.0:bb=0.48,eq=contrast=1.32:brightness=-0.06",
        "cyber" => "colorchannelmixer=rr=0.80:rg=0.0:rb=0.12:gr=0.0:gg=1.04:gb=0.14:br=0.08:bg=0.10:bb=1.28,eq=contrast=1.15:saturation=1.25",
        "synthwave" => "colorchannelmixer=rr=1.18:rg=0.0:rb=0.16:gr=0.0:gg=0.78:gb=0.08:br=0.18:bg=0.0:bb=1.24,eq=contrast=1.16:saturation=1.30",
        "vaporwave" => "colorchannelmixer=rr=1.06:rg=0.08:rb=0.16:gr=0.04:gg=0.98:gb=0.14:br=0.14:bg=0.10:bb=1.18,eq=brightness=0.04:saturation=1.15",
        "matrix" => "colorchannelmixer=rr=0.62:rg=0.05:rb=0.0:gr=0.10:gg=1.24:gb=0.08:br=0.0:bg=0.05:bb=0.68,eq=contrast=1.14",
        "toxic" => "colorchannelmixer=rr=0.92:rg=0.16:rb=0.0:gr=0.12:gg=1.28:gb=0.0:br=0.0:bg=0.0:bb=0.55,eq=contrast=1.18:saturation=1.35",
        "sunset" => "colorchannelmixer=rr=1.22:rg=0.10:rb=0.0:gr=0.06:gg=0.96:gb=0.0:br=0.0:bg=0.0:bb=0.72,eq=contrast=1.12:saturation=1.22",
        "golden" => "colorchannelmixer=rr=1.16:rg=0.12:rb=0.02:gr=0.06:gg=1.04:gb=0.02:br=0.0:bg=0.04:bb=0.80,eq=brightness=0.03:saturation=1.15",
        "sakura" => "colorchannelmixer=rr=1.18:rg=0.08:rb=0.10:gr=0.05:gg=0.92:gb=0.08:br=0.12:bg=0.06:bb=1.08,eq=brightness=0.03:saturation=1.18",
        "amethyst" => "colorchannelmixer=rr=1.06:rg=0.0:rb=0.18:gr=0.0:gg=0.78:gb=0.08:br=0.16:bg=0.0:bb=1.26,eq=contrast=1.12:saturation=1.20",
        "arctic" => "colorchannelmixer=rr=0.78:rg=0.05:rb=0.12:gr=0.04:gg=1.04:gb=0.12:br=0.08:bg=0.12:bb=1.24,eq=brightness=0.03:contrast=1.08",
        "emerald" => "colorchannelmixer=rr=0.68:rg=0.04:rb=0.04:gr=0.04:gg=1.16:gb=0.12:br=0.02:bg=0.12:bb=1.02,eq=contrast=1.12:saturation=1.18",
        "noir" => "hue=s=0,eq=contrast=1.30:brightness=-0.04",
        "silver" => "hue=s=0,eq=contrast=1.12:brightness=0.06",
        "vintage" => "colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131,eq=contrast=1.08:saturation=0.85",
        "polaroid" => "colorchannelmixer=rr=1.08:rg=0.06:rb=0.0:gr=0.02:gg=1.02:gb=0.04:br=0.04:bg=0.08:bb=0.88,eq=contrast=1.14:saturation=0.90,vignette=PI/4",
        "thermal" => "hue=s=0,pseudocolor=preset=inferno",
        "nightvision" => "hue=s=0,colorchannelmixer=rr=0.18:gg=1.35:bb=0.22,eq=contrast=1.22,vignette=PI/3.5",
        "invert" => "negate",
        "rgb_split" => "rgbashift=rh=7:bh=-7:rv=2:bv=-2,eq=contrast=1.12:saturation=1.22",
        "comic_edge" => "edgedetect=low=0.08:high=0.25:mode=colormix,eq=contrast=1.25:saturation=1.45",
        "dream_soft" => "gblur=sigma=2.2,eq=brightness=0.04:saturation=1.18:contrast=1.06",
        "blur" => "gblur=sigma=8",
        "heavy_blur" => "gblur=sigma=18",
        "dark" => "eq=brightness=-0.12:contrast=1.10:saturation=0.92",
        "vignette" => "eq=contrast=1.12:saturation=1.08,vignette=PI/3.5",
        "pixel" => "scale=iw/6:ih/6:flags=neighbor,scale=iw*6:ih*6:flags=neighbor",
        _ => "",
    }
}

fn gain(ov: &str) -> f64 {
    match ov {
        "rain" | "scan" => 0.85,
        "bokeh" => 0.78,
        _ => 1.0,
    }
}

fn sync_theme_to_wallpaper() {
    let style_file = util::cfg_dir().join("furry-rice/style");
    let cur = fs::read_to_string(&style_file)
        .unwrap_or_else(|_| "wallpaper".into())
        .trim()
        .to_string();
    if cur == "wallpaper" {
        return;
    }
    let color_bin = util::bin_dir().join("furry-rice-color");
    if color_bin.is_file() {
        let _ = Command::new(&color_bin)
            .arg("wallpaper")
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
    } else if util::cmd_ok("pgrep", &["-x", "noctalia"]) {
        let _ = util::cmd_ok("noctalia", &["msg", "color-scheme-set", "wallpaper", "vibrant"]);
        let _ = util::cmd_ok("noctalia", &["msg", "templates-apply"]);
    }
}

fn render_preview(src: &Path, flt: &str, out: &Path) -> i32 {
    if !src.is_file() {
        eprintln!("wallfx preview: file not found");
        return 1;
    }
    if let Some(parent) = out.parent() {
        let _ = fs::create_dir_all(parent);
    }
    let fexpr = filter_vf(flt);
    let vf = if fexpr.is_empty() {
        "scale=480:270:force_original_aspect_ratio=increase:flags=bilinear,crop=480:270".to_string()
    } else {
        format!("scale=480:270:force_original_aspect_ratio=increase:flags=bilinear,crop=480:270,{fexpr}")
    };
    let ok = Command::new("ffmpeg")
        .args(["-hide_banner", "-loglevel", "error", "-y", "-i"])
        .arg(src)
        .args(["-frames:v", "1", "-vf", &vf])
        .arg(out)
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    if ok && out.is_file() { 0 } else { 1 }
}

fn apply_static(src: &Path, flt: &str, sync_colors: bool) -> i32 {
    if !src.is_file() {
        eprintln!("Файл не найден: {}", src.display());
        return 1;
    }
    let walls = util::home_dir().join("Pictures/Wallpapers/Furry");
    let st = util::cfg_dir().join("furry-rice");
    let live_bin = util::bin_dir().join("furry-rice-live");
    let fexpr = filter_vf(flt);

    let target: PathBuf = if fexpr.is_empty() {
        src.to_path_buf()
    } else {
        let _ = fs::create_dir_all(&walls);
        let raw_stem = util::stem(src);
        let base = format!("my-{}-{flt}", util::safe_name(raw_stem.strip_prefix("my-").unwrap_or(&raw_stem)));
        let dst = walls.join(format!("{base}.png"));
        let tmp = walls.join(format!("{base}.part.png"));
        let ok = Command::new("ffmpeg")
            .args(["-hide_banner", "-loglevel", "error", "-y", "-i"])
            .arg(src)
            .args(["-frames:v", "1", "-vf", fexpr])
            .arg(&tmp)
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if !ok || !tmp.is_file() {
            let _ = fs::remove_file(&tmp);
            eprintln!("Не удалось применить фильтр через ffmpeg");
            return 1;
        }
        if fs::rename(&tmp, &dst).is_err() {
            let _ = fs::remove_file(&tmp);
            eprintln!("Ошибка сохранения обоев");
            return 1;
        }
        dst
    };

    if target.parent() != Some(walls.as_path()) && live_bin.is_file() {
        let ok = Command::new(&live_bin)
            .arg("add")
            .arg(&target)
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if !ok {
            eprintln!("Не удалось установить обои");
            return 1;
        }
        if sync_colors {
            sync_theme_to_wallpaper();
        }
        println!("Обои установлены — цвета системы обновлены");
        return 0;
    }

    if st.join("live").exists() && live_bin.is_file() {
        let _ = Command::new(&live_bin)
            .arg("off")
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
    }
    if util::cmd_ok("pgrep", &["-x", "noctalia"]) {
        let _ = Command::new("noctalia")
            .args(["msg", "wallpaper-set"])
            .arg(&target)
            .status();
        if sync_colors {
            sync_theme_to_wallpaper();
        }
    }
    let name = util::pretty_name(&target);
    util::notify("🖼 Обои установлены", &name);
    println!("Обои установлены: {name}");
    0
}

fn apply_live(src: &Path, fx: &str, cam: &str, light: &str, flt: &str, tint: &str, sync_colors: bool) -> i32 {
    if !src.is_file() {
        eprintln!("Файл не найден: {}", src.display());
        return 1;
    }
    let spec = FX_SPECS.iter().find(|s| s.id == fx).unwrap_or(&FX_SPECS[0]);
    let fexpr = filter_vf(flt);
    let custom_live = util::home_dir().join("Pictures/Wallpapers/Live/custom");
    let _ = fs::create_dir_all(&custom_live);

    let mut tag_parts = Vec::new();
    if spec.id != "none" { tag_parts.push(spec.id); }
    if cam != "still" { tag_parts.push(cam); }
    if light != "none" { tag_parts.push(light); }
    if flt != "original" { tag_parts.push(flt); }
    let tag = if tag_parts.is_empty() { "fx".to_string() } else { tag_parts.join("-") };

    let raw_stem = util::stem(src);
    let base = format!("{}-{tag}", util::safe_name(raw_stem.strip_prefix("my-").unwrap_or(&raw_stem)));
    let dst = custom_live.join(format!("{base}.mp4"));
    let poster = custom_live.join(format!("{base}.png"));
    let tmp_vid = custom_live.join(format!("{base}.part.mp4"));
    let tmp_img = custom_live.join(format!("{base}.part.png"));

    // Poster image for Noctalia color extraction
    let p_vf = if fexpr.is_empty() {
        "scale='min(1920,iw)':-2".to_string()
    } else {
        format!("scale='min(1920,iw)':-2,{fexpr}")
    };
    let _ = Command::new("ffmpeg")
        .args(["-hide_banner", "-loglevel", "error", "-y", "-i"])
        .arg(src)
        .args(["-frames:v", "1", "-vf", &p_vf])
        .arg(&tmp_img)
        .status();
    if tmp_img.metadata().map(|m| m.len() > 0).unwrap_or(false) {
        let _ = fs::rename(&tmp_img, &poster);
    } else {
        let _ = fs::remove_file(&tmp_img);
    }

    let mut base_vf = camera_vf(cam);
    if !fexpr.is_empty() {
        base_vf.push(',');
        base_vf.push_str(fexpr);
    }
    base_vf.push_str(&light_vf(light));
    if !spec.post_vf.is_empty() {
        base_vf.push(',');
        base_vf.push_str(spec.post_vf);
    }

    let mut cmd = Command::new("ffmpeg");
    cmd.args(["-hide_banner", "-loglevel", "error", "-y", "-loop", "1", "-framerate", "30", "-t", "8", "-i"])
        .arg(src);

    let mut fx_inputs: Vec<(&str, PathBuf)> = Vec::new();
    if let Some(assets) = util::assets_dir() {
        for &ov in spec.overlays {
            let p = assets.join(format!("fx-{ov}.mp4"));
            if p.is_file() {
                fx_inputs.push((ov, p.clone()));
                if spec.extra == Some("fast2x") {
                    cmd.args(["-stream_loop", "1", "-i"]).arg(&p);
                } else {
                    cmd.arg("-i").arg(&p);
                }
            }
        }
    }

    let color_src = if poster.is_file() { poster.as_path() } else { src };
    let base_rgb = util::parse_hex_rgb(tint).unwrap_or_else(|| util::accent_rgb(color_src));
    let mut fc_parts: Vec<String> = Vec::new();

    match spec.extra {
        Some("mirror") => fc_parts.push(format!(
            "[0:v]{base_vf},split[ml][mr];[ml]crop=960:1080:0:0[mleft];[mr]crop=960:1080:0:0,hflip[mright];[mleft][mright]hstack,format=gbrp[bg]"
        )),
        Some("edges") => {
            let (r, g, b) = base_rgb;
            fc_parts.push(format!(
                "[0:v]{base_vf},format=gbrp,split[ebase][esrc];[esrc]edgedetect=low=0.07:high=0.22:mode=wires,format=gbrp,colorchannelmixer=rr={r}:rg=0:rb=0:gr=0:gg={g}:gb=0:br=0:bg=0:bb={b}[eglow];[ebase][eglow]blend=all_mode=screen[bg]"
            ));
        }
        Some("bloom") => fc_parts.push(format!(
            "[0:v]{base_vf},format=gbrp,split[bbase][bblur];[bblur]gblur=sigma=14,eq=brightness=-0.18:contrast=1.25,format=gbrp[bglow];[bbase][bglow]blend=all_mode=screen[bg]"
        )),
        _ => fc_parts.push(format!("[0:v]{base_vf},format=gbrp[bg]")),
    }

    let mut cur = "bg".to_string();
    for (idx0, (ov, _)) in fx_inputs.iter().enumerate() {
        let idx = idx0 + 1;
        let k = gain(ov) * if fx_inputs.len() > 1 && idx > 1 { 0.82 } else { 1.0 };
        let r = (base_rgb.0 * k * 1000.0).round() / 1000.0;
        let g = (base_rgb.1 * k * 1000.0).round() / 1000.0;
        let b = (base_rgb.2 * k * 1000.0).round() / 1000.0;
        let speed = if spec.extra == Some("fast2x") { "setpts=0.5*PTS," } else { "" };
        let flip = if fx_inputs.len() == 2 && idx == 2 && spec.overlays.first() == spec.overlays.get(1) {
            "hflip,"
        } else {
            ""
        };
        let out_lbl = format!("s{idx}");
        fc_parts.push(format!(
            "[{idx}:v]{speed}{flip}format=gbrp,colorchannelmixer=rr={r}:rg=0:rb=0:gr=0:gg={g}:gb=0:br=0:bg=0:bb={b}[fx{idx}];[{cur}][fx{idx}]blend=all_mode=screen[{out_lbl}]"
        ));
        cur = out_lbl;
    }
    fc_parts.push(format!("[{cur}]format=yuv420p[out]"));

    let threads = std::thread::available_parallelism()
        .map(|n| n.get().min(6))
        .unwrap_or(4)
        .to_string();

    let ok = cmd
        .args([
            "-filter_complex",
            &fc_parts.join(";"),
            "-map",
            "[out]",
            "-t",
            "8",
            "-r",
            "30",
            "-threads",
            &threads,
            "-c:v",
            "libx264",
            "-crf",
            "24",
            "-preset",
            "veryfast",
            "-movflags",
            "+faststart",
        ])
        .arg(&tmp_vid)
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
        && tmp_vid.metadata().map(|m| m.len() > 10_000).unwrap_or(false);

    if !ok {
        let _ = fs::remove_file(&tmp_vid);
        eprintln!("Ошибка рендера видео (проверь ffmpeg)");
        return 1;
    }
    if fs::rename(&tmp_vid, &dst).is_err() {
        let _ = fs::remove_file(&tmp_vid);
        eprintln!("Не удалось сохранить видео");
        return 1;
    }

    let live_bin = util::bin_dir().join("furry-rice-live");
    if live_bin.is_file() {
        let _ = Command::new(&live_bin)
            .arg(&dst)
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status();
    }
    if sync_colors {
        sync_theme_to_wallpaper();
    }
    let name = util::pretty_name(src);
    println!("Живые обои запущены: {name}");
    0
}

pub fn run(args: &[String]) -> i32 {
    let sync = !args.iter().any(|a| a == "--no-sync");
    let pos: Vec<&str> = args
        .iter()
        .filter(|a| !a.starts_with("--"))
        .map(String::as_str)
        .collect();

    if pos.is_empty() {
        // Open native QML studio via Quickshell IPC
        let ok = util::cmd_ok("qs", &["-c", "furry", "ipc", "call", "furry", "toggle", "wallfx"]);
        return if ok { 0 } else { 1 };
    }

    match pos[0] {
        "preview" if pos.len() >= 4 => render_preview(Path::new(pos[1]), pos[2], Path::new(pos[3])),
        "static" if pos.len() >= 2 => apply_static(Path::new(pos[1]), pos.get(2).copied().unwrap_or("original"), sync),
        "live" if pos.len() >= 2 => apply_live(
            Path::new(pos[1]),
            pos.get(2).copied().unwrap_or("rain"),
            pos.get(3).copied().unwrap_or("drift"),
            pos.get(4).copied().unwrap_or("none"),
            pos.get(5).copied().unwrap_or("original"),
            pos.get(6).copied().unwrap_or("auto"),
            sync,
        ),
        other if Path::new(other).is_file() => {
            let ok = util::cmd_ok("qs", &["-c", "furry", "ipc", "call", "furry", "wallfx", other]);
            if ok { 0 } else { 1 }
        }
        _ => {
            eprintln!("Usage: furry-rice-wallfx [image | preview <img flt out> | static <img [flt]> | live <img [fx cam light flt tint]>]");
            2
        }
    }
}
