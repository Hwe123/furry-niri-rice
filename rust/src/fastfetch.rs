use crate::util;
use image::imageops::{self, FilterType};
use image::{DynamicImage, GenericImageView, ImageBuffer, Rgb, RgbImage, Rgba, RgbaImage};
use std::env;
use std::fs;
use std::path::PathBuf;

const COLS: usize = 44;
const ROWS: usize = 17;
const CELL_ASPECT: f64 = 2.2;

const QUAD: [char; 16] = [
    ' ', '▘', '▝', '▀', '▖', '▌', '▞', '▛', '▗', '▚', '▐', '▜', '▄', '▙', '▟', '█',
];

fn sextant_glyph(p: usize) -> char {
    match p {
        0 => ' ',
        63 => '█',
        21 => '▌',
        42 => '▐',
        _ => {
            let offset = p - 1 - usize::from(p > 21) - usize::from(p > 42);
            char::from_u32(0x1FB00 + offset as u32).unwrap_or('█')
        }
    }
}

fn terminal_bg() -> (u8, u8, u8) {
    let theme = util::cfg_dir().join("alacritty/themes/noctalia.toml");
    let Ok(text) = fs::read_to_string(theme) else {
        return (0, 0, 0);
    };
    let mut in_primary = false;
    for line in text.lines() {
        let t = line.trim();
        if t.starts_with('[') {
            in_primary = t == "[colors.primary]";
            continue;
        }
        if in_primary && t.starts_with("background") {
            if let Some(pos) = t.find('#') {
                let hex = &t[pos + 1..];
                if hex.len() >= 6 {
                    if let (Ok(r), Ok(g), Ok(b)) = (
                        u8::from_str_radix(&hex[0..2], 16),
                        u8::from_str_radix(&hex[2..4], 16),
                        u8::from_str_radix(&hex[4..6], 16),
                    ) {
                        return (r, g, b);
                    }
                }
            }
        }
    }
    (0, 0, 0)
}

fn fit_crop(img: &DynamicImage, target_w: u32, target_h: u32, cx: f64, cy: f64) -> RgbImage {
    let (w, h) = img.dimensions();
    let src_ratio = w as f64 / h as f64;
    let dst_ratio = target_w as f64 / target_h as f64;

    let (crop_w, crop_h, x0, y0) = if src_ratio > dst_ratio {
        let cw = ((h as f64) * dst_ratio).round().clamp(1.0, w as f64) as u32;
        let x = ((w - cw) as f64 * cx).round() as u32;
        (cw, h, x, 0)
    } else {
        let ch = ((w as f64) / dst_ratio).round().clamp(1.0, h as f64) as u32;
        let y = ((h - ch) as f64 * cy).round() as u32;
        (w, ch, 0, y)
    };

    let cropped = img.crop_imm(x0, y0, crop_w, crop_h);
    imageops::resize(&cropped.to_rgb8(), target_w, target_h, FilterType::Lanczos3)
}

fn enhance_rgb(img: &mut RgbImage, sat: f32, contrast: f32, bright: f32) {
    // Average luma for contrast pivot
    let mut sum = 0.0_f64;
    for p in img.pixels() {
        sum += 0.299 * p[0] as f64 + 0.587 * p[1] as f64 + 0.114 * p[2] as f64;
    }
    let mean = (sum / (img.width() as f64 * img.height() as f64).max(1.0)) as f32;

    for p in img.pixels_mut() {
        let mut r = p[0] as f32;
        let mut g = p[1] as f32;
        let mut b = p[2] as f32;
        // saturation
        let luma = 0.299 * r + 0.587 * g + 0.114 * b;
        r = luma + (r - luma) * sat;
        g = luma + (g - luma) * sat;
        b = luma + (b - luma) * sat;
        // contrast
        r = mean + (r - mean) * contrast;
        g = mean + (g - mean) * contrast;
        b = mean + (b - mean) * contrast;
        // brightness
        r *= bright;
        g *= bright;
        b *= bright;
        p[0] = r.round().clamp(0.0, 255.0) as u8;
        p[1] = g.round().clamp(0.0, 255.0) as u8;
        p[2] = b.round().clamp(0.0, 255.0) as u8;
    }
}

fn rounded_rect_alpha(x: f64, y: f64, w: f64, h: f64, r: f64) -> f64 {
    let dx = (r - x).max(0.0).max(x - (w - 1.0 - r));
    let dy = (r - y).max(0.0).max(y - (h - 1.0 - r));
    if dx == 0.0 && dy == 0.0 {
        return 1.0;
    }
    let dist = (dx * dx + dy * dy).sqrt();
    // 1.2px smooth anti-aliased edge
    (r + 0.6 - dist).clamp(0.0, 1.2) / 1.2
}

fn best_cell(cell: &[Option<(u8, u8, u8)>]) -> (usize, Option<(u8, u8, u8)>, Option<(u8, u8, u8)>) {
    let n = cell.len();
    let solid: Vec<usize> = cell
        .iter()
        .enumerate()
        .filter_map(|(i, c)| c.map(|_| i))
        .collect();
    if solid.is_empty() {
        return (0, None, None);
    }
    if solid.len() < n {
        let mut m = 0usize;
        let mut sum = [0u32; 3];
        for &i in &solid {
            m |= 1 << i;
            let c = cell[i].unwrap();
            sum[0] += c.0 as u32;
            sum[1] += c.1 as u32;
            sum[2] += c.2 as u32;
        }
        let len = solid.len() as u32;
        return (
            m,
            Some(((sum[0] / len) as u8, (sum[1] / len) as u8, (sum[2] / len) as u8)),
            None,
        );
    }

    let pts: Vec<[f64; 3]> = cell
        .iter()
        .map(|c| {
            let (r, g, b) = c.unwrap();
            [r as f64, g as f64, b as f64]
        })
        .collect();
    let full = (1usize << n) - 1;
    let mut avg = [0.0; 3];
    for p in &pts {
        avg[0] += p[0];
        avg[1] += p[1];
        avg[2] += p[2];
    }
    for v in &mut avg {
        *v /= n as f64;
    }
    let flat_err: f64 = pts
        .iter()
        .map(|p| (p[0] - avg[0]).powi(2) + (p[1] - avg[1]).powi(2) + (p[2] - avg[2]).powi(2))
        .sum();

    let mut best_err = f64::INFINITY;
    let mut best_m = 1usize;
    let mut best_ca = [0.0; 3];
    let mut best_cb = [0.0; 3];

    for m in 1..(1usize << (n - 1)) {
        let mut sa = [0.0; 3];
        let mut sb = [0.0; 3];
        let mut na = 0.0;
        let mut nb = 0.0;
        for (i, p) in pts.iter().enumerate() {
            if (m >> i) & 1 == 1 {
                sa[0] += p[0];
                sa[1] += p[1];
                sa[2] += p[2];
                na += 1.0;
            } else {
                sb[0] += p[0];
                sb[1] += p[1];
                sb[2] += p[2];
                nb += 1.0;
            }
        }
        let ca = [sa[0] / na, sa[1] / na, sa[2] / na];
        let cb = [sb[0] / nb, sb[1] / nb, sb[2] / nb];
        let mut err = 0.0;
        for (i, p) in pts.iter().enumerate() {
            let c = if (m >> i) & 1 == 1 { &ca } else { &cb };
            err += (p[0] - c[0]).powi(2) + (p[1] - c[1]).powi(2) + (p[2] - c[2]).powi(2);
        }
        if err < best_err {
            best_err = err;
            best_m = m;
            best_ca = ca;
            best_cb = cb;
        }
    }

    if flat_err <= best_err * 1.02 + 30.0 {
        return (
            full,
            Some((avg[0].round() as u8, avg[1].round() as u8, avg[2].round() as u8)),
            None,
        );
    }
    (
        best_m,
        Some((
            best_ca[0].round() as u8,
            best_ca[1].round() as u8,
            best_ca[2].round() as u8,
        )),
        Some((
            best_cb[0].round() as u8,
            best_cb[1].round() as u8,
            best_cb[2].round() as u8,
        )),
    )
}

fn resolve_src(arg: Option<&String>) -> PathBuf {
    if let Some(s) = arg {
        let p = PathBuf::from(s);
        if p.is_file() {
            return p;
        }
    }
    if let Some(p) = util::read_meta_wallpaper() {
        return p;
    }
    util::cache_dir().join("noctalia-fastfetch-logo.png")
}

pub fn run_ansi(args: &[String]) -> i32 {
    let src = resolve_src(args.first());
    let out = args
        .get(1)
        .map(PathBuf::from)
        .unwrap_or_else(|| util::cache_dir().join("noctalia-fastfetch-logo.ans"));
    let mode = env::var("FF_LOGO_MODE").unwrap_or_else(|_| "sextant".into());
    let is_sextant = mode == "sextant";
    let (sx, sy) = if is_sextant { (2usize, 3usize) } else { (2, 2) };
    let bg = terminal_bg();

    let Ok(dyn_img) = image::open(&src) else {
        eprintln!("fastfetch-ansi-logo: cannot open {}", src.display());
        return 1;
    };

    let aspect = COLS as f64 / (ROWS as f64 * CELL_ASPECT);
    let big_h = 720u32;
    let big_w = (big_h as f64 * aspect).round() as u32;
    let mut big = fit_crop(&dyn_img, big_w, big_h, 0.5, 0.4);
    enhance_rgb(&mut big, 1.45, 1.12, 1.06);
    let sharp = imageops::unsharpen(&big, 2.0, 2);

    let w = (COLS * sx) as u32;
    let h = (ROWS * sy) as u32;
    let small = imageops::resize(&sharp, w, h, FilterType::Lanczos3);
    let small = imageops::unsharpen(&small, 1.0, 1);

    // Precompute rounded corner alpha matching 26px radius at 8x resolution
    let radius_x = 26.0 * (w as f64) / (COLS as f64 * 8.0);
    let radius_y = 26.0 * (h as f64) / (ROWS as f64 * 8.0 * CELL_ASPECT);
    let radius = (radius_x + radius_y) * 0.5;

    let mut result = String::with_capacity(ROWS * COLS * 24);
    let mut cell = Vec::with_capacity(sx * sy);

    for cy in 0..ROWS {
        for cx in 0..COLS {
            cell.clear();
            for dy in 0..sy {
                for dx in 0..sx {
                    let px = (cx * sx + dx) as u32;
                    let py = (cy * sy + dy) as u32;
                    let a = rounded_rect_alpha(px as f64, py as f64, w as f64, h as f64, radius);
                    if a < 0.35 {
                        cell.push(None);
                    } else {
                        let p = small.get_pixel(px, py);
                        let r = (p[0] as f64 * a + bg.0 as f64 * (1.0 - a)).round() as u8;
                        let g = (p[1] as f64 * a + bg.1 as f64 * (1.0 - a)).round() as u8;
                        let b = (p[2] as f64 * a + bg.2 as f64 * (1.0 - a)).round() as u8;
                        cell.push(Some((r, g, b)));
                    }
                }
            }
            let (m, fg, cbg) = best_cell(&cell);
            let glyph = if is_sextant { sextant_glyph(m) } else { QUAD[m & 15] };
            match (fg, cbg) {
                (None, _) => result.push_str("\x1b[0m "),
                (Some((r, g, b)), None) => {
                    result.push_str(&format!("\x1b[0m\x1b[38;2;{r};{g};{b}m{glyph}"))
                }
                (Some((fr, fg_, fb)), Some((br, bg_, bb))) => result.push_str(&format!(
                    "\x1b[38;2;{fr};{fg_};{fb}m\x1b[48;2;{br};{bg_};{bb}m{glyph}"
                )),
            }
        }
        result.push_str("\x1b[0m\n");
    }

    if let Err(e) = util::atomic_write(&out, result.as_bytes()) {
        eprintln!("fastfetch-ansi-logo: write error: {e}");
        return 1;
    }
    0
}

pub fn run_photo(args: &[String]) -> i32 {
    const W: u32 = 708;
    const H: u32 = 600;
    let src = resolve_src(args.first());
    let out = util::cache_dir().join("fastfetch-photo.png");

    let Ok(dyn_img) = image::open(&src) else {
        eprintln!("fastfetch-photo: cannot open {}", src.display());
        return 1;
    };

    let mut rgb = fit_crop(&dyn_img, W, H, 0.5, 0.4);
    enhance_rgb(&mut rgb, 1.45, 1.15, 1.05);
    let sharp = imageops::unsharpen(&rgb, 1.8, 2);

    let start = (W as f64 * 0.82) as u32;
    let fade_span = (W - start) as f64;
    let mut rgba: RgbaImage = ImageBuffer::new(W, H);

    for y in 0..H {
        for x in 0..W {
            let corner_a = rounded_rect_alpha(x as f64, y as f64, W as f64, H as f64, 34.0);
            let fade_a = if x < start {
                1.0
            } else {
                (1.0 - (x - start) as f64 / fade_span).max(0.0).powf(1.6)
            };
            let a = (corner_a * fade_a * 255.0).round().clamp(0.0, 255.0) as u8;
            let p: &Rgb<u8> = sharp.get_pixel(x, y);
            rgba.put_pixel(x, y, Rgba([p[0], p[1], p[2], a]));
        }
    }

    let tmp = out.with_extension("tmp.png");
    if let Err(e) = rgba.save(&tmp) {
        eprintln!("fastfetch-photo: save error: {e}");
        return 1;
    }
    if let Err(e) = fs::rename(&tmp, &out) {
        let _ = fs::remove_file(&tmp);
        eprintln!("fastfetch-photo: rename error: {e}");
        return 1;
    }
    0
}
