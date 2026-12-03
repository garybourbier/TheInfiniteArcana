# Assets — sons

Effets sonores **placeholders** : silence de 0,1 s, destinés à être remplacés
par de vrais sons (bfxr, sfxr ou enregistrements) sans modifier le code.

## Format

- conteneur **OGG Vorbis**, 44,1 kHz, mono ;
- durée 0,1 s pour les placeholders ;
- volume normalisé autour de -6 dBFS pour les sons définitifs.

## Fichiers

| Fichier | Déclencheur |
|---------|-------------|
| `draw_player.ogg` | Le joueur pioche une carte |
| `draw_ai.ogg` | L'IA pioche une carte |
| `trick_win.ogg` | Le joueur remporte le pli |
| `trick_lose.ogg` | Le joueur perd le pli |
| `talon_empty.ogg` | Le talon est vide (écart / fin de pioche) |

## Utilisation (Godot)

```gdscript
const SOUNDS := {
    "draw_player": preload("res://assets/sounds/draw_player.ogg"),
    "draw_ai": preload("res://assets/sounds/draw_ai.ogg"),
    "trick_win": preload("res://assets/sounds/trick_win.ogg"),
    "trick_lose": preload("res://assets/sounds/trick_lose.ogg"),
    "talon_empty": preload("res://assets/sounds/talon_empty.ogg"),
}

func play(sound: String) -> void:
    var player := AudioStreamPlayer.new()
    player.stream = SOUNDS[sound]
    add_child(player)
    player.finished.connect(player.queue_free)
    player.play()
```

## Régénération des placeholders

```bash
for f in draw_player draw_ai trick_win trick_lose talon_empty; do
  ffmpeg -loglevel error -y -f lavfi -i anullsrc=r=44100:cl=mono \
    -t 0.1 -c:a libvorbis -q:a 0 "assets/sounds/$f.ogg"
done
```

## Licence

Sons générés localement (silence), aucune source tierce : **CC0 / domaine
public**. Documenter la licence de chaque son de remplacement ici.
