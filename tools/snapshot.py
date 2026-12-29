"""Turns a model export from Studio into models/<name>.rbxm (see AGENTS.md, "Recovery").

Studio prints the export in pieces "S<n>|<base64>|E"; the agent's tool saves each piece
to a text file. Usage: python tools/snapshot.py <name> <folder with the saved pieces> <pieces>

Restoring: python tools/snapshot.py restore <name> writes tools/restore.luau (ignored by Git),
which Studio runs through the sync server. Run it with true to replace the models in the
open place, with false to only compare.
"""
import base64
import re
import sys
from compression import zstd
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RESTORE = """local data = [[%s]]
local HOME = { Assets = game.ReplicatedStorage, Toy = game.ReplicatedStorage, Lobby = workspace }
local raw = game:GetService("EncodingService"):Base64Decode(buffer.fromstring(data))
local out = { "bytes " .. buffer.len(raw) }
for _, item in game:GetService("SerializationService"):DeserializeInstancesAsync(raw) do
	local home = HOME[item.Name]
	local old = home and home:FindFirstChild(item.Name)
	table.insert(out, `{item.Name}: {#item:GetDescendants()} in the file, {old and #old:GetDescendants() or "none"} in the place`)
	if ... == true and home then
		if old then old:Destroy() end
		item.Parent = home
	else
		item:Destroy()
	end
end
return table.concat(out, "\\n")
"""
if sys.argv[1] == "restore":
    data = (ROOT / "models" / f"{sys.argv[2]}.rbxm").read_bytes()
    (ROOT / "tools" / "restore.luau").write_text(RESTORE % base64.b64encode(data).decode(), encoding="utf-8")
    print("wrote tools/restore.luau")
    sys.exit()

name, folder, total = sys.argv[1], Path(sys.argv[2]), int(sys.argv[3])
pieces = {}
for path in sorted(folder.glob("*.txt"), key=lambda p: p.stat().st_mtime):
    found = re.match(r"\s*S(\d+)\|([A-Za-z0-9+/=]+)\|E", path.read_text(encoding="utf-8", errors="ignore"))
    if found:
        pieces[int(found[1])] = found[2]  # the newest file wins
data = zstd.decompress(base64.b64decode("".join(pieces[i] for i in range(1, total + 1))))
assert data.startswith(b"<roblox!"), "not a Roblox binary model"
out = ROOT / "models" / f"{name}.rbxm"
out.write_bytes(data)
print(out, len(data))
