# FollowTheCyber : FollowTheLyrics pour Cyberpunk 2077 (bêta)

Les paroles de la musique qui joue s'affichent dans le monde du jeu : en lettres 3D autour de V, taguées sur les murs, ou en fumée dans le ciel.

Le mod ne fait rien seul : il lit les paroles que FollowTheCyber lui envoie. Il faut donc FollowTheCyber lancé, avec une musique qui joue (sur le PC, ou la radio du jeu en mode dev : elle est retirée de la bêta pour l'instant).

## Installer

1. Installe [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107), [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380) et [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780). Sans Codeware, rien ne s'affiche.
2. Lance `FollowTheCyber-OpenBetaV1.exe`.
3. Lance le jeu. Dès qu'il passe au premier plan, l'appli installe ou met à jour le mod toute seule. Si elle ne trouve pas le jeu, l'onglet Cyber propose de choisir son dossier.

Le mod se trouve ensuite dans `bin/x64/plugins/cyber_engine_tweaks/mods/FollowTheLyrics`, avec `archive/pc/mod/FollowTheCyber.archive`. Chaque nouvelle version de l'appli remet le mod à jour ; si le jeu était ouvert, il faut le relancer.

## Construire

```
python tools/build.py --cyber
```

Donne `dist/FollowTheCyber-OpenBetaV1.exe` (bêta : seulement les réglages) et `dist/FollowTheCyber-OpenBetaV1-dev.exe` (mêmes fichiers, avec les infos de debug et les boutons de test). Le mode dev est reconnu au nom de l'exe ; lancé depuis le code source, l'appli est toujours en mode dev.

## Comment ça marche

- L'appli écrit la ligne en cours dans `live.txt` et les réglages dans `control.txt`, dans le dossier du mod.
- Le mod lit ces fichiers 10 fois par seconde et renvoie son état dans `state.txt` (avec la version du mod chargée, pour repérer un mod pas à jour).
- Si l'appli est fermée ou ne répond plus, les paroles disparaissent.

## Retours des bêta-testeurs

Dans l'onglet Cyber, « Exporter un rapport » crée un zip avec l'état du mod, les réglages, les versions et les journaux. Les testeurs l'envoient sur Discord.
