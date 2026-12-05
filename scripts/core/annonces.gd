class_name Annonces
extends RefCounted

## Système d'annonces optionnelles pour le Tarot (mission 19).
## Petite (garde), Garde, Garde Sans, Garde Contre

enum Announcement {
	NOT_SET = 0,
	PETITE = 1,     # Garde (18-21 points)
	GARDE = 2,      # Garde (22-24 points)
	GARDE_SANS = 3, # Garde Sans (25-30 points)
	GARDE_CONTRE = 4  # Garde Contre (31-36 points)
}

const ANNOUNCEMENT_NAMES := {
	Announcement.NOT_SET: "Non annoncé",
	Announcement.PETITE: "Petite",
	Announcement.GARDE: "Garde",
	Announcement.GARDE_SANS: "Garde Sans",
	Announcement.GARDE_CONTRE: "Garde Contre"
}

## Détecte automatiquement la meilleure annonce possible selon les cartes
static func detect_announcement(hand: Array[Dictionary], declared: int = 0) -> int:
	if not _can_announce(hand, declared):
		return Announcement.NOT_SET

	var points := _count_announce_points(hand)
	return _points_to_announcement(points, declared)

## Vérifie si une annonce est possible (mode B nécessite annonce)
static func can_announce(hand: Array[Dictionary], declared_trumps: int) -> bool:
	var points := _count_announce_points(hand)
	# Une annonce est valide si le score correspond à une catégorie
	var min_points := _announcement_min_points(Announcement.PETITE)
	var max_points := _announcement_max_points(Announcement.GARDE_CONTRE)
	return points >= min_points and points <= max_points

static func _can_announce(hand: Array[Dictionary], declared_trumps: int) -> bool:
	# Mode B : annonce obligatoire si assez de cartes
	return _count_announce_points(hand) > 15

## Compte les points d'annonce (trumps 1-21 + Excuse)
static func _count_announce_points(hand: Array[Dictionary]) -> int:
	var points := 0
	for card in hand:
		if card["suit"] == "trump":
			var rank := int(card["rank"])
			if rank >= 1 and rank <= 21:
				points += 1
		elif card["suit"] == "excuse":
			points += 1
	return points

static func _points_to_announcement(points: int, declared: int) -> int:
	if points >= 31:
		return Announcement.GARDE_CONTRE
	elif points >= 25:
		return Announcement.GARDE_SANS
	elif points >= 22:
		return Announcement.GARDE
	elif points >= 18:
		return Announcement.PETITE
	return Announcement.NOT_SET

static func _announcement_min_points(level: int) -> int:
	match level:
		Announcement.PETITE: return 18
		Announcement.GARDE: return 22
		Announcement.GARDE_SANS: return 25
		Announcement.GARDE_CONTRE: return 31
	return 0

static func _announcement_max_points(level: int) -> int:
	match level:
		Announcement.PETITE: return 21
		Announcement.GARDE: return 24
		Announcement.GARDE_SANS: return 30
		Announcement.GARDE_CONTRE: return 36
	return 36

## Score bonus selon l'annonce faite
static func get_announcement_bonus(announcement: int) -> int:
	match announcement:
		Announcement.PETITE: return 18
		Announcement.GARDE: return 22
		Announcement.GARDE_SANS: return 25
		Announcement.GARDE_CONTRE: return 31
	return 0

## Vérifie si l'annonce est respectée (chelem, etc.)
static func validate_announcement(hand: Array[Dictionary], won_tricks: int, announcement: int) -> Dictionary:
	if announcement == Announcement.NOT_SET:
		return {"valid": true, "penalty": 0, "expected_bouts": 0, "actual_bouts": 0, "missed": 0, "penalty_points": 0}

	var expected_bouts := _get_expected_bouts(announcement, won_tricks)
	var actual_bouts := _count_bouts(hand)
	var penalty := expected_bouts - actual_bouts
	var is_valid := penalty <= 0  # Valide si on a capturé au moins le nombre de bouts attendus

	return {
		"valid": is_valid,
		"expected_bouts": expected_bouts,
		"actual_bouts": actual_bouts,
		"missed": max(0, penalty),
		"penalty_points": penalty * 10
	}

static func get_expected_bouts(announcement: int) -> int:
	return _get_expected_bouts(announcement, 0)

static func _get_expected_bouts(announcement: int, won_tricks: int) -> int:
	# Le nombre de bouts dépend de l'annonce et du nombre de plis gagnés
	match announcement:
		Announcement.PETITE: return 1
		Announcement.GARDE: return 2
		Announcement.GARDE_SANS: return 3
		Announcement.GARDE_CONTRE: return 4
	return 0

static func _count_bouts(cards: Array[Dictionary]) -> int:
	var count := 0
	for card in cards:
		if card["suit"] == "excuse":
			count += 1
		elif card["suit"] == "trump":
			var rank := int(card["rank"])
			if rank == 1 or rank == 21:
				count += 1
	return count

## Détection automatique des poignées (10/13/15 atouts)
static func detect_poignee(hand: Array[Dictionary]) -> int:
	var trump_count := 0
	for card in hand:
		if card["suit"] == "trump":
			trump_count += 1

	if trump_count >= 15:
		return 3  # Double poignée
	elif trump_count >= 13:
		return 2  # Poignée
	elif trump_count >= 10:
		return 1  # Simple poignée
	return 0