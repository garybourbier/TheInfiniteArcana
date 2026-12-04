# Assets — shaders

Shaders de base pour les cartes (Godot 4, `shader_type canvas_item`).
Placeholders volontairement simples : pas d'effets lourds ni de post-traitement.

## Fichiers

| Fichier | Effet | Uniforms |
|---------|-------|----------|
| `card_hover.gdshader` | Survol : teinte et éclaircissement | `hover_amount` (0→1), `hover_tint` |
| `card_draw.gdshader` | Pioche : révélation verticale avec liseré doré | `progress` (0→1), `glow_color` |

## Utilisation (Godot)

```gdscript
# Survol d'une carte
const HOVER_SHADER := preload("res://assets/shaders/card_hover.gdshader")
const DRAW_SHADER := preload("res://assets/shaders/card_draw.gdshader")

func _ready() -> void:
    var mat := ShaderMaterial.new()
    mat.shader = HOVER_SHADER
    material = mat

func _on_mouse_entered() -> void:
    material.set_shader_parameter("hover_amount", 1.0)

func _on_mouse_exited() -> void:
    material.set_shader_parameter("hover_amount", 0.0)
```

`card_draw.gdshader` est piloté par une animation : `progress` va de 0 à 1 au
moment de la pioche. Le script `scripts/ui/draw_animation.gd` peut définir ce
paramètre s'il est branché sur un `ShaderMaterial`.

## Contraintes

- compatibles rendu Forward+ et mobile (pas de boucles, pas de textures
  supplémentaires) ;
- aucun `preload` externe : les shaders ne dépendent que de `TEXTURE` et `UV`.

## Régénération

Ce sont des shaders écrits à la main ; les éditer directement. Les shaders
définitifs (dissolve, reflets) seront ajoutés post-validation du gameplay.
