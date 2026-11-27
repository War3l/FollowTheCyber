import struct

from followthelyrics.lyrics import local

LRC = (
    "[00:01.00]Neon rain on the window\n"
    "[00:04.00]Engines humming low\n"
    "[00:07.50]We drive until the morning\n"
    "[00:10.00]Nowhere left to go\n"
)


def vorbis_block(tags):
    vendor = b"test"
    body = struct.pack("<I", len(vendor)) + vendor
    body += struct.pack("<I", len(tags))
    for key, value in tags.items():
        entry = f"{key}={value}".encode()
        body += struct.pack("<I", len(entry)) + entry
    return body


def write_flac(path, tags):
    block = vorbis_block(tags)
    streaminfo = b"\x00" + (34).to_bytes(3, "big") + b"\x00" * 34
    comment = b"\x84" + len(block).to_bytes(3, "big") + block
    path.write_bytes(b"fLaC" + streaminfo + comment + b"\xff\xf8" * 50)


def synchsafe(n):
    return bytes(
        ((n >> 21) & 0x7F, (n >> 14) & 0x7F, (n >> 7) & 0x7F, n & 0x7F)
    )


def id3_frame(name, body):
    return name + synchsafe(len(body)) + b"\x00\x00" + body


def write_mp3(path, title, lyrics):
    frames = id3_frame(b"TIT2", b"\x03" + title.encode())
    frames += id3_frame(b"USLT", b"\x03eng\x00" + lyrics.encode())
    head = b"ID3\x04\x00\x00" + synchsafe(len(frames))
    path.write_bytes(head + frames + b"\xff\xfb" * 50)


def atom(kind, body):
    return struct.pack(">I", 8 + len(body)) + kind + body


def write_m4a(path, title, lyrics):
    def item(kind, text):
        data = atom(
            b"data", b"\x00\x00\x00\x01\x00\x00\x00\x00" + text.encode()
        )
        return atom(kind, data)

    ilst = atom(b"ilst", item(b"\xa9nam", title) + item(b"\xa9lyr", lyrics))
    meta = atom(b"meta", b"\x00\x00\x00\x00" + ilst)
    moov = atom(b"moov", atom(b"udta", meta))
    ftyp = atom(b"ftyp", b"M4A \x00\x00\x00\x00")
    path.write_bytes(ftyp + atom(b"mdat", b"\x00" * 64) + moov)


def test_reads_synced_lyrics_from_flac_tags(tmp_path):
    song = tmp_path / "01 - track.flac"
    write_flac(song, {"TITLE": "Night Drive", "LYRICS": LRC})
    lines = local.find("Night Drive", "Nobody", [str(song)])
    assert lines is not None
    assert lines[0].text == "Neon rain on the window"


def test_reads_lyrics_from_mp3_and_m4a(tmp_path):
    mp3 = tmp_path / "a.mp3"
    write_mp3(mp3, "Night Drive", LRC)
    m4a = tmp_path / "b.m4a"
    write_m4a(m4a, "Night Drive", LRC)
    for song in (mp3, m4a):
        lines = local.find("Night Drive", "Nobody", [str(song)])
        assert lines is not None, song
        assert [round(line.time) for line in lines[:2]] == [1, 4]


def test_sidecar_lrc_wins(tmp_path):
    song = tmp_path / "Night Drive.mp3"
    song.write_bytes(b"\xff\xfb" * 50)
    (tmp_path / "Night Drive.lrc").write_text(LRC, encoding="utf-8")
    lines = local.find("Night Drive", "Nobody", [str(song)])
    assert lines is not None
    assert len(lines) == 4


def test_plain_text_lyrics_are_ignored(tmp_path):
    song = tmp_path / "a.flac"
    write_flac(
        song, {"TITLE": "Night Drive", "LYRICS": "no timing here\nat all"}
    )
    assert local.from_audio(song) is None


def test_picks_the_open_file_that_matches_the_title(tmp_path):
    now = tmp_path / "now.flac"
    write_flac(now, {"TITLE": "Night Drive", "LYRICS": LRC})
    nxt = tmp_path / "next.flac"
    write_flac(nxt, {"TITLE": "Other Song", "LYRICS": LRC})
    picked = local.pick_audio(
        [str(nxt), str(now), "C:/x/skin.png"], "Night Drive"
    )
    assert picked == [str(now)]


def test_finds_lrc_in_a_lyrics_folder(tmp_path):
    (tmp_path / "Nobody - Night Drive (feat. Someone).lrc").write_text(
        LRC, encoding="utf-8"
    )
    lines = local.from_dirs("Night Drive (feat. Someone)", "Nobody", [tmp_path])
    assert lines is not None
    assert local.from_dirs("Day Walk", "Nobody", [tmp_path]) is None


def test_foobar_profile_folders_are_searched(tmp_path, monkeypatch):
    monkeypatch.setenv("APPDATA", str(tmp_path))
    lyrics = tmp_path / "foobar2000-v2" / "lyrics"
    lyrics.mkdir(parents=True)
    (lyrics / "Nobody - Night Drive.lrc").write_text(LRC, encoding="utf-8")
    assert lyrics in local.lyric_dirs()
    assert local.find("Night Drive", "Nobody") is not None


def test_broken_files_do_not_crash(tmp_path):
    for name, data in (
        ("a.flac", b"fLaC\x84\xff\xff\xff"),
        ("b.mp3", b"ID3\x04\x00\x00\x7f\x7f\x7f\x7f"),
        ("c.m4a", b"\x00\x00\x00\x01ftyp"),
        ("d.ogg", b"OggS"),
    ):
        p = tmp_path / name
        p.write_bytes(data)
        assert local.from_audio(p) is None
