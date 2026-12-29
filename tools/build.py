"""Build a local .rbxlx place from src/. Usage: python tools/build.py [--qa] [out]

src/<Service>/... maps to the service. Name.server.luau -> Script,
Name.client.luau -> LocalScript, Name.luau -> ModuleScript, directories -> Folder.
Place settings live in src/place.json: { "Service": { "Prop": ["type", value] } }.
--qa also adds qa/place/<Service>/... (never used for release builds).
"""
import json, sys
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
count = 0


def ref():
    global count
    count += 1
    return f"RBX{count:08X}"


def prop(name, kind, value):
    if kind in ("Vector3", "Color3"):
        axes = "XYZ" if kind == "Vector3" else "RGB"
        body = "".join(f"<{a}>{v}</{a}>" for a, v in zip(axes, value))
        return f'<{kind} name="{name}">{body}</{kind}>'
    if kind == "bool":
        value = str(value).lower()
    return f'<{kind} name="{name}">{escape(str(value))}</{kind}>'


def item(cls, name, props="", children=""):
    return (f'<Item class="{cls}" referent="{ref()}"><Properties>'
            f'<string name="Name">{escape(name)}</string>{props}</Properties>{children}</Item>')


def script(path):
    name = path.name[: -len(".luau")]
    cls = "ModuleScript"
    if name.endswith(".server"):
        cls, name = "Script", name[:-7]
    elif name.endswith(".client"):
        cls, name = "LocalScript", name[:-7]
    source = path.read_text(encoding="utf-8")
    if "]]>" in source:
        source = source.replace("]]>", "]]]]><![CDATA[>")
    return item(cls, name, f'<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>')


def children(folder):
    out = []
    for path in sorted(folder.iterdir()):
        if path.is_dir():
            cls = path.name if path.name in ("StarterPlayerScripts", "StarterCharacterScripts") else "Folder"
            out.append(item(cls, path.name, "", children(path)))
        elif path.suffix == ".luau":
            out.append(script(path))
    return "".join(out)


def main():
    args = sys.argv[1:]
    qa = "--qa" in args
    args = [a for a in args if a != "--qa"]
    out = Path(args[0]) if args else ROOT / "build" / ("qa.rbxlx" if qa else "SquadRushEndless.rbxlx")
    settings = {}
    if (ROOT / "src" / "place.json").exists():
        settings = json.loads((ROOT / "src" / "place.json").read_text(encoding="utf-8"))
    roots = [ROOT / "src"] + ([ROOT / "qa" / "place"] if qa else [])
    names = set(settings) | {p.name for r in roots if r.exists() for p in r.iterdir() if p.is_dir()}
    body = ""
    for name in sorted(names):
        props = "".join(prop(k, t, v) for k, (t, v) in settings.get(name, {}).items())
        body += item(name, name, props, "".join(children(r / name) for r in roots if (r / name).is_dir()))
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(f'<roblox version="4">{body}</roblox>', encoding="utf-8")
    print(f"{out} {out.stat().st_size} bytes, {count} instances")


if __name__ == "__main__":
    main()
