import json
import zipfile

from followthelyrics.system import cyber_install
from followthelyrics.system import cyber_mod
from followthelyrics.system import cyber_report
from followthelyrics.system import game_bridge


def make_bundle(tmp_path, body="v1"):
    src = tmp_path / "bundle"
    for rel in cyber_install.FILES:
        p = src.joinpath(*rel)
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(f"{rel[-1]} {body}", encoding="utf-8")
    return src


def make_game(tmp_path, cet=True):
    root = tmp_path / "Cyberpunk 2077"
    exe = root.joinpath(*cyber_install.EXE_REL)
    exe.parent.mkdir(parents=True)
    exe.write_bytes(b"")
    if cet:
        root.joinpath(*cyber_install.CET_REL).mkdir(parents=True)
    return root


def test_install_copies_the_mod_and_stamps_its_version(tmp_path):
    src = make_bundle(tmp_path)
    root = make_game(tmp_path)
    res = cyber_install.install(root, src)
    assert res.status == "installed"
    mod = cyber_install.mod_dir(root)
    assert (mod / "init.lua").read_text(encoding="utf-8") == "init.lua v1"
    assert root.joinpath(
        "archive", "pc", "mod", "FollowTheCyber.archive"
    ).exists()
    stamp = (mod / cyber_install.VERSION_FILE).read_text(encoding="utf-8")
    assert stamp.strip() == res.version == cyber_install.bundle_version(src)


def test_install_twice_changes_nothing_then_updates(tmp_path):
    root = make_game(tmp_path)
    cyber_install.install(root, make_bundle(tmp_path))
    again = cyber_install.install(root, tmp_path / "bundle")
    assert again.status == "up_to_date"
    newer = make_bundle(tmp_path / "next", "v2")
    res = cyber_install.install(root, newer)
    assert res.status == "updated"
    assert res.version != again.version


def test_install_needs_cet_and_a_real_game_folder(tmp_path):
    src = make_bundle(tmp_path)
    assert cyber_install.install(
        make_game(tmp_path, cet=False), src
    ).status == ("no_cet")
    assert cyber_install.install(tmp_path / "elsewhere", src).status == (
        "not_game"
    )


def test_roots_from_exe_and_mod_folder(tmp_path):
    root = make_game(tmp_path)
    exe = root.joinpath(*cyber_install.EXE_REL)
    assert cyber_install.root_from_exe(str(exe)) == root
    assert cyber_install.root_from_exe("C:/Games/other.exe") is None
    assert cyber_install.root_from_mod_dir(cyber_install.mod_dir(root)) == root


def make_link(tmp_path, dev=False):
    cfg = {}
    link = cyber_mod.CyberLink(
        cfg,
        game_bridge.GameBridge(),
        lambda: None,
        bundle=make_bundle(tmp_path),
    )
    link.dev = dev
    return link, cfg


def test_link_installs_when_the_game_shows_up(tmp_path):
    link, cfg = make_link(tmp_path)
    root = make_game(tmp_path)
    link.prepare(str(root.joinpath(*cyber_install.EXE_REL)))
    assert link.install.status == "installed"
    assert link.bridge.folder == cyber_install.mod_dir(root)
    link.poll()
    assert cfg["cyber_dir"] == str(cyber_install.mod_dir(root))


def test_link_finds_the_game_from_a_chosen_subfolder(tmp_path):
    link, _cfg = make_link(tmp_path)
    root = make_game(tmp_path)
    assert link.choose(str(root / "bin")).status == "installed"
    assert link.choose(str(tmp_path)).status == "not_game"


def test_control_tells_the_mod_if_it_is_the_dev_build(tmp_path):
    for dev in (False, True):
        link, _cfg = make_link(tmp_path / str(dev), dev)
        link.choose(str(make_game(tmp_path / str(dev))))
        link.poll()
        rows = (link.bridge.folder / game_bridge.CONTROL).read_text(
            encoding="utf-8"
        )
        assert f"dev={int(dev)}" in rows.splitlines()
        assert f"radio={int(dev)}" in rows.splitlines()
        assert link.radio_on() is dev


def test_beta_ignores_the_radio_toggle_coming_back_from_the_game(tmp_path):
    link, _cfg = make_link(tmp_path)
    link.choose(str(make_game(tmp_path)))
    link.poll()
    rows = (link.bridge.folder / game_bridge.CONTROL).read_text(
        encoding="utf-8"
    )
    state = [r for r in rows.splitlines() if r != "end"]
    state = [r.replace("radio=0", "radio=1") for r in state] + ["end"]
    (link.bridge.folder / game_bridge.STATE).write_text(
        "\n".join(state) + "\n", encoding="utf-8"
    )
    link.edited_at = -1e9
    link.poll()
    assert link.radio_on() is False
    assert (
        "radio=0"
        in (link.bridge.folder / game_bridge.CONTROL)
        .read_text(encoding="utf-8")
        .splitlines()
    )


def test_old_mod_in_game_is_reported(tmp_path):
    link, _cfg = make_link(tmp_path)
    link.choose(str(make_game(tmp_path)))
    state = link.bridge.folder / game_bridge.STATE
    state.write_text("rev=0\nversion=old\nend\n", encoding="utf-8")
    link.poll()
    assert link.outdated()
    state.write_text(
        f"rev=0\nversion={link.install.version}\nend\n", encoding="utf-8"
    )
    link.poll()
    assert not link.outdated()


def test_missing_codeware_or_archive_is_reported(tmp_path):
    link, _cfg = make_link(tmp_path)
    root = make_game(tmp_path)
    link.choose(str(root))
    assert link.missing() == "codeware"
    root.joinpath(*cyber_install.CODEWARE_REL).mkdir(parents=True)
    assert link.missing() == ""
    state = link.bridge.folder / game_bridge.STATE
    for missing in ("archive", "codeware", ""):
        state.write_text(f"rev=0\nmissing={missing}\nend\n", encoding="utf-8")
        link.poll()
        assert link.connected()
        assert link.missing() == missing


def test_overlay_hides_over_the_game_even_without_the_mod(tmp_path):
    link, _cfg = make_link(tmp_path)
    root = make_game(tmp_path)
    exe = str(root.joinpath(*cyber_install.EXE_REL))
    assert not link.connected()
    assert link.hides_overlay(exe)
    assert link.hides_overlay(exe.upper())
    assert not link.hides_overlay("C:/Program Files/Spotify/Spotify.exe")
    assert not link.hides_overlay("")


def test_report_holds_the_summary_and_mod_files(tmp_path):
    link, _cfg = make_link(tmp_path)
    link.choose(str(make_game(tmp_path)))
    link.poll()
    out = cyber_report.write(link, tmp_path / "report.zip")
    with zipfile.ZipFile(out) as z:
        names = z.namelist()
        info = json.loads(z.read("summary.json"))
    assert "mod/control.txt" in names
    assert "mod/version.txt" in names
    assert info["install_status"] == "installed"
    assert info["cet_found"] is True
