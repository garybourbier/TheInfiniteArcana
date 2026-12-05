extends RefCounted

class_name CardAnimations

## Script d'animations pour Mission 20 — Graphismes & Effets Visuels
## Gère les animations fluides des cartes en mode GL Compatibility

# Easing functions
static func ease_out_back(t: float) -> float:
	var s := 1.70158
	return 1.0 - pow(1.0 - t, 3.0) * pow(t * (s + 1.0) - s, 3.0)

static func ease_out_quart(t: float) -> float:
	return 1.0 - pow(1.0 - t, 4.0)

static func ease_out_back_bounce(t: float) -> float:
	var s := 1.5 * 3.14159 / 4.0
	return -s * pow(t, 3.0) + sin(t * 3.14159 * 2.0) * 0.5 + 1.0

## Animation de distribution de cartes (stagger)
static func get_deal_animation(card_index: int, total_cards: int, duration: float = 0.6) -> Dictionary:
	var delay := card_index * 0.05  # Stagger de 50ms
	return {
		"delay": delay,
		"total_duration": duration + delay,
		"easing": "ease_out_back",
		"scale_start": Vector2(0.8, 0.8),
		"scale_end": Vector2(1.0, 1.0),
		"rotate_start": -0.3,
		"rotate_end": 0.0
	}

## Animation de ramassage de pli
static func get_trick_pickup_animation(card_position: String, duration: float = 0.3) -> Dictionary:
	var start_pos := Vector2(0, 0)
	var end_pos := Vector2(0, 0)

	match card_position:
		"left_to_player":
			start_pos = Vector2(-50, -30)
			end_pos = Vector2(0, 0)
		"right_to_player":
			start_pos = Vector2(50, -30)
			end_pos = Vector2(0, 0)
		"left_to_ai":
			start_pos = Vector2(-50, 30)
			end_pos = Vector2(0, 0)
		"right_to_ai":
			start_pos = Vector2(50, 30)
			end_pos = Vector2(0, 0)

	return {
		"duration": duration,
		"scale_start": Vector2(1.0, 1.0),
		"scale_end": Vector2(0.7, 0.7),
		"rotate_start": 0.0,
		"rotate_end": -0.5,
		"translate_start": start_pos,
		"translate_end": end_pos,
		"easing": "ease_out_quart"
	}

## Animation de retour à la main
static func get_hand_return_animation(hand_index: int, total_cards: int, card_width: float = 96.0) -> Dictionary:
	var target_x := hand_index * card_width
	# Simuler un arrangement en main
	return {
		"duration": 0.25,
		"scale_start": Vector2(1.0, 1.0),
		"scale_end": Vector2(0.95, 0.95),
		"spring_back": true,
		"target_x": target_x
	}

## Animation de hover
static func get_hover_animation(is_hovered: bool) -> Dictionary:
	return {
		"duration": 0.15,
		"scale_target": Vector2(1.04, 1.04) if is_hovered else Vector2.ONE,
		"glow": 0.0 if not is_hovered else 0.3
	}

## Animation de pli gagnant
static func get_win_trick_animation() -> Dictionary:
	return {
		"duration": 0.4,
		"scale": Vector2(1.1, 1.1),
		"glow_color": Color(1.0, 0.84, 0.2),
		"effect": "golden_burst"
	}

## Animation de poussière magique
static func get_magic_dust_animation() -> Dictionary:
	return {
		"particle_count": 15,
		"lifetime": 1.5,
		"speed": 50.0,
		"spread": 0.5
	}