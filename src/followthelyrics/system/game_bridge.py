import logging
import os
import time
from pathlib import Path

logger = logging.getLogger(__name__)

GAME_EXE = "cyberpunk2077.exe"
MOD_DIR = ("plugins", "cyber_engine_tweaks", "mods", "FollowTheLyrics")
FEED = "live.txt"
CONTROL = "control.txt"
STATE = "state.txt"
HEARTBEAT = 1.0


def mod_dir_for(exe_path):
    if not exe_path or os.path.basename(exe_path).lower() != GAME_EXE:
        return None
    folder = Path(exe_path).parent.joinpath(*MOD_DIR)
    return folder if folder.is_dir() else None


def parse_state(text):
    rows = text.splitlines()
    if not rows or rows[-1] != "end":
        return None
    state = {}
    for row in rows[:-1]:
        key, sep, value = row.partition("=")
        if sep and key:
            state[key] = value
    return state


def _clean(text):
    return " ".join(str(text or "").split())


def _color(value):
    text = str(value or "").strip().lower()
    if len(text) == 7 and text[0] == "#":
        try:
            int(text[1:], 16)
        except ValueError:
            return ""
        return text
    return ""


def words_sung(line, pos):
    text, chars = line.text, line.chars
    if not chars or len(chars) != len(text):
        return -1
    sung = 0
    for i, ch in enumerate(text):
        if ch.isspace() or (i > 0 and not text[i - 1].isspace()):
            continue
        if chars[i][0] > pos:
            break
        sung += 1
    return sung


class GameBridge:
    def __init__(self, clock=time.monotonic):
        self.clock = clock
        self.folder: Path | None = None
        self.beat = int(time.time()) % 1_000_000
        self.last = None
        self.sent_at = 0.0

    def attach(self, exe_path):
        folder = mod_dir_for(exe_path)
        if folder is not None and folder != self.folder:
            logger.info("game bridge: %s", folder)
            self.folder = folder
            self.last = None

    def attach_folder(self, path, force=False):
        folder = Path(path) if path else None
        if (
            folder is not None
            and folder.is_dir()
            and (self.folder is None or (force and folder != self.folder))
        ):
            self.folder = folder
            self.last = None
            return True
        return False

    def write_control(self, rows):
        if self.folder is None:
            return False
        return self._put(CONTROL, rows)

    def read_state(self):
        if self.folder is None:
            return None, 0.0
        target = self.folder / STATE
        try:
            age = max(0.0, time.time() - target.stat().st_mtime)
            text = target.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            return None, 0.0
        return parse_state(text), age

    def handles(self, exe_path):
        return self.folder is not None and mod_dir_for(exe_path) == self.folder

    def feed(self, line_id, text, upcoming, chorus, sung=-1, color=""):
        if self.folder is None:
            return
        state = (
            _clean(line_id),
            _clean(text),
            _clean(upcoming),
            bool(chorus),
            int(sung),
            _color(color),
        )
        now = self.clock()
        if state == self.last and now - self.sent_at < HEARTBEAT:
            return
        self.last, self.sent_at = state, now
        self.beat += 1
        line_id, text, upcoming, chorus, sung, color = state
        self._write(
            [
                str(self.beat),
                line_id,
                "1" if chorus else "0",
                str(sung),
                text,
                upcoming,
                color,
            ]
        )

    def close(self):
        if self.folder is not None:
            self._write(["off"])

    def _write(self, rows):
        self._put(FEED, rows)

    def _put(self, name, rows):
        assert self.folder is not None
        target = self.folder / name
        tmp = self.folder / (name + ".tmp")
        try:
            tmp.write_text("\n".join(rows) + "\n", encoding="utf-8")
            os.replace(tmp, target)
        except OSError:
            logger.debug("game bridge write failed", exc_info=True)
            return False
        return True
