import contextlib
import os
import time
from pathlib import Path

from followthelyrics import i18n
from followthelyrics.config import settings
from followthelyrics.playback import track
from followthelyrics.system import cyber_install

RADIO_APP = "cyberpunk-radio"
STATE_FRESH = 3.0

TOGGLES = (
    "enabled",
    "walls",
    "tags",
    "rotflip",
    "flipy",
    "radio",
    "ground",
    "onads",
    "lookup",
)
CHOICES = {
    "show": ("sky", "walls", "both"),
    "open": ("sky", "air", "fake"),
    "style": ("kinetic", "karaoke"),
    "color": ("sky", "album", "white"),
    "font": ("rajdhani", "orbitron", "custom"),
    "lang": ("auto", "en", "fr", "es", "zh"),
}
NUMBERS = {
    "size": (0.4, 2.5),
    "dist": (5.0, 25.0),
    "glow": (0.0, 0.35),
    "pos": (0.25, 2.5),
    "track": (0.0, 0.4),
    "wallshare": (0.0, 100.0),
}
DEFAULTS = {
    "enabled": True,
    "walls": True,
    "tags": True,
    "rotflip": False,
    "flipy": False,
    "radio": True,
    "ground": False,
    "onads": False,
    "lookup": True,
    "show": "both",
    "open": "sky",
    "style": "kinetic",
    "color": "sky",
    "font": "rajdhani",
    "lang": "auto",
    "size": 1.0,
    "dist": 9.0,
    "glow": 0.1,
    "pos": 1.0,
    "track": 0.0,
    "wallshare": 50.0,
    "fontpath": "",
}
RADIO_OFFSET = (-15.0, 15.0)
DERIVED = ("walls", "tags", "open")


def enabled():
    return settings.CYBER or bool(os.environ.get("FTL_CYBER"))


def dev():
    return settings.CYBER_DEV or bool(os.environ.get("FTL_DEV"))


def clean(values):
    out = dict(DEFAULTS)
    if not isinstance(values, dict):
        return out
    for key in TOGGLES:
        if isinstance(values.get(key), bool):
            out[key] = values[key]
    for key, allowed in CHOICES.items():
        if values.get(key) in allowed:
            out[key] = values[key]
    for key, (lo, hi) in NUMBERS.items():
        with contextlib.suppress(KeyError, TypeError, ValueError):
            out[key] = min(hi, max(lo, float(values[key])))
    if (
        values.get("show") not in CHOICES["show"]
        and values.get("walls") is False
    ):
        out["show"] = "sky"
    if isinstance(values.get("fontpath"), str):
        out["fontpath"] = " ".join(values["fontpath"].split())[:200]
    out["walls"] = out["show"] != "sky"
    out["tags"] = True
    out["open"] = "sky"
    return out


def from_state(state):
    values = {}
    for key in TOGGLES:
        if key in DERIVED:
            continue
        if state.get(key) in ("0", "1"):
            values[key] = state[key] == "1"
    for key, allowed in CHOICES.items():
        if key not in DERIVED and state.get(key) in allowed:
            values[key] = state[key]
    for key in NUMBERS:
        with contextlib.suppress(KeyError, TypeError, ValueError):
            values[key] = float(state[key])
    return values


def differs(cfg_values, state_values):
    changed = {}
    for key, value in state_values.items():
        old = cfg_values.get(key)
        if key in NUMBERS:
            if old is None or abs(float(old) - value) > 0.006:
                changed[key] = value
        elif old != value:
            changed[key] = value
    return changed


def control_rows(values, rev, cmd="", dev_mode=False, app_lang="en"):
    v = clean(values)
    rows = [f"rev={rev}", f"cmd={cmd}", f"dev={'1' if dev_mode else '0'}"]
    rows.append(f"applang={app_lang}")
    rows.extend(f"{key}={'1' if v[key] else '0'}" for key in TOGGLES)
    rows.extend(f"{key}={v[key]}" for key in CHOICES)
    rows.append(f"size={v['size']:.2f}")
    rows.append(f"dist={v['dist']:.1f}")
    rows.append(f"glow={v['glow']:.3f}")
    rows.append(f"pos={v['pos']:.2f}")
    rows.append(f"track={v['track']:.2f}")
    rows.append(f"wallshare={v['wallshare']:.0f}")
    rows.append(f"fontpath={v['fontpath']}")
    rows.append("end")
    return rows


def split_track(text):
    text = " ".join(str(text or "").split())
    for sep in (" - ", " – ", " — "):
        if sep in text:
            artist, title = text.split(sep, 1)
            if artist.strip() and title.strip():
                return title.strip(), track.clean_artist(artist.strip())
    return text, ""


def radio_track(state, age, offset=0.0):
    if not state or age > STATE_FRESH or state.get("radio_on") != "1":
        return None
    if state.get("radio_fresh") != "1":
        return None
    name = state.get("radio_track", "")
    title, artist = split_track(name)
    if not title:
        return None
    try:
        elapsed = float(state.get("radio_elapsed", "0"))
    except ValueError:
        elapsed = 0.0
    return track.NowPlaying(
        title=title,
        artist=artist,
        album=state.get("radio_station", ""),
        duration=0.0,
        position=max(0.0, elapsed + age + offset),
        playing=True,
        app=RADIO_APP,
    )


class RadioFeed:
    def __init__(self, clock=time.monotonic):
        self.clock = clock
        self.state = None
        self.read_at = 0.0
        self.offset = 0.0
        self.active = True

    def update(self, state, age):
        self.state = state
        self.read_at = self.clock() - age

    def __call__(self):
        if not self.active or self.state is None:
            return None
        return radio_track(self.state, self.clock() - self.read_at, self.offset)


def clean_offset(value):
    try:
        return min(RADIO_OFFSET[1], max(RADIO_OFFSET[0], float(value)))
    except (TypeError, ValueError):
        return 0.0


class CyberLink:
    EDIT_HOLD = 1.5
    RESEND = 1.0
    RETRY = 15.0

    def __init__(self, cfg, bridge, save, clock=time.monotonic, bundle=None):
        self.cfg = cfg
        self.bridge = bridge
        self.save = save
        self.clock = clock
        self.dev = dev()
        self.bundle = bundle
        self.install = None
        self.tried = {}
        cfg["cyber_mod"] = clean(cfg.get("cyber_mod"))
        cfg["cyber_radio_offset"] = clean_offset(cfg.get("cyber_radio_offset"))
        self.rev = int(time.time()) % 1_000_000
        self.cmd_id = self.rev * 10
        self.cmd = ""
        self.edited_at = -1e9
        self.resent_at = -1e9
        self.state = None
        self.age = 0.0
        self.sent_folder = None
        self.radio = RadioFeed(clock)
        self.radio.offset = cfg["cyber_radio_offset"]
        self.radio.active = self.radio_on()
        root = cyber_install.root_from_mod_dir(cfg.get("cyber_dir"))
        if cyber_install.is_game_root(root):
            self.set_up(root)
        bridge.attach_folder(cfg.get("cyber_dir"))

    def set_up(self, root, force=False):
        root = Path(root)
        now = self.clock()
        if root in self.tried and not force:
            locked = (
                self.install is not None and self.install.status == "locked"
            )
            if not locked or now - self.tried[root] < self.RETRY:
                return self.install
        self.tried[root] = now
        try:
            self.install = cyber_install.install(root, self.bundle)
        except OSError:
            self.install = cyber_install.Result("failed", root)
        if self.install.ok or self.install.status == "locked":
            mod = cyber_install.mod_dir(root)
            if self.bridge.attach_folder(mod, force=force):
                self.sent_folder = None
        return self.install

    def prepare(self, exe_path):
        root = cyber_install.root_from_exe(exe_path)
        if root is not None and cyber_install.is_game_root(root):
            self.set_up(root)

    def choose(self, path):
        root = Path(path)
        for cand in (root, *root.parents):
            if cyber_install.is_game_root(cand):
                return self.set_up(cand, force=True)
        self.install = cyber_install.Result("not_game", root)
        return self.install

    def outdated(self):
        if (
            not self.connected()
            or self.install is None
            or not self.install.version
        ):
            return False
        return (self.state or {}).get("version", "") != self.install.version

    def missing(self):
        if self.connected():
            return (self.state or {}).get("missing", "")
        return ""

    @property
    def values(self):
        return self.cfg["cyber_mod"]

    def radio_on(self):
        return self.dev and self.values["radio"]

    def set(self, key, value):
        values = dict(self.values)
        values[key] = value
        values = clean(values)
        if values == self.values:
            return
        self.cfg["cyber_mod"] = values
        self.radio.active = self.radio_on()
        self.rev += 1
        self.edited_at = self.clock()
        self.save()
        self.send()

    def set_offset(self, value):
        self.cfg["cyber_radio_offset"] = clean_offset(value)
        self.radio.offset = self.cfg["cyber_radio_offset"]
        self.save()

    def command(self, name):
        self.cmd_id += 1
        self.cmd = f"{self.cmd_id} {name}"
        return self.send()

    def send(self):
        values = dict(self.values, radio=self.radio_on())
        return self.bridge.write_control(
            control_rows(values, self.rev, self.cmd, self.dev, i18n.language())
        )

    def connected(self):
        return self.state is not None and self.age <= STATE_FRESH

    def hides_overlay(self, exe_path):
        return (
            self.connected()
            or cyber_install.root_from_exe(exe_path) is not None
        )

    def poll(self):
        folder = self.bridge.folder
        if folder is not None and str(folder) != self.cfg.get("cyber_dir"):
            self.cfg["cyber_dir"] = str(folder)
            self.save()
        if folder != self.sent_folder:
            self.sent_folder = folder
            if folder is not None:
                self.send()
        state, age = self.bridge.read_state()
        self.state, self.age = state, age
        self.radio.update(state, age)
        if not self.connected():
            inst = self.install
            if inst is not None and inst.status == "locked" and inst.root:
                self.set_up(inst.root)
            return
        now = self.clock()
        if state.get("rev") != str(self.rev):
            if now - self.resent_at >= self.RESEND:
                self.resent_at = now
                self.send()
            return
        if now - self.edited_at < self.EDIT_HOLD:
            return
        theirs = from_state(state)
        if not self.dev:
            theirs.pop("radio", None)
        changed = differs(self.values, theirs)
        if changed:
            values = dict(self.values)
            values.update(changed)
            self.cfg["cyber_mod"] = clean(values)
            self.radio.active = self.radio_on()
            self.save()
            self.send()
