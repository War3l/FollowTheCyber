import logging
import os
import struct
from pathlib import Path

from followthelyrics.lyrics import model
from followthelyrics.lyrics import parsing

logger = logging.getLogger(__name__)

AUDIO_EXTS = frozenset(
    (
        ".mp3",
        ".flac",
        ".ogg",
        ".oga",
        ".opus",
        ".m4a",
        ".mp4",
        ".aac",
        ".alac",
        ".wav",
        ".wv",
        ".ape",
        ".mpc",
        ".wma",
        ".aiff",
        ".aif",
        ".dsf",
        ".tak",
    )
)
LYRIC_KEYS = (
    "SYNCEDLYRICS",
    "LYRICS",
    "UNSYNCEDLYRICS",
    "UNSYNCED LYRICS",
    "SYNCED LYRICS",
    "LYRICS-ENG",
)
MAX_TAG_BYTES = 4_000_000
MAX_LRC_BYTES = 1_000_000
MIN_LINES = 3


def _lines(text):
    if not text or "[" not in text:
        return None
    try:
        lines = parsing.parse_lrc(text)
    except Exception:
        logger.debug("_lines failed", exc_info=True)
        return None
    return lines if len(lines) >= MIN_LINES else None


def _read_text(path):
    try:
        with open(path, "rb") as f:
            raw = f.read(MAX_LRC_BYTES)
    except OSError:
        return ""
    for enc in ("utf-8-sig", "utf-16", "cp1252"):
        try:
            text = raw.decode(enc)
        except UnicodeDecodeError:
            continue
        if enc != "utf-16" or text.count("[") > 2:
            return text
    return ""


def _vorbis(data, pos=0):
    tags: dict[str, str] = {}
    try:
        (vendor,) = struct.unpack_from("<I", data, pos)
        pos += 4 + vendor
        (count,) = struct.unpack_from("<I", data, pos)
        pos += 4
        for _ in range(min(count, 10_000)):
            (size,) = struct.unpack_from("<I", data, pos)
            pos += 4
            entry = data[pos : pos + size].decode("utf-8", "replace")
            pos += size
            key, sep, value = entry.partition("=")
            if sep:
                tags.setdefault(key.upper(), value)
    except struct.error:
        pass
    return tags


def _flac(f):
    tags: dict[str, str] = {}
    f.seek(4)
    while True:
        head = f.read(4)
        if len(head) < 4:
            return tags
        last, kind = head[0] & 0x80, head[0] & 0x7F
        size = int.from_bytes(head[1:], "big")
        if kind == 4 and size <= MAX_TAG_BYTES:
            tags.update(_vorbis(f.read(size)))
        else:
            f.seek(size, os.SEEK_CUR)
        if last:
            return tags


def _ogg(f):
    data = f.read(MAX_TAG_BYTES)
    for magic in (b"\x03vorbis", b"OpusTags"):
        at = data.find(magic)
        if at >= 0:
            return _vorbis(data, at + len(magic))
    return {}


def _id3_text(enc, raw):
    codec = {0: "latin-1", 1: "utf-16", 2: "utf-16-be", 3: "utf-8"}.get(enc)
    if codec is None:
        return ""
    return raw.decode(codec, "replace").replace("\x00", "\n").strip()


def _id3_split(enc, raw):
    sep = b"\x00\x00" if enc in (1, 2) else b"\x00"
    at = 0
    while True:
        at = raw.find(sep, at)
        if at < 0:
            return raw, b""
        if len(sep) == 1 or at % 2 == 0:
            return raw[:at], raw[at + len(sep) :]
        at += 1


def _id3(f):
    head = f.read(10)
    if len(head) < 10 or head[:3] != b"ID3":
        return {}
    major = head[3]
    size = 0
    for b in head[6:10]:
        size = (size << 7) | (b & 0x7F)
    data = f.read(min(size, MAX_TAG_BYTES))
    tags: dict[str, str] = {}
    pos = 0
    while pos + 10 <= len(data):
        frame = data[pos : pos + 4]
        if not frame.strip(b"\x00"):
            break
        raw = data[pos + 4 : pos + 8]
        if major >= 4:
            n = 0
            for b in raw:
                n = (n << 7) | (b & 0x7F)
        else:
            n = int.from_bytes(raw, "big")
        body = data[pos + 10 : pos + 10 + n]
        pos += 10 + n
        if not body:
            continue
        enc = body[0]
        name = frame.decode("latin-1")
        if name == "TIT2":
            tags.setdefault("TITLE", _id3_text(enc, body[1:]))
        elif name == "TPE1":
            tags.setdefault("ARTIST", _id3_text(enc, body[1:]))
        elif name == "USLT":
            _desc, text = _id3_split(enc, body[4:])
            tags.setdefault("LYRICS", _id3_text(enc, text))
        elif name == "TXXX":
            desc, text = _id3_split(enc, body[1:])
            key = _id3_text(enc, desc).upper()
            if key in LYRIC_KEYS:
                tags.setdefault(key, _id3_text(enc, text))
    return tags


def _atoms(f, end):
    while f.tell() + 8 <= end:
        start = f.tell()
        head = f.read(8)
        size = int.from_bytes(head[:4], "big")
        kind = head[4:]
        if size == 1:
            size = int.from_bytes(f.read(8), "big")
        elif size == 0:
            size = end - start
        if size < 8:
            return
        yield kind, start, start + size
        f.seek(start + size)


def _mp4(f):
    f.seek(0, os.SEEK_END)
    end = f.tell()
    names = {b"\xa9lyr": "LYRICS", b"\xa9nam": "TITLE", b"\xa9ART": "ARTIST"}
    tags: dict[str, str] = {}

    def walk(stop, path):
        for kind, start, finish in list(_atoms(f, stop)):
            if path == (b"moov", b"udta", b"meta", b"ilst"):
                if kind in names:
                    f.seek(start + 8)
                    for sub, s0, s1 in list(_atoms(f, finish)):
                        if sub == b"data" and s1 - s0 <= MAX_TAG_BYTES:
                            f.seek(s0 + 16)
                            text = f.read(s1 - s0 - 16)
                            tags.setdefault(
                                names[kind], text.decode("utf-8", "replace")
                            )
                continue
            if kind in (b"moov", b"udta", b"meta", b"ilst"):
                f.seek(start + (12 if kind == b"meta" else 8))
                walk(finish, (*path, kind))

    f.seek(0)
    walk(end, ())
    return tags


def _ape(f):
    try:
        f.seek(-160, os.SEEK_END)
    except OSError:
        return {}
    tail = f.read(160)
    at = tail.rfind(b"APETAGEX")
    if at < 0 or len(tail) - at < 32:
        return {}
    size, count = struct.unpack_from("<II", tail, at + 12)
    if size > MAX_TAG_BYTES:
        return {}
    f.seek(-(len(tail) - at) - size + 32, os.SEEK_END)
    data = f.read(size - 32)
    tags: dict[str, str] = {}
    pos = 0
    for _ in range(min(count, 10_000)):
        if pos + 8 > len(data):
            break
        n, _flags = struct.unpack_from("<II", data, pos)
        pos += 8
        key_end = data.find(b"\x00", pos)
        if key_end < 0:
            break
        key = data[pos:key_end].decode("latin-1").upper()
        value = data[key_end + 1 : key_end + 1 + n]
        pos = key_end + 1 + n
        tags.setdefault(key, value.decode("utf-8", "replace"))
    return tags


def read_tags(path):
    try:
        with open(path, "rb") as f:
            magic = f.read(12)
            f.seek(0)
            if magic[:4] == b"fLaC":
                tags = _flac(f)
            elif magic[:4] == b"OggS":
                tags = _ogg(f)
            elif magic[4:8] == b"ftyp":
                tags = _mp4(f)
            elif magic[:3] == b"ID3":
                tags = _id3(f)
            else:
                tags = {}
            if not any(k in tags for k in LYRIC_KEYS):
                for key, value in _ape(f).items():
                    tags.setdefault(key, value)
            return tags
    except (OSError, ValueError, struct.error):
        logger.debug("read_tags failed: %s", path, exc_info=True)
        return {}


def _same(a, b):
    a, b = parsing.simplify(a), parsing.simplify(b)
    return bool(a) and a == b


def _title_fits(path, tags, title):
    if tags.get("TITLE"):
        return _same(tags["TITLE"], title) or _same(
            parsing.clean_title(tags["TITLE"]), parsing.clean_title(title)
        )
    want = parsing.simplify(parsing.clean_title(title))
    return bool(want) and want in parsing.simplify(Path(path).stem)


def from_audio(path):
    p = Path(path)
    for lrc in (p.with_suffix(".lrc"), p.parent / "Lyrics" / (p.stem + ".lrc")):
        if lrc.is_file():
            lines = _lines(_read_text(lrc))
            if lines:
                return lines
    tags = read_tags(p)
    for key in LYRIC_KEYS:
        lines = _lines(tags.get(key, ""))
        if lines:
            return lines
    return None


def pick_audio(paths, title):
    audio = [
        p for p in dict.fromkeys(paths) if Path(p).suffix.lower() in AUDIO_EXTS
    ]
    fitting = [p for p in audio if _title_fits(p, read_tags(p), title)]
    if fitting:
        return fitting
    return audio if len(audio) == 1 else []


def lyric_dirs(player_dirs=()):
    out: list[Path] = []
    appdata = os.environ.get("APPDATA")
    if appdata:
        out.extend(
            Path(appdata) / name / "lyrics"
            for name in ("foobar2000-v2", "foobar2000")
        )
    for d in player_dirs:
        out.extend((Path(d) / "profile" / "lyrics", Path(d) / "lyrics"))
    home = Path.home()
    out.extend((home / "Music" / "Lyrics", home / "Music" / "lyrics"))
    return [d for d in dict.fromkeys(out) if d.is_dir()]


def from_dirs(title, artist, dirs):
    a = parsing.simplify(artist)
    wanted: set[str] = set()
    for t in {
        parsing.simplify(parsing.clean_title(title)),
        parsing.simplify(title),
    }:
        if t:
            wanted.update((f"{a} {t}".strip(), t, f"{t} {a}".strip()))
    if not wanted:
        return None
    for d in dirs:
        try:
            names = [
                e for e in os.scandir(d) if e.name.lower().endswith(".lrc")
            ]
        except OSError:
            continue
        for entry in names:
            if parsing.simplify(entry.name[:-4]) in wanted:
                lines = _lines(_read_text(entry.path))
                if lines:
                    return lines
    return None


def find(title, artist, paths=(), player_dirs=()) -> list[model.Line] | None:
    for path in pick_audio(paths, title):
        lines = from_audio(path)
        if lines:
            return lines
    return from_dirs(title, artist, lyric_dirs(player_dirs))
