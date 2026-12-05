class_name AnnonceDialog
extends WindowDialog

## Dialogue d'annonce pour le Tarot (mission 19)
## Gère les annonces: Petite, Garde, Garde Sans, Garde Contre

const Annonces = preload("res://scripts/core/annonces.gd")

signal announcement_selected(level)
signal cancelled

var announced_level := 0
var can_announce := true

const LEVEL_NAMES = {
	1: "Petite",
	2: "Garde",
	3: "Garde Sans",
	4: "Garde Contre"
}

func _ready() -> void:
	_update_buttons()

func set_hand(player_hand: Array) -> void:
	## Met à jour le dialogue avec la main du joueur pour détecter l'annonce automatique
	var detected := Annonces.detect_announcement(player_hand, 0)
	_update_buttons_with_hand(player_hand, detected)

func _update_buttons_with_hand(hand: Array, auto_detected: int) -> void:
	## Met à jour l'état des boutons selon les cartes en main
	# Le joueur peut changer d'avis tant que le dialogue est ouvert
	# Les boutons sont activés selon ce qui est possible
	pass

func _update_buttons() -> void:
	# Méthode de compatibilité
	pass

func get_announced_level() -> int:
	return announced_level

func get_can_announce() -> bool:
	return can_announce

func announce_petite() -> void:
	announced_level = 1
	emit_signal("announcement_selected", 1)
	hide()

func announce_garde() -> void:
	announced_level = 2
	emit_signal("announcement_selected", 2)
	hide()

func announce_garde_sans() -> void:
	announced_level = 3
	emit_signal("announcement_selected", 3)
	hide()

func announce_garde_contre() -> void:
	announced_level = 4
	emit_signal("announcement_selected", 4)
	hide()

func pass_announcement() -> void:
	announced_level = 0
	emit_signal("announcement_selected", 0)
	hide()

func cancel() -> void:
	announced_level = 0
	emit_signal("cancelled")
	hide()

func get_announcement_name(level: int) -> String:
	if LEVEL_NAMES.has(level):
		return LEVEL_NAMES[level]
	return "Non annoncé"

func get_announcement_points(level: int) -> int:
	match level:
		1: return 18
		2: return 22
		3: return 25
		4: return 31
	return 0