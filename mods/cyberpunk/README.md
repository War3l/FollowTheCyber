# FollowTheLyrics pour Cyberpunk 2077 (prototype)

Les paroles flottent dans le monde du jeu, autour de V : devant, à droite, à gauche, et le refrain dans le ciel.

Le mod ne fait rien seul : il lit les paroles que FollowTheLyrics lui envoie. Il faut donc FollowTheLyrics lancé, avec une musique qui joue.

## Installer

1. Installe [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107).
2. Copie le dossier `bin` d'ici dans le dossier du jeu (celui qui contient déjà `bin`, `archive`, `r6`…).
3. Lance FollowTheLyrics, puis le jeu.

Le mod se trouve ensuite dans `bin/x64/plugins/cyber_engine_tweaks/mods/FollowTheLyrics`.

## Comment ça marche

- Quand Cyberpunk est au premier plan, FollowTheLyrics repère le dossier du mod et y écrit la ligne en cours dans `live.txt`.
- Le mod lit ce fichier 10 fois par seconde et fait apparaître chaque nouvelle ligne dans le monde.
- Si FollowTheLyrics est fermé ou ne répond plus, les paroles disparaissent.

## Réglages

Ouvre la console de Cyber Engine Tweaks : la fenêtre « FollowTheLyrics » montre l'état de la connexion et permet de :

- couper les paroles dans le jeu ;
- changer la taille ;
- tester une ligne ou un refrain sans musique ;
- inverser la hauteur si les textes apparaissent au mauvais endroit.

Pense à masquer l'overlay classique de FollowTheLyrics pour ne pas avoir les paroles en double.
