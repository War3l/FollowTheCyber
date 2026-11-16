import logging
import os
import time
from pathlib import Path

logger = logging.getLogger(__name__)

GAME_EXE = "cyberpunk2077.exe"
MOD_DIR = ("plugins", "cyber_engine_tweaks", "mods", "FollowTheLyrics")
FEED = "live.txt"
HEARTBEAT = 1.0


def mod_dir_for(exe_path):
    if not exe_path or os.path.basename(exe_path).lower() != GAME_EXE:
        return None
    folder = Path(exe_path).parent.joinpath(*MOD_DIR)
    return folder if folder.is_dir() else None


def _clean(text):
    return " ".join(str(text or "").split())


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

    def handles(self, exe_path):
        return self.folder is not None and mod_dir_for(exe_path) == self.folder

    def feed(self, line_id, text, upcoming, chorus, sung=-1):
        if self.folder is None:
            return
        state = (
            _clean(line_id),
            _clean(text),
            _clean(upcoming),
            bool(chorus),
            int(sung),
        )
        now = self.clock()
        if state == self.last and now - self.sent_at < HEARTBEAT:
            return
        self.last, self.sent_at = state, now
        self.beat += 1
        line_id, text, upcoming, chorus, sung = state
        self._write(
            [
                str(self.beat),
                line_id,
                "1" if chorus else "0",
                str(sung),
                text,
                upcoming,
            ]
        )

    def close(self):
        if self.folder is not None:
            self._write(["off"])

    def _write(self, rows):
        assert self.folder is not None
        target = self.folder / FEED
        tmp = self.folder / (FEED + ".tmp")
        try:
            tmp.write_text("\n".join(rows) + "\n", encoding="utf-8")
            os.replace(tmp, target)
        except OSError:
            logger.debug("game bridge write failed", exc_info=True)
