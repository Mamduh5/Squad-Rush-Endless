"""Turns a model export from Studio into models/<name>.rbxm (see AGENTS.md, "Recovery").

Studio prints the export in pieces "S<n>|<base64>|E"; the agent's tool saves each piece
to a text file. Usage: python tools/snapshot.py <name> <folder with the saved pieces> <pieces>
"""
import base64
import re
import sys
from compression import zstd
from pathlib import Path

name, folder, total = sys.argv[1], Path(sys.argv[2]), int(sys.argv[3])
pieces = {}
for path in sorted(folder.glob("*.txt"), key=lambda p: p.stat().st_mtime):
    found = re.match(r"\s*S(\d+)\|([A-Za-z0-9+/=]+)\|E", path.read_text(encoding="utf-8", errors="ignore"))
    if found:
        pieces[int(found[1])] = found[2]  # the newest file wins
data = zstd.decompress(base64.b64decode("".join(pieces[i] for i in range(1, total + 1))))
assert data.startswith(b"<roblox!"), "not a Roblox binary model"
out = Path(__file__).resolve().parent.parent / "models" / f"{name}.rbxm"
out.write_bytes(data)
print(out, len(data))
