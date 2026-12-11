<p align="center"><img src="docs/img/cyber/cover.png" alt="FollowTheCyber"></p>

<h1 align="center">FollowTheCyber</h1>
<p align="center"><b>The song you're playing, written into Night City.</b><br>
Live synced lyrics inside Cyberpunk 2077, for the music playing on your PC.</p>

<p align="center"><a href="https://github.com/War3l/FollowTheCyber/releases/latest/download/FollowTheCyber-1.0.zip"><b>⬇ Download FollowTheCyber 1.0</b></a><br>
<sub>Grab the zip, not the "Code" button: the source code is only for developers.</sub></p>

> FollowTheCyber is still in development, so some things may change or not work perfectly yet.

## What it does

FollowTheCyber shows the lyrics of the music playing on your PC right inside the game, synced with the song:

- **3D letters**: raised letters in an arc around your view, word by word or karaoke style.
- **Walls & ground**: lines tagged on the buildings and the street around you, in the song's colors.
- **In the sky**: look up and the lyrics follow your gaze, or write a line in smoke.
- **Ads & graffiti**: optionally writes on billboards, neon signs and over graffiti.
- **Live settings**: size, font, colors, glow and spacing change from the app while you play.

It works with Spotify, YouTube, Deezer, Apple Music, local players like foobar2000, and anything that shows up in the Windows media controls. If your music files already have synced lyrics (a `.lrc` file, lyrics in the tags, or the foobar2000 lyrics folder), those are used first. In-game radio lyrics are not in this version.

![Features](docs/img/cyber/features.png)

## How it works

A Cyber Engine Tweaks mod can't see what's playing on Windows and can't go online to fetch lyrics, so FollowTheCyber comes in two parts:

1. **The companion app** (`FollowTheCyber-1.0.exe`) runs next to the game. It reads the current song from the Windows media session, finds synced lyrics (public synced-lyrics sources, or your local files) and writes the current line into plain text files inside the mod folder.
2. **The in-game mod** (CET Lua scripts plus a small `.archive`) reads those files 10 times per second and draws the lyrics in the world.

```
Music player ──► FollowTheCyber app ──► live.txt / control.txt ──► CET mod ──► Night City
                        ▲                                               │
                        └──────────────────── state.txt ◄───────────────┘
```

- `live.txt` holds the current line and its timing, `control.txt` the settings from the app.
- The mod writes back `state.txt` (its version and status) so the app can tell if the mod is loaded and up to date.
- If the app is closed or stops answering, the lyrics disappear.

When the game comes to the front, the app finds your Cyberpunk 2077 folder and copies the mod files into it, so you only have one thing to install. It doesn't touch any other game files, doesn't need admin rights, doesn't inject anything into the game process and doesn't collect any data. FollowTheCyber doesn't ship any lyrics.

## Requirements

- Windows 10 or 11
- [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107)
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380)
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) (without it, nothing shows up)

## Install

Download FollowTheCyber from its Nexus Mods page with **Manual download** (not a mod manager), then:

1. Install Cyber Engine Tweaks, RED4ext and Codeware, and launch the game once with them.
2. Unzip FollowTheCyber anywhere (Desktop, Documents...). No install needed.
3. Run **FollowTheCyber-1.0.exe**. If Windows shows "Windows protected your PC", click **More info** then **Run anyway** (the exe isn't signed).
4. Launch Cyberpunk 2077. As soon as the game is in front, the app puts the mod into the game. If it can't find the game, open the **Cyber** tab and click **Choose the game folder**.
5. If the game was already running, close it completely and launch it again ("Reload all mods" in CET is not enough).
6. Keep FollowTheCyber open and play some music.

### Update

Delete the old exe, then run the new one. It updates the mod in the game by itself and keeps your settings. Restart the game after.

### Uninstall

Delete these from your Cyberpunk 2077 folder, then delete the exe:

- `bin\x64\plugins\cyber_engine_tweaks\mods\FollowTheLyrics`
- `archive\pc\mod\FollowTheCyber.archive`

## About antivirus warnings

The app is written in Python (PyQt6 for its window) and packed into a single exe with PyInstaller, so you don't need Python installed. These exes unpack themselves into a temp folder when they start, which some antivirus engines flag by default even when the file is clean. You can check the code here and build the exe yourself (see below).

## Build from source

Requires Python 3.12 or newer.

```
pip install -e . pyinstaller
python tools/build.py --cyber
```

This writes `dist/FollowTheCyber-1.0.exe` (the public build) and `dist/FollowTheCyber-1.0-dev.exe` (same files, with debug info and test buttons). The mod itself lives in [`mods/cyberpunk`](mods/cyberpunk).

## Bugs & feedback

In the **Cyber** tab of the app, click **Export a report**. It saves a small zip with the mod state, your settings, the versions and the logs (nothing is sent anywhere by itself). Post it in the **Bugs** tab of the Nexus Mods page with a few words and a screenshot or a clip if you can.

## Credits

Made by War3l. In-game clip on the images by @PineTree2612.

FollowTheCyber is built on [FollowTheLyrics](https://github.com/War3l/FollowTheLyrics), the synced-lyrics overlay for any game.
