from followthelyrics.lyrics import model
from followthelyrics.system import game_bridge


def make_game(tmp_path, with_mod=True):
    exe = tmp_path / "bin" / "x64" / "Cyberpunk2077.exe"
    exe.parent.mkdir(parents=True)
    exe.write_bytes(b"")
    mod = exe.parent.joinpath(*game_bridge.MOD_DIR)
    if with_mod:
        mod.mkdir(parents=True)
    return exe, mod


def read(mod):
    return (mod / game_bridge.FEED).read_text(encoding="utf-8").splitlines()


def test_writes_current_line_into_the_mod_folder(tmp_path):
    exe, mod = make_game(tmp_path)
    bridge = game_bridge.GameBridge(clock=lambda: 0.0)
    bridge.attach(str(exe))

    bridge.feed("song#3", "Monte le son", "Encore\nune fois", True, 2)

    rows = read(mod)
    assert rows[1:6] == ["song#3", "1", "2", "Monte le son", "Encore une fois"]
    assert rows[6] == ""


def test_sends_the_album_color(tmp_path):
    exe, mod = make_game(tmp_path)
    bridge = game_bridge.GameBridge(clock=lambda: 0.0)
    bridge.attach(str(exe))

    bridge.feed("song#3", "Monte le son", "", False, 1, "#FF3366")

    assert read(mod)[6] == "#ff3366"


def test_ignores_a_broken_color(tmp_path):
    exe, mod = make_game(tmp_path)
    bridge = game_bridge.GameBridge(clock=lambda: 0.0)
    bridge.attach(str(exe))

    bridge.feed("song#3", "Monte le son", "", False, 1, "rouge")

    assert read(mod)[6] == ""


def test_words_sung_follows_word_timing():
    line = model.build_line(
        [(10.0, 0.5, "Monte "), (10.5, 0.3, "le "), (10.8, 0.4, "son")]
    )
    assert line is not None

    assert game_bridge.words_sung(line, 9.0) == 0
    assert game_bridge.words_sung(line, 10.1) == 1
    assert game_bridge.words_sung(line, 10.6) == 2
    assert game_bridge.words_sung(line, 11.5) == 3


def test_words_sung_without_word_timing():
    assert game_bridge.words_sung(model.Line(1.0, "Monte le son"), 5.0) == -1


def test_handles_only_the_attached_game(tmp_path):
    exe, _ = make_game(tmp_path)
    bridge = game_bridge.GameBridge()

    assert not bridge.handles(str(exe))
    bridge.attach(str(exe))
    assert bridge.handles(str(exe))
    assert not bridge.handles(str(tmp_path / "chrome.exe"))


def test_stays_quiet_without_the_mod(tmp_path):
    exe, mod = make_game(tmp_path, with_mod=False)
    bridge = game_bridge.GameBridge()
    bridge.attach(str(exe))

    bridge.feed("song#0", "Monte le son", "", False)

    assert bridge.folder is None
    assert not mod.exists()


def test_other_games_are_ignored(tmp_path):
    bridge = game_bridge.GameBridge()
    bridge.attach(str(tmp_path / "eldenring.exe"))

    assert bridge.folder is None


def test_heartbeat_only_when_idle(tmp_path):
    exe, mod = make_game(tmp_path)
    now = [0.0]
    bridge = game_bridge.GameBridge(clock=lambda: now[0])
    bridge.attach(str(exe))

    bridge.feed("song#1", "Monte le son", "", False)
    first = read(mod)[0]
    now[0] = 0.5
    bridge.feed("song#1", "Monte le son", "", False)
    assert read(mod)[0] == first
    now[0] = 1.5
    bridge.feed("song#1", "Monte le son", "", False)
    assert read(mod)[0] != first


def test_close_tells_the_mod(tmp_path):
    exe, mod = make_game(tmp_path)
    bridge = game_bridge.GameBridge()
    bridge.attach(str(exe))

    bridge.close()

    assert read(mod) == ["off"]
