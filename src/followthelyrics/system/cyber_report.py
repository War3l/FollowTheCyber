import json
import os
import platform
import sys
import time
import zipfile
from pathlib import Path

from followthelyrics import logs
from followthelyrics import version
from followthelyrics.config import settings
from followthelyrics.system import cyber_install
from followthelyrics.system import game_bridge

MOD_FILES = (
    game_bridge.STATE,
    game_bridge.CONTROL,
    cyber_install.VERSION_FILE,
)


def default_name():
    return time.strftime("FollowTheCyber-report-%Y%m%d-%H%M.zip")


def summary(link):
    inst = link.install
    folder = link.bridge.folder
    root = cyber_install.root_from_mod_dir(folder) if folder else None
    info = {
        "app_version": version.current(),
        "beta": settings.CYBER_BETA,
        "exe": os.path.basename(sys.executable),
        "system": platform.platform(),
        "dev": link.dev,
        "mod_folder_found": folder is not None,
        "cet_found": bool(root and cyber_install.has_cet(root)),
        "install_status": inst.status if inst else "",
        "bundled_mod": inst.version if inst else "",
        "running_mod": (link.state or {}).get("version", ""),
        "locked_files": list(inst.locked) if inst else [],
        "connected": link.connected(),
        "settings": link.values,
        "radio_offset": link.cfg.get("cyber_radio_offset", 0.0),
    }
    return json.dumps(info, indent=2, ensure_ascii=False)


def write(link, path):
    path = Path(path)
    folder = link.bridge.folder
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("summary.json", summary(link))
        if folder is not None:
            for name in MOD_FILES:
                p = Path(folder) / name
                if p.is_file():
                    z.write(p, f"mod/{name}")
            for p in Path(folder).glob("*.log"):
                z.write(p, f"mod/{p.name}")
        log_dir = Path(logs.LOG_DIR)
        if log_dir.is_dir():
            for p in sorted(log_dir.glob("followthelyrics.log*")):
                z.write(p, f"app/{p.name}")
    return path
