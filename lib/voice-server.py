"""Keep a Piper voice loaded so Speak Selection starts talking straight away.

Started by speak-selection-voice.socket on first use; quits after IDLE seconds
without a request, and the socket starts it again next time. Each connection
sends one JSON line {"model", "length_scale", "text"} (or {"ping": true} to
load early) and gets back "RATE <hz>\n" and then raw 16-bit mono audio, one
sentence at a time. Closing the connection stops the speech.
"""
import json, os, socket, sys, threading, time

try:
    from piper_tts import PiperVoice, SynthesisConfig
except ImportError:
    from piper import PiperVoice, SynthesisConfig

IDLE = 15 * 60
SILENCE = 0.2  # seconds between sentences
voices, lock = {}, threading.Lock()
last_used = time.monotonic()


def voice(model):
    if model not in voices:
        voices.clear()  # keep one voice in memory
        voices[model] = PiperVoice.load(model)
    return voices[model]


def handle(conn):
    global last_used
    with conn:
        f = conn.makefile("rb")
        req = json.loads(f.readline() or b"{}")
        model = req.get("model") or ""
        if not model.endswith(".onnx") or not os.path.isfile(model):
            conn.sendall(b"ERROR no such voice\n")
            return
        with lock:
            v = voice(model)
            last_used = time.monotonic()
            if req.get("ping"):
                conn.sendall(b"OK\n")
                return
            rate = v.config.sample_rate
            conn.sendall(f"RATE {rate}\n".encode())
            cfg = SynthesisConfig(length_scale=float(req.get("length_scale") or 1.0))
            gap = b"\0\0" * int(rate * SILENCE)
            try:
                for chunk in v.synthesize(req.get("text") or "", syn_config=cfg):
                    conn.sendall(chunk.audio_int16_bytes + gap)
            except (BrokenPipeError, ConnectionResetError):
                pass  # stopped
            last_used = time.monotonic()


def idle_exit():
    while True:
        time.sleep(30)
        if not lock.locked() and time.monotonic() - last_used > IDLE:
            os._exit(0)


def main():
    if os.environ.get("LISTEN_FDS") != "1":
        sys.exit("Start this through speak-selection-voice.socket")
    server = socket.socket(fileno=3)
    threading.Thread(target=idle_exit, daemon=True).start()
    while True:
        conn, _ = server.accept()
        threading.Thread(target=handle, args=(conn,), daemon=True).start()


if __name__ == "__main__":
    main()
