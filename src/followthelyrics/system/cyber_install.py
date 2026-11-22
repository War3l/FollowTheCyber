import dataclasses
import hashlib
import logging
import os
import sys
from pathlib import Path

from followthelyrics.config import settings
from followthelyrics.system import game_bridge

logger = logging.getLogger(__name__)

MOD_REL = ("bin", "x64", *game_bridge.MOD_DIR)
CET_REL = ("bin", "x64", "plugins", "cyber_engine_tweaks")
EXE_REL = ("bin", "x64", "Cyberpunk2077.exe")
CODEWARE_REL = ("red4ext", "plugins", "Codeware")
FILES = (
    (*MOD_REL, "init.lua"),
    (*MOD_REL, "glyphs.lua"),
    ("archive", "pc", "mod", "FollowTheCyber.archive"),
)
VERSION_FILE = "version.txt"


def bundle_dir():
    if settings.FROZEN:
        base = Path(getattr(sys, "_MEIPASS", os.path.dirname(sys.executable)))
        return base / "followthelyrics" / "cybermod"
    return Path(settings.PROJECT_ROOT) / "mods" / "cyberpunk"


def bundle_version(src=None):
    src = Path(src) if src else bundle_dir()
    h = hashlib.sha1()
    for rel in FILES:
        try:
            h.update((src.joinpath(*rel)).read_bytes())
        except OSError:
            return ""
    return h.hexdigest()[:10]


def root_from_exe(exe_path):
    if not exe_path:
        return None
    if os.path.basename(exe_path).lower() != game_bridge.GAME_EXE:
        return None
    return Path(exe_path).parent.parent.parent


def root_from_mod_dir(path):
    if not path:
        return None
    p = Path(path)
    return (
        p.parents[len(MOD_REL) - 1] if len(p.parents) >= len(MOD_REL) else None
    )


def is_game_root(root):
    return root is not None and Path(root).joinpath(*EXE_REL).is_file()


def has_cet(root):
    return Path(root).joinpath(*CET_REL).is_dir()


def has_codeware(root):
    return Path(root).joinpath(*CODEWARE_REL).is_dir()


def mod_dir(root):
    return Path(root).joinpath(*MOD_REL)


@dataclasses.dataclass
class Result:
    status: str
    root: Path | None = None
    version: str = ""
    locked: tuple[str, ...] = ()

    @property
    def ok(self):
        return self.status in ("installed", "updated", "up_to_date")


def _same(target, data):
    try:
        return (
            target.stat().st_size == len(data) and target.read_bytes() == data
        )
    except OSError:
        return False


def _put(target, data):
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_name(target.name + ".tmp")
    tmp.write_bytes(data)
    try:
        os.replace(tmp, target)
    except OSError:
        tmp.unlink(missing_ok=True)
        raise


def install(root, src=None):
    root = Path(root)
    src = Path(src) if src else bundle_dir()
    if not is_game_root(root):
        return Result("not_game", root)
    if not has_cet(root):
        return Result("no_cet", root)
    version = bundle_version(src)
    if not version:
        return Result("no_bundle", root)
    fresh = not mod_dir(root).joinpath("init.lua").exists()
    changed, locked = False, []
    for rel in FILES:
        data = src.joinpath(*rel).read_bytes()
        target = root.joinpath(*rel)
        if _same(target, data):
            continue
        try:
            _put(target, data)
            changed = True
        except OSError:
            logger.info("cyber install: %s is locked", target)
            locked.append("/".join(rel))
    if locked:
        return Result("locked", root, version, tuple(locked))
    stamp = mod_dir(root) / VERSION_FILE
    if not _same(stamp, (version + "\n").encode()):
        _put(stamp, (version + "\n").encode())
    if fresh:
        status = "installed"
    else:
        status = "updated" if changed else "up_to_date"
    logger.info("cyber install: %s in %s (%s)", status, root, version)
    return Result(status, root, version)
