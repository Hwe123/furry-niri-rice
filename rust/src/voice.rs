use crate::util;
use std::env;
use std::fs;
use std::io::Write;
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use std::time::{Duration, Instant};

const MODEL: &str = "vosk-model-small-ru-0.22";
const WHISPER: &str = "large-v3-turbo";
const OLD_WHISPER: &str = "small";
const SIZE_DESC: &str = "около 1,7 ГБ (Whisper large-v3-turbo + Vosk)";

fn voice_data() -> PathBuf {
    util::data_dir().join("furry-rice-voice")
}

fn venv_python() -> PathBuf {
    voice_data().join("venv/bin/python")
}

fn notify_voice(msg: &str) {
    let _ = Command::new("notify-send")
        .args(["-a", "Furry Rice", "Голосовой ввод", msg])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
}

fn whisper_model_name() -> String {
    let eng = voice_data().join("engine");
    let name = fs::read_to_string(eng).unwrap_or_default().trim().to_string();
    if name.is_empty() || name == "whisper" {
        OLD_WHISPER.to_string()
    } else {
        name
    }
}

struct Bubble {
    state_file: PathBuf,
    on: bool,
}

impl Bubble {
    fn open(runtime: &Path, audio: &Path) -> Self {
        let state_file = runtime.join("furry-rice-voice.ui");
        let _ = util::atomic_write(&state_file, b"rec");
        let on = Command::new("qs")
            .args(["-c", "furry", "ipc", "call", "furry", "voice"])
            .arg(audio)
            .arg(&state_file)
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        Self { state_file, on }
    }

    fn set(&self, val: &str) {
        if self.on {
            let _ = util::atomic_write(&self.state_file, val.as_bytes());
        }
    }
}

fn focused_window_id() -> Option<u64> {
    let out = util::cmd_stdout("niri", &["msg", "-j", "focused-window"])?;
    let v: serde_json::Value = serde_json::from_str(&out).ok()?;
    v.get("id")?.as_u64()
}

fn setup() -> i32 {
    let data = voice_data();
    let _ = fs::create_dir_all(&data);
    let venv = data.join("venv");
    let py = venv_python();

    let ok_venv = Command::new("python3")
        .args(["-m", "venv"])
        .arg(&venv)
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    if !ok_venv {
        notify_voice("Установка не удалась: не удалось создать venv.");
        return 1;
    }

    let ok_vosk = Command::new(&py)
        .args(["-m", "pip", "install", "vosk==0.3.45"])
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    if !ok_vosk {
        notify_voice("Установка не удалась: ошибка установки vosk.");
        return 1;
    }

    let model_dir = data.join(MODEL);
    if !model_dir.is_dir() {
        let zip_path = data.join(format!("{MODEL}.zip"));
        let url = format!("https://alphacephei.com/vosk/models/{MODEL}.zip");
        let dl_ok = Command::new("curl")
            .args(["-fsSL", "-o"])
            .arg(&zip_path)
            .arg(&url)
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if !dl_ok {
            let _ = fs::remove_file(&zip_path);
            notify_voice("Не удалось скачать модель Vosk.");
            return 1;
        }
        let unzip_ok = Command::new("unzip")
            .args(["-q", "-o"])
            .arg(&zip_path)
            .arg("-d")
            .arg(&data)
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        let _ = fs::remove_file(&zip_path);
        if !unzip_ok {
            notify_voice("Не удалось распаковать модель Vosk.");
            return 1;
        }
    }
    let _ = fs::write(data.join("ready"), "");

    // Install faster-whisper for accurate Russian punctuation
    let ok_wh = Command::new(&py)
        .args(["-m", "pip", "install", "faster-whisper==1.2.1"])
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    if ok_wh {
        let dl_script = format!(
            "import sys; from faster_whisper import WhisperModel; WhisperModel({WHISPER:?}, device='cpu', compute_type='int8', download_root=sys.argv[1])"
        );
        let ok_dl = Command::new(&py)
            .args(["-c", &dl_script])
            .arg(data.join("whisper"))
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if ok_dl {
            let _ = fs::write(data.join("engine"), format!("{WHISPER}\n"));
            let _ = fs::remove_dir_all(data.join(format!("whisper/models--Systran--faster-whisper-{OLD_WHISPER}")));
        }
    }

    let msg = if data.join("engine").exists() {
        "Whisper готов — точное распознавание. Mod+Ctrl+M начинает запись."
    } else {
        "Русская модель готова. Mod+Ctrl+M начинает запись."
    };
    notify_voice(msg);
    0
}

/// Calls the venv's ML inference libraries (faster-whisper or vosk) on the recorded 16 kHz mono WAV.
fn transcribe_wav(wav: &Path) -> Result<String, String> {
    let py = venv_python();
    let data = voice_data();
    let model_name = whisper_model_name();
    let worker = r#"
import json, os, sys, wave
from pathlib import Path

wav, data_dir, wmodel, vmodel = sys.argv[1], Path(sys.argv[2]), sys.argv[3], sys.argv[4]
PROMPT = "Привет. Это обычный текст на русском языке, с заглавными буквами, запятыми и точками."
HALL = ("продолжение следует", "субтитры", "редактор субтитров", "корректор", "спасибо за просмотр",
        "подписывайтесь на канал", "ставьте лайк", "dimatorzok", "амара", "amara.org")

def run_whisper():
    import numpy
    from faster_whisper import WhisperModel
    with wave.open(wav, "rb") as a:
        s = numpy.frombuffer(a.readframes(a.getnframes()), dtype=numpy.int16).astype(numpy.float32) / 32768.0
    if len(s) < 4000:
        return ""
    s = s - s.mean()
    peak = float(numpy.percentile(numpy.abs(s), 99.9))
    if peak > 0:
        s = s * min(0.5 / peak, 20.0)
    s = numpy.clip(s, -1.0, 1.0).astype(numpy.float32)
    m = WhisperModel(wmodel, device="cpu", compute_type="int8", download_root=str(data_dir / "whisper"),
                     cpu_threads=os.cpu_count() or 4, local_files_only=True)
    segs, _ = m.transcribe(s, language="ru", beam_size=5, vad_filter=True,
                           vad_parameters={"min_silence_duration_ms": 700, "speech_pad_ms": 300},
                           initial_prompt=PROMPT, condition_on_previous_text=False)
    out = []
    for seg in segs:
        t = seg.text.strip()
        tl = t.lower()
        if seg.no_speech_prob > 0.6 and seg.avg_logprob < -0.8:
            continue
        if len(tl) < 80 and any(h in tl for h in HALL):
            continue
        if t:
            out.append(t)
    return " ".join(out).strip()

def run_vosk():
    from vosk import KaldiRecognizer, Model, SetLogLevel
    SetLogLevel(-1)
    m = Model(str(data_dir / vmodel))
    segs = []
    with wave.open(wav, "rb") as a:
        rec = KaldiRecognizer(m, a.getframerate())
        while chunk := a.readframes(4000):
            if rec.AcceptWaveform(chunk):
                segs.append(json.loads(rec.Result()).get("text", ""))
        segs.append(json.loads(rec.FinalResult()).get("text", ""))
    return " ".join(filter(None, segs)).strip()

if (data_dir / "engine").exists():
    try:
        print(run_whisper())
        sys.exit(0)
    except Exception:
        if not (data_dir / vmodel).is_dir():
            raise
print(run_vosk())
"#;

    let out = Command::new(&py)
        .args(["-c", worker])
        .arg(wav)
        .arg(&data)
        .arg(&model_name)
        .arg(MODEL)
        .output()
        .map_err(|e| e.to_string())?;
    if !out.status.success() {
        return Err(String::from_utf8_lossy(&out.stderr).trim().to_string());
    }
    Ok(String::from_utf8_lossy(&out.stdout).trim().to_string())
}

fn record_session(runtime: &Path) -> i32 {
    let sock_path = runtime.join("furry-rice-voice.sock");
    let _ = fs::remove_file(&sock_path);
    let Ok(listener) = UnixListener::bind(&sock_path) else {
        notify_voice("Не удалось открыть сокет записи.");
        return 1;
    };
    let _ = listener.set_nonblocking(true);

    let tmp_dir = runtime.join(format!("furry-voice-{}", std::process::id()));
    let _ = fs::create_dir_all(&tmp_dir);
    let audio = tmp_dir.join("voice.wav");

    let target = focused_window_id();
    let Ok(mut capture) = Command::new("pw-record")
        .args(["--rate", "16000", "--channels", "1", "--format", "s16"])
        .arg(&audio)
        .stderr(Stdio::null())
        .spawn()
    else {
        let _ = fs::remove_file(&sock_path);
        let _ = fs::remove_dir_all(&tmp_dir);
        notify_voice("Не удалось запустить pw-record.");
        return 1;
    };

    let bubble = Bubble::open(runtime, &audio);
    if !bubble.on {
        notify_voice("Запись. Нажми Mod+Ctrl+M ещё раз, чтобы закончить.");
    }

    let start = Instant::now();
    let mut mic_failed = false;
    while start.elapsed() < Duration::from_secs(120) {
        if let Ok((stream, _)) = listener.accept() {
            drop(stream);
            break;
        }
        if let Ok(Some(_)) = capture.try_wait() {
            mic_failed = true;
            break;
        }
        thread::sleep(Duration::from_millis(80));
    }

    let _ = fs::remove_file(&sock_path);
    if capture.try_wait().ok().flatten().is_none() {
        // Send SIGINT so pw-record flushes WAV header cleanly
        let _ = Command::new("kill")
            .args(["-INT", &capture.id().to_string()])
            .status();
        let wait_start = Instant::now();
        while wait_start.elapsed() < Duration::from_secs(3) {
            if capture.try_wait().ok().flatten().is_some() {
                break;
            }
            thread::sleep(Duration::from_millis(50));
        }
        if capture.try_wait().ok().flatten().is_none() {
            let _ = capture.kill();
            let _ = capture.wait();
        }
    }

    if mic_failed {
        bubble.set("err:Микрофон недоступен");
        notify_voice("Микрофон недоступен. Проверь вход PipeWire.");
        let _ = fs::remove_dir_all(&tmp_dir);
        return 1;
    }

    if bubble.on {
        bubble.set("busy");
    } else {
        notify_voice("Распознаю речь…");
    }

    let res = transcribe_wav(&audio);
    let _ = fs::remove_dir_all(&tmp_dir);

    let text = match res {
        Ok(t) => t,
        Err(_) => {
            bubble.set("err:Не удалось распознать");
            notify_voice("Не удалось распознать звук.");
            return 1;
        }
    };

    if text.is_empty() {
        bubble.set("err:Речь не распознана");
        if !bubble.on {
            notify_voice("Речь не распознана.");
        }
        return 0;
    }

    if target.is_some() && focused_window_id() == target && util::which("wtype") {
        if util::cmd_ok("wtype", &["--", &text]) {
            bubble.set(&format!("done:{text}"));
            return 0;
        }
    }

    if let Ok(mut child) = Command::new("wl-copy")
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
    bubble.set(&format!("done:📋 {text}"));
    notify_voice("Текст в буфере обмена. Вставь его в нужное поле.");
    0
}

fn offer_setup(why: &str) -> i32 {
    let term = ["kitty", "alacritty", "foot"]
        .into_iter()
        .find(|t| util::which(t));
    let Some(term) = term else {
        notify_voice(&format!("{why} Запусти в терминале: furry-rice-voice setup"));
        return 1;
    };
    let ask = format!(
        "echo '🎙 {why}'; echo 'Скачается {SIZE_DESC}, потом всё работает без интернета.'; \
         printf 'Установить? [Y/n] '; read a; case \"$a\" in [nNнН]*) exit 0;; esac; \
         \"$HOME/.local/bin/furry-rice-voice\" setup && echo 'Готово! Нажми Mod+Ctrl+M и говори.'; sleep 5"
    );
    let mut cmd = Command::new(term);
    if term == "kitty" {
        cmd.arg("--");
    } else if term == "alacritty" {
        cmd.arg("-e");
    }
    let _ = cmd
        .args(["sh", "-c", &ask])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
    0
}

fn toggle() -> i32 {
    let runtime = util::runtime_dir();
    let sock_path = runtime.join("furry-rice-voice.sock");
    // If already recording, connect to stop it
    if UnixStream::connect(&sock_path).is_ok() {
        return 0;
    }

    let data = voice_data();
    if !data.join("ready").exists() || !venv_python().is_file() {
        return offer_setup("Голосовой ввод ещё не установлен.");
    }
    if !data.join("engine").exists() && !data.join("whisper-offered").exists() {
        let _ = fs::write(data.join("whisper-offered"), "");
        return offer_setup("Есть точное распознавание (Whisper, с пунктуацией). Сейчас работает простое (Vosk).");
    }
    if data.join("engine").exists() && whisper_model_name() != WHISPER && !data.join("turbo-offered").exists() {
        let _ = fs::write(data.join("turbo-offered"), "");
        return offer_setup("Есть модель точнее (Whisper large-v3-turbo): меньше ошибок в словах.");
    }
    if !util::which("pw-record") || !util::which("wl-copy") {
        notify_voice("Нужны pw-record (PipeWire) и wl-copy (wl-clipboard).");
        return 1;
    }

    let exe = env::current_exe().unwrap_or_else(|_| util::bin_dir().join("furry-rice-rs"));
    let _ = Command::new(exe)
        .args(["voice", "_record"])
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
    0
}

pub fn run(args: &[String]) -> i32 {
    match args.first().map(String::as_str) {
        Some("setup") => setup(),
        Some("_record") => record_session(&util::runtime_dir()),
        Some("-h" | "--help") => {
            println!("Использование: furry-rice-voice [setup]");
            0
        }
        None => toggle(),
        _ => {
            eprintln!("Использование: furry-rice-voice [setup]");
            2
        }
    }
}
