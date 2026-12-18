"""Play text through the voice server: voice-client.py <socket> <model> <length-scale> <text-file> [--ping]"""
import json, socket, subprocess, sys

sock, model, length, text_file = sys.argv[1:5]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
try:
    s.connect(sock)
except OSError:
    sys.exit(3)
if "--ping" in sys.argv:
    s.sendall((json.dumps({"model": model, "ping": True}) + "\n").encode())
    sys.exit(0)
with open(text_file, encoding="utf-8") as f:
    text = f.read()
s.sendall((json.dumps({"model": model, "length_scale": float(length), "text": text}) + "\n").encode())
r = s.makefile("rb")
head = r.readline()
if not head.startswith(b"RATE "):
    sys.exit(3)
p = subprocess.Popen(["pw-cat", "--playback", "--raw", "--rate", head.split()[1].decode(),
                      "--channels", "1", "--format", "s16", "-"], stdin=subprocess.PIPE)
try:
    while chunk := r.read1(65536):
        p.stdin.write(chunk)
    p.stdin.close()
except BrokenPipeError:
    pass
sys.exit(p.wait())
