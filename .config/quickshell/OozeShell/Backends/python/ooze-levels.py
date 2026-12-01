#!/usr/bin/env python3
# ooze-levels — motor de niveles de audio compartido (AudioLevels)

import argparse
import ctypes
import math
import os
import random
import re
import selectors
import shutil
import signal
import subprocess
import sys
import time

SCALE = 1000
SILENCE_GATE = 0.012
IDLE_AFTER = 1.5
RESTART_BACKOFF = 3.0
PARENT_POLL = 0.5
METHODS = ("pulse", "pipewire", "alsa", "fifo", "sndio", "oss", "jack", "portaudio", "shmem")


# ─── Utilidades ───

def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def emit(line):
    try:
        sys.stdout.write(line + "\n")
        sys.stdout.flush()
    except (BrokenPipeError, OSError):
        raise SystemExit(0)


def die_with_parent():
    try:
        libc = ctypes.CDLL("libc.so.6", use_errno=True)
        libc.prctl(1, int(signal.SIGTERM), 0, 0, 0)
    except Exception:
        pass


# ─── Procesado ───

class Engine:
    def __init__(self, bars, fps, attack_ms, release_ms):
        self.bars = bars
        self.fps = fps
        self.attack_ms = attack_ms
        self.release_ms = release_ms
        self.last_t = None
        self.smooth = [0.0] * bars
        self.zones = [0.0, 0.0, 0.0]
        self.level = 0.0
        self.env_up = 1 - math.pow(1 - 0.65, 60.0 / fps)
        self.env_down = 1 - math.pow(1 - 0.14, 60.0 / fps)

    @staticmethod
    def avg(a, lo, hi):
        if hi <= lo:
            return 0.0
        return sum(a[lo:hi]) / (hi - lo)

    def env(self, prev, v):
        return prev + (v - prev) * (self.env_up if v > prev else self.env_down)

    def step(self, raw, now):
        n = self.bars
        dt = 1.0 / self.fps if self.last_t is None else clamp(now - self.last_t, 1.0 / 240, 0.25)
        self.last_t = now

        src = [clamp(raw[i] / SCALE, 0.0, 1.0) if i < len(raw) else 0.0 for i in range(n)]

        ka = 1 - math.exp(-dt * 1000 / self.attack_ms)
        kr = 1 - math.exp(-dt * 1000 / self.release_ms)
        sm = self.smooth
        for i in range(n):
            t = src[i]
            p = sm[i]
            v = p + (t - p) * (ka if t > p else kr)
            sm[i] = 0.0 if (v < 0.003 and t < 0.003) else v

        i_b = max(1, math.ceil(n / 6))
        i_m = max(i_b + 1, round(n * 0.55))
        b = clamp(self.avg(src, 0, i_b), 0.0, 1.0)
        m = clamp(self.avg(src, i_b, i_m) * 1.25, 0.0, 1.0)
        t = clamp(self.avg(src, i_m, n) * 1.9, 0.0, 1.0)
        z = self.zones
        self.zones = [self.env(z[0], b), self.env(z[1], m), self.env(z[2], t)]
        self.level = self.avg(src, 0, n)

        raw_q = [int(v * SCALE + 0.5) for v in src]
        sm_q = [int(v * SCALE + 0.5) for v in sm]
        zn_q = [int(v * SCALE + 0.5) for v in self.zones]
        lv_q = int(self.level * SCALE + 0.5)
        line = "L " + " ".join(map(str, raw_q)) + "|" + " ".join(map(str, sm_q)) \
            + "|" + " ".join(map(str, zn_q)) + " " + str(lv_q)
        loud = self.level >= SILENCE_GATE or any(sm_q) or any(zn_q)
        return line, loud


# ─── Fuentes de datos ───

class CavaSource:
    def __init__(self, args, conf_path):
        self.args = args
        self.conf_path = conf_path
        self.proc = None
        self.buf = b""
        self.sel = None

    def write_conf(self):
        a = self.args
        text = "\n".join([
            "[general]",
            "framerate = %d" % a.fps,
            "autosens = 1",
            "bars = %d" % a.bars,
            "lower_cutoff_freq = 40",
            "higher_cutoff_freq = 12000",
            "[input]",
            "method = %s" % a.method,
            "source = %s" % a.source,
            "[output]",
            "method = raw",
            "raw_target = /dev/stdout",
            "data_format = ascii",
            "ascii_max_range = %d" % SCALE,
            "bar_delimiter = 59",
            "frame_delimiter = 10",
            "channels = mono",
            "[smoothing]",
            "noise_reduction = 70",
            "",
        ])
        os.makedirs(os.path.dirname(self.conf_path), exist_ok=True)
        with open(self.conf_path, "w") as fh:
            fh.write(text)

    def start(self):
        self.write_conf()
        self.proc = subprocess.Popen(
            ["cava", "-p", self.conf_path],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL,
            preexec_fn=die_with_parent)
        os.set_blocking(self.proc.stdout.fileno(), False)
        self.sel = selectors.DefaultSelector()
        self.sel.register(self.proc.stdout, selectors.EVENT_READ)
        self.buf = b""

    def alive(self):
        return self.proc is not None and self.proc.poll() is None

    def read(self, timeout):
        if self.proc is None:
            return None, False
        if not self.sel.select(timeout):
            return None, True
        try:
            chunk = os.read(self.proc.stdout.fileno(), 65536)
        except BlockingIOError:
            return None, True
        if chunk == b"":
            return None, False
        self.buf += chunk
        if b"\n" not in self.buf:
            return None, True
        lines = self.buf.split(b"\n")
        self.buf = lines[-1]
        for raw in reversed(lines[:-1]):
            parts = [p for p in raw.decode("ascii", "ignore").split(";") if p != ""]
            if parts:
                try:
                    return [int(p) for p in parts], True
                except ValueError:
                    continue
        return None, True

    def stop(self):
        if self.proc is None:
            return
        try:
            self.proc.terminate()
            self.proc.wait(timeout=1.5)
        except Exception:
            try:
                self.proc.kill()
            except Exception:
                pass
        try:
            self.sel.close()
        except Exception:
            pass
        self.proc = None


class DemoSource:
    def __init__(self, args):
        self.args = args
        self.t0 = time.monotonic()
        self.next = 0.0
        self.level = [0.0] * args.bars

    def start(self):
        self.next = time.monotonic()

    def alive(self):
        return True

    def read(self, timeout):
        now = time.monotonic()
        wait = self.next - now
        if wait > 0:
            time.sleep(min(wait, timeout))
            if self.next - time.monotonic() > 0:
                return None, True
        self.next = max(self.next + 1.0 / self.args.fps, time.monotonic() - 0.1)
        n = self.args.bars
        t = time.monotonic() - self.t0
        beat = max(0.0, math.sin(t * 4.1)) ** 8
        out = []
        for i in range(n):
            x = i / max(1, n - 1)
            env = 0.95 - 0.7 * x ** 0.7
            spike = random.random() ** 2.4
            wobble = 0.55 + 0.45 * abs(math.sin(t * 1.7 + i * 0.9))
            target = clamp(env * (0.15 + 0.85 * spike) * wobble + beat * (1 - x) ** 2 * 0.5, 0.0, 1.0)
            cur = self.level[i]
            cur = cur + (target - cur) * 0.65 if target > cur else cur * 0.86
            self.level[i] = cur
            out.append(int(cur * SCALE))
        return out, True

    def stop(self):
        pass


# ─── Bucle principal ───

def conf_path_for_cava():
    base = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"
    return os.path.join(base, "oozeshell", "levels-cava-%d.conf" % os.getuid())


def run(args):
    if not args.demo and shutil.which("cava") is None:
        emit("S error nocava")
        return 3

    engine = Engine(args.bars, args.fps, args.attack, args.release)
    source = DemoSource(args) if args.demo else CavaSource(args, conf_path_for_cava())
    stop_flag = {"v": False}

    def on_term(*_):
        stop_flag["v"] = True

    signal.signal(signal.SIGTERM, on_term)
    signal.signal(signal.SIGINT, on_term)
    parent = os.getppid()

    state = "starting"
    emit("S starting")
    last_line = ""
    silent_since = None
    running = False
    restart_at = 0.0
    next_parent_check = time.monotonic() + PARENT_POLL

    def set_state(s):
        nonlocal state
        if s != state:
            state = s
            emit("S " + s)

    try:
        while not stop_flag["v"]:
            now = time.monotonic()

            if now >= next_parent_check:
                next_parent_check = now + PARENT_POLL
                if os.getppid() != parent:
                    break

            if not running:
                if now < restart_at:
                    time.sleep(0.05)
                    continue
                try:
                    source.start()
                    running = True
                except Exception:
                    emit("S error cava")
                    restart_at = now + RESTART_BACKOFF
                    continue

            raw, ok = source.read(PARENT_POLL)
            if not ok or not source.alive():
                source.stop()
                running = False
                restart_at = time.monotonic() + RESTART_BACKOFF
                emit("S error cava-exit")
                state = "error"
                source = DemoSource(args) if args.demo else CavaSource(args, conf_path_for_cava())
                continue
            if raw is None:
                continue

            line, loud = engine.step(raw, time.monotonic())
            if loud:
                silent_since = None
                set_state("active")
                if line != last_line:
                    emit(line)
                    last_line = line
            else:
                if silent_since is None:
                    silent_since = time.monotonic()
                if state != "idle":
                    if line != last_line:
                        emit(line)
                        last_line = line
                    if time.monotonic() - silent_since > IDLE_AFTER:
                        set_state("idle")
    finally:
        source.stop()
    return 0


def main():
    die_with_parent()
    ap = argparse.ArgumentParser(prog="ooze-levels")
    ap.add_argument("--bars", type=int, default=24)
    ap.add_argument("--fps", type=int, default=30)
    ap.add_argument("--attack", type=float, default=45.0)
    ap.add_argument("--release", type=float, default=130.0)
    ap.add_argument("--method", default="pulse")
    ap.add_argument("--source", default="auto")
    ap.add_argument("--demo", action="store_true")
    args = ap.parse_args()
    args.bars = int(clamp(args.bars, 4, 128))
    args.fps = int(clamp(args.fps, 10, 60))
    args.attack = clamp(args.attack, 5.0, 500.0)
    args.release = clamp(args.release, 20.0, 2000.0)
    args.method = args.method if args.method in METHODS else "pulse"
    if not re.fullmatch(r"[A-Za-z0-9_.:@\-]{1,120}", args.source):
        args.source = "auto"
    try:
        sys.exit(run(args))
    except KeyboardInterrupt:
        sys.exit(0)


if __name__ == "__main__":
    main()
