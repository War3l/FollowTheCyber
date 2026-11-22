import argparse
import base64
import copy
import json
import os
import shutil
import subprocess
import sys

from PyQt6.QtCore import Qt
from PyQt6.QtGui import QColor
from PyQt6.QtGui import QFont
from PyQt6.QtGui import QFontDatabase
from PyQt6.QtGui import QFontMetricsF
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtGui import QImage
from PyQt6.QtGui import QPainter
from PyQt6.QtGui import QPainterPath

CELL = 256
EM_PX = 150
FONT_FNT = "base/gameplay/gui/fonts/raj/raj-bold.fnt"
CELLS_M = [0.3, 0.45, 0.65, 0.9, 1.3, 1.8, 2.6, 3.6, 5.0]
CHARS = (
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    "abcdefghijklmnopqrstuvwxyz"
    "ÀÂÄÁÇÉÈÊËÍÎÏÓÔÖÚÙÛÜŸÑÆŒ"
    "àâäáçéèêëíîïóôöúùûüÿñæœ"
    "!?.,'\"-:;&()/%+#@*…’«»¿¡"
)
WALL_EV = 0.3
COLORS = (
    ("b", (255, 255, 255)),
    ("r", (255, 70, 70)),
    ("o", (255, 150, 40)),
    ("j", (255, 230, 60)),
    ("v", (80, 255, 110)),
    ("c", (40, 230, 255)),
    ("u", (80, 120, 255)),
    ("p", (230, 80, 255)),
)
GLYPH_DIR = "ftl/cyber/g"
PLANE = "engine/meshes/editor/plane1m.mesh"
TEMPLATE_ENT = (
    "base/environment/decoration/advertising/signage/neon_japanese_text/"
    "neon_kiroshi_optics_logo.ent"
)


def rp(path):
    return {
        "DepotPath": {
            "$type": "ResourcePath",
            "$storage": "string",
            "$value": path.replace("/", chr(92)),
        },
        "Flags": "Default",
    }


def cname(value):
    return {"$type": "CName", "$storage": "string", "$value": value}


def key(ch):
    return "%04x" % ord(ch)


def wkit(cli, *args):
    out = subprocess.run(
        [cli, *args], capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    if "[ 0: Error" in out.stdout:
        sys.exit("WolvenKit a échoué : " + " ".join(args) + "\n" + out.stdout[-2000:])
    return out.stdout


def game_font(cli, game, base_dir):
    ttf = os.path.join(base_dir, FONT_FNT[:-4] + ".ttf")
    if not os.path.isfile(ttf):
        fnt = os.path.join(base_dir, FONT_FNT)
        if not os.path.isfile(fnt + ".json"):
            content = os.path.join(game, "archive", "pc", "content")
            wkit(cli, "extract", content, "-o", base_dir, "-r", r"raj-bold\.fnt$")
            wkit(cli, "convert", "s", fnt, "-o", os.path.dirname(fnt))
        data = json.load(open(fnt + ".json", encoding="utf-8"))
        raw = base64.b64decode(data["Data"]["RootChunk"]["fontBuffer"]["Bytes"])
        open(ttf, "wb").write(raw)
    return ttf


def render(raw_dir, ttf):
    app = QGuiApplication.instance() or QGuiApplication(sys.argv[:1])
    family = QFontDatabase.applicationFontFamilies(QFontDatabase.addApplicationFont(ttf))[0]
    font = QFont(family, 1)
    font.setPixelSize(EM_PX)
    font.setWeight(QFont.Weight.Bold)
    fm = QFontMetricsF(font)
    baseline = CELL / 2 + (fm.ascent() - fm.descent()) / 2
    metrics = {}
    for ch in CHARS:
        img = QImage(CELL, CELL, QImage.Format.Format_ARGB32)
        img.fill(Qt.GlobalColor.transparent)
        p = QPainter(img)
        p.setRenderHint(QPainter.RenderHint.Antialiasing)
        adv = fm.horizontalAdvance(ch)
        path = QPainterPath()
        path.addText(CELL / 2 - adv / 2, baseline, font, ch)
        path.setFillRule(Qt.FillRule.WindingFill)
        path = path.simplified()
        p.fillPath(path, QColor(255, 255, 255))
        p.end()
        img.save(os.path.join(raw_dir, key(ch) + ".png"))
        metrics[ch] = round(adv / EM_PX, 4)
    space = round(fm.horizontalAdvance(" ") / EM_PX, 4)
    render.app = app
    return metrics, space


def lua_string(ch):
    return '"' + ch.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_lua(path, metrics, space):
    lines = ["return {"]
    lines.append("    cellPerEm = %s," % round(CELL / EM_PX, 4))
    lines.append("    space = %s," % space)
    lines.append("    dir = %s," % lua_string(GLYPH_DIR.replace("/", "\\")))
    lines.append("    cells = { %s }," % ", ".join(str(c) for c in CELLS_M))
    lines.append("    colors = {")
    for code, (red, green, blue) in COLORS:
        lines.append("        { code = %s, r = %d, g = %d, b = %d }," % (lua_string(code), red, green, blue))
    lines.append("    },")
    lines.append("    adv = {")
    for ch, adv in metrics.items():
        lines.append("        [%s] = %s," % (lua_string(ch), adv))
    lines.append("    },")
    lines.append("    code = {")
    for ch in metrics:
        lines.append("        [%s] = %s," % (lua_string(ch), lua_string(key(ch))))
    lines.append("    },")
    lines.append("}")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def build_jsons(base_dir, json_dir, metrics):
    mesh_src = json.load(open(os.path.join(base_dir, PLANE + ".json"), encoding="utf-8"))
    ent_src = json.load(open(os.path.join(base_dir, TEMPLATE_ENT + ".json"), encoding="utf-8"))
    root = ent_src["Data"]["RootChunk"]
    data = root["compiledData"]["Data"]
    chunk = [c for c in data["Chunks"] if c["$type"] == "entMeshComponent"][0]
    entity = [c for c in data["Chunks"] if c["$type"] == "entEntity"][0]
    os.makedirs(json_dir, exist_ok=True)
    for ch in metrics:
        k = key(ch)
        texture = rp("%s/%s.xbm" % (GLYPH_DIR, k))
        materials = {}
        for color, (red, green, blue) in COLORS:
            materials["_w" + color] = (
                "base/materials/mesh_decal_emissive.mt",
                [
                    {"$type": "rRef:ITexture", "DiffuseTexture": texture},
                    {
                        "$type": "Color",
                        "DiffuseColor": {"$type": "Color", "Red": red, "Green": green, "Blue": blue, "Alpha": 255},
                    },
                    {"$type": "Float", "DiffuseAlpha": 1},
                    {"$type": "Float", "EmissiveEV": WALL_EV},
                ],
            )
        for variant in materials:
            base_mat, values = materials[variant]
            mesh_path = "%s/%s%s.mesh" % (GLYPH_DIR, k, variant)
            mesh = copy.deepcopy(mesh_src)
            mi = mesh["Data"]["RootChunk"]["preloadLocalMaterialInstances"][0]["Data"]
            mi["baseMaterial"] = rp(base_mat)
            mi["enableMask"] = 0
            mi["values"] = values
            mesh["Header"]["ArchiveFileName"] = ""
            json.dump(mesh, open(os.path.join(json_dir, k + variant + ".mesh.json"), "w", encoding="utf-8"))
            build_ents(ent_src, chunk, entity, json_dir, k, variant, mesh_path)


def build_ents(ent_src, chunk, entity, json_dir, k, variant, mesh_path):
    for n, cell in enumerate(CELLS_M):
        ent = copy.deepcopy(ent_src)
        r = ent["Data"]["RootChunk"]
        comps = []
        for side, q in enumerate(({"i": 0, "j": 0, "k": 0, "r": 1}, {"i": 0, "j": 0, "k": 1, "r": 0})):
            c = copy.deepcopy(chunk)
            c["mesh"] = rp(mesh_path)
            c["meshAppearance"] = cname("default")
            c["name"] = cname("ftl_glyph" if side == 0 else "ftl_glyph_back")
            c["id"] = str(int(chunk["id"]) + side)
            c["localTransform"]["Orientation"] = {"$type": "Quaternion", **q}
            c["visualScale"] = {"$type": "Vector3", "X": cell, "Y": 1, "Z": cell}
            for shadow in ("castShadows", "castLocalShadows", "castRayTracedGlobalShadows", "castRayTracedLocalShadows"):
                c[shadow] = "Never"
            comps.append(c)
        r["compiledData"]["Data"]["Chunks"] = [copy.deepcopy(entity)] + comps
        r["compiledData"]["Data"]["CruidDict"] = {"0": "0", "1": comps[0]["id"], "2": comps[1]["id"]}
        r["components"] = copy.deepcopy(comps)
        r["inplaceResources"] = []
        r["resolvedDependencies"] = [rp(mesh_path)]
        ent["Data"]["EmbeddedFiles"] = []
        ent["Header"]["ArchiveFileName"] = ""
        json.dump(ent, open(os.path.join(json_dir, "%s_%d%s.ent.json" % (k, n + 1, variant)), "w", encoding="utf-8"))


def extract_bases(cli, game, base_dir):
    wanted = [PLANE, TEMPLATE_ENT]
    if all(os.path.isfile(os.path.join(base_dir, w + ".json")) for w in wanted):
        return
    content = os.path.join(game, "archive", "pc", "content")
    pattern = "(editor.plane1m\\.mesh|neon_kiroshi_optics_logo\\.ent)$"
    wkit(cli, "extract", content, "-o", base_dir, "-r", pattern)
    for w in wanted:
        wkit(cli, "convert", "s", os.path.join(base_dir, w), "-o", os.path.dirname(os.path.join(base_dir, w)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--wolvenkit", required=True)
    ap.add_argument("--game", required=True)
    ap.add_argument("--work", required=True)
    ap.add_argument("--lua", required=True)
    args = ap.parse_args()
    base_dir = os.path.join(args.work, "base")
    raw_dir = os.path.join(args.work, "raw", *GLYPH_DIR.split("/"))
    json_dir = os.path.join(args.work, "json")
    for d in (os.path.join(args.work, "raw"), json_dir, os.path.join(args.work, "mod")):
        shutil.rmtree(d, ignore_errors=True)
    os.makedirs(raw_dir)
    extract_bases(args.wolvenkit, args.game, base_dir)
    metrics, space = render(raw_dir, game_font(args.wolvenkit, args.game, base_dir))
    write_lua(args.lua, metrics, space)
    build_jsons(base_dir, json_dir, metrics)
    print("%d lettres, %d tailles" % (len(metrics), len(CELLS_M)))


if __name__ == "__main__":
    main()
