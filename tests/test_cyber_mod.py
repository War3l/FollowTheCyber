import os
import time

from followthelyrics.playback import worker
from followthelyrics.system import cyber_mod
from followthelyrics.system import game_bridge


def make_mod(tmp_path):
    mod = tmp_path / "mod"
    mod.mkdir()
    return mod


def write_state(mod, rows, age=0.0):
    path = mod / game_bridge.STATE
    path.write_text("\n".join([*rows, "end"]) + "\n", encoding="utf-8")
    if age:
        t = time.time() - age
        os.utime(path, (t, t))


def read_control(mod):
    rows = (mod / game_bridge.CONTROL).read_text(encoding="utf-8").splitlines()
    return dict(r.split("=", 1) for r in rows if "=" in r), rows[-1]


class Clock:
    def __init__(self):
        self.now = 100.0

    def __call__(self):
        return self.now


def make_link(tmp_path, cfg=None):
    mod = make_mod(tmp_path)
    cfg = {"cyber_dir": str(mod), **(cfg or {})}
    saves = []
    clock = Clock()
    bridge = game_bridge.GameBridge()
    link = cyber_mod.CyberLink(cfg, bridge, lambda: saves.append(1), clock)
    return link, mod, cfg, clock, saves


def test_clean_keeps_valid_values_and_bounds_numbers():
    values = cyber_mod.clean(
        {
            "show": "walls",
            "size": 9,
            "dist": 2,
            "glow": "x",
            "walls": "yes",
            "font": "?",
        }
    )
    assert values["dist"] == 5.0
    assert values["show"] == "walls"
    assert values["size"] == 2.5
    assert values["glow"] == cyber_mod.DEFAULTS["glow"]
    assert values["walls"] is True
    assert values["font"] == "rajdhani"


def test_show_decides_walls_and_always_uses_3d_letters_without_wall():
    sky = cyber_mod.clean({"show": "sky", "open": "fake", "tags": False})
    assert (sky["walls"], sky["tags"], sky["open"]) == (False, True, "sky")
    both = cyber_mod.clean({"show": "both", "walls": False})
    assert (both["walls"], both["open"]) == (True, "sky")
    assert cyber_mod.clean({"walls": False})["show"] == "sky"
    assert cyber_mod.clean({"walls": True})["show"] == "both"


def test_control_rows_end_with_a_marker():
    rows = cyber_mod.control_rows(
        {"show": "walls", "size": 1.3}, 7, "3 test_line"
    )
    keys = dict(r.split("=", 1) for r in rows if "=" in r)
    assert rows[-1] == "end"
    assert keys["rev"] == "7"
    assert keys["cmd"] == "3 test_line"
    assert keys["show"] == "walls"
    assert keys["walls"] == "1"
    assert keys["open"] == "sky"
    assert keys["size"] == "1.30"
    assert keys["dist"] == "9.0"
    assert keys["radio"] == "1"


def test_state_without_end_marker_is_ignored(tmp_path):
    mod = make_mod(tmp_path)
    (mod / game_bridge.STATE).write_text("rev=1\nstatus=ok\n", encoding="utf-8")
    bridge = game_bridge.GameBridge()
    bridge.attach_folder(str(mod))
    state, _age = bridge.read_state()
    assert state is None


def test_link_sends_settings_as_soon_as_it_knows_the_mod(tmp_path):
    link, mod, _cfg, _clock, _saves = make_link(tmp_path)
    link.poll()
    keys, last = read_control(mod)
    assert last == "end"
    assert keys["rev"] == str(link.rev)
    assert keys["open"] == "sky"
    assert keys["color"] == "sky"
    assert keys["style"] == "kinetic"


def test_changing_a_setting_bumps_the_revision(tmp_path):
    link, mod, cfg, _clock, saves = make_link(tmp_path)
    link.poll()
    before = link.rev
    link.set("show", "sky")
    keys, _ = read_control(mod)
    assert link.rev == before + 1
    assert keys["show"] == "sky"
    assert keys["walls"] == "0"
    assert cfg["cyber_mod"]["show"] == "sky"
    assert saves


def test_link_resends_when_the_mod_has_older_settings(tmp_path):
    link, mod, _cfg, clock, _saves = make_link(tmp_path)
    link.poll()
    (mod / game_bridge.CONTROL).unlink()
    write_state(mod, ["rev=1", "open=sky"])
    clock.now += 5
    link.poll()
    assert (mod / game_bridge.CONTROL).exists()


def test_settings_changed_in_game_come_back_to_the_app(tmp_path):
    link, mod, cfg, clock, _saves = make_link(tmp_path)
    link.poll()
    rows = [f"rev={link.rev}", "show=walls", "size=1.70", "dist=14.0"]
    write_state(mod, [*rows, "open=fake", "style=karaoke"])
    clock.now += 5
    link.poll()
    assert cfg["cyber_mod"]["show"] == "walls"
    assert cfg["cyber_mod"]["size"] == 1.7
    assert cfg["cyber_mod"]["dist"] == 14.0
    assert cfg["cyber_mod"]["open"] == "sky"
    assert cfg["cyber_mod"]["style"] == "karaoke"
    keys, _ = read_control(mod)
    assert keys["show"] == "walls"


def test_fresh_edit_is_not_overwritten_by_an_old_state(tmp_path):
    link, mod, cfg, clock, _saves = make_link(tmp_path)
    link.poll()
    link.set("size", 2.0)
    write_state(mod, [f"rev={link.rev}", "size=1.00"])
    clock.now += 0.4
    link.poll()
    assert cfg["cyber_mod"]["size"] == 2.0


def test_commands_get_a_new_id_each_time(tmp_path):
    link, mod, _cfg, _clock, _saves = make_link(tmp_path)
    link.command("test_line")
    first, _ = read_control(mod)
    link.command("test_line")
    second, _ = read_control(mod)
    assert first["cmd"].endswith(" test_line")
    assert first["cmd"] != second["cmd"]


def test_split_track_reads_artist_then_title():
    assert cyber_mod.split_track("Night Crew - Neon Rain") == (
        "Neon Rain",
        "Night Crew",
    )
    assert cyber_mod.split_track("Neon Rain") == ("Neon Rain", "")


def radio_state(**kw):
    state = {
        "radio_on": "1",
        "radio_fresh": "1",
        "radio_track": "Night Crew - Neon Rain",
        "radio_station": "89.7 Growl FM",
        "radio_elapsed": "12.5",
    }
    state.update(kw)
    return state


def test_radio_track_uses_the_time_since_the_song_started():
    np = cyber_mod.radio_track(radio_state(), 0.5, 1.0)
    assert np.title == "Neon Rain"
    assert np.artist == "Night Crew"
    assert np.album == "89.7 Growl FM"
    assert np.position == 14.0
    assert np.playing
    assert np.app == worker.RADIO_APP


def test_radio_track_waits_when_the_song_was_already_playing():
    assert cyber_mod.radio_track(radio_state(radio_fresh="0"), 0, 0) is None
    assert cyber_mod.radio_track(radio_state(radio_on="0"), 0, 0) is None
    assert cyber_mod.radio_track(radio_state(), 10, 0) is None


def test_radio_feed_advances_with_the_clock():
    clock = Clock()
    feed = cyber_mod.RadioFeed(clock)
    feed.update(radio_state(radio_elapsed="3"), 0.0)
    clock.now += 2
    assert feed().position == 5.0
    feed.active = False
    assert feed() is None


class FakeTrack:
    def __init__(self, playing):
        self.playing = playing


def test_worker_prefers_pc_music_over_the_radio():
    w = worker.MediaWorker.__new__(worker.MediaWorker)
    radio = object()
    w.radio = lambda: radio
    playing = FakeTrack(True)
    paused = FakeTrack(False)
    assert w._with_radio(playing) is playing
    assert w._with_radio(paused) is radio
    assert w._with_radio(None) is radio
    w.radio = lambda: None
    assert w._with_radio(paused) is paused


def test_language_goes_to_the_mod_and_comes_back():
    rows = cyber_mod.control_rows({"lang": "es"}, 1, app_lang="fr")
    keys = dict(r.split("=", 1) for r in rows if "=" in r)
    assert keys["lang"] == "es"
    assert keys["applang"] == "fr"
    assert cyber_mod.clean({})["lang"] == "auto"
    assert cyber_mod.clean({"lang": "xx"})["lang"] == "auto"
    assert cyber_mod.from_state({"lang": "zh"})["lang"] == "zh"
