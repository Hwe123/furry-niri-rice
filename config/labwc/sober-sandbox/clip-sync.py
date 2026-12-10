#!/usr/bin/env python3
"""
Lightweight bidirectional text clipboard sync between host Wayland (wayland-0)
and the isolated Sober sandbox (wayland-sober -> automatically bridged to XWayland :1).
"""

import os
import signal
import subprocess
import sys
import time

HOST_DISPLAY = os.environ.get("HOST_WAYLAND_DISPLAY", "wayland-0")
SANDBOX_DISPLAY = os.environ.get("SANDBOX_WAYLAND_DISPLAY", "wayland-sober")
RUNTIME_DIR = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")


def get_text(display: str) -> str | None:
    env = os.environ.copy()
    env["XDG_RUNTIME_DIR"] = RUNTIME_DIR
    env["WAYLAND_DISPLAY"] = display
    try:
        types = subprocess.check_output(
            ["wl-paste", "--list-types"], env=env, stderr=subprocess.DEVNULL, timeout=0.5, text=True
        ).splitlines()
        if not any(t.startswith("text/plain") or t in ("UTF8_STRING", "STRING", "TEXT") for t in types):
            return None
        return subprocess.check_output(
            ["wl-paste", "--no-newline"],
            env=env,
            stderr=subprocess.DEVNULL,
            timeout=0.5,
            text=True,
        )
    except Exception:
        return None


def set_text(display: str, text: str) -> None:
    env = os.environ.copy()
    env["XDG_RUNTIME_DIR"] = RUNTIME_DIR
    env["WAYLAND_DISPLAY"] = display
    try:
        # Omit --type so wl-copy advertises text/plain, UTF8_STRING, STRING, TEXT for both Wayland and XWayland apps
        p = subprocess.Popen(
            ["wl-copy"],
            stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            env=env,
            start_new_session=True,
        )
        p.communicate(text.encode("utf-8"), timeout=1.0)
    except Exception:
        pass


def main() -> None:
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    signal.signal(signal.SIGINT, lambda *_: sys.exit(0))

    sock_path = os.path.join(RUNTIME_DIR, SANDBOX_DISPLAY)

    # Sync existing host clipboard into sandbox right away on startup
    last_sandbox = get_text(SANDBOX_DISPLAY)
    last_host = None

    while os.path.exists(sock_path):
        cur_sandbox = get_text(SANDBOX_DISPLAY)
        if cur_sandbox is not None and cur_sandbox != last_sandbox and cur_sandbox != last_host:
            set_text(HOST_DISPLAY, cur_sandbox)
            last_host = cur_sandbox
            last_sandbox = cur_sandbox
        else:
            cur_host = get_text(HOST_DISPLAY)
            if cur_host is not None and cur_host != last_host and cur_host != last_sandbox:
                set_text(SANDBOX_DISPLAY, cur_host)
                last_sandbox = cur_host
                last_host = cur_host
        time.sleep(0.35)


if __name__ == "__main__":
    main()
