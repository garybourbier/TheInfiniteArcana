extends WindowDialog

class_name AnnonceDialog

var game: TarotGame = null
var announcement_made: bool = false
var announcement_level: int = 0

func _ready() -> void:
	# Connecter les boutons
	$VBoxContainer/ButtonContainer/PetiteBtn.pressed.connect(announce_petite)
	$VBoxContainer/ButtonContainer/GardeBtn.pressed.connect(announce_garde)
	$VBoxContainer/ButtonContainer/GardeSansBtn.pressed.connect(announce_garde_sans)
	$VBoxContainer/ButtonContainer/GardeContreBtn.pressed.connect(announce_garde_contre)
	$VBoxContainer/ButtonContainer/PassBtn.pressed.connect(pass_announcement)
	$VBoxContainer/CancelBtn.pressed.connect(cancel)

func set_game(game_ref: TarotGame) -> void:
	game = game_ref

func announce_petite() -> void:
	_set_announcement(Annonces.Announcement.PETITE)

func announce_garde() -> void:
	_set_announcement(Annonces.Announcement.GARDE)

func announce_garde_sans() -> void:
	_set_announcement(Annonces.Announcement.GARDE_SANS)

func announce_garde_contre() -> void:
	_set_announcement(Annonces.Announcement.GARDE_CONTRE)

func _set_announcement(level: int) -> void:
	if game == null:
		return
	announcement_made = true
	announcement_level = level
	game.set_announcement(level)
	hide()

func pass_announcement() -> void:
	_set_announcement(Annonces.Announcement.NOT_SET)

func cancel() -> void:
	announcement_made = false
	announcement_level = 0
	hide()

func can_announce() -> bool:
	if game == null:
		return false
	return game.can_announce()

func show() -> void:
	super.show()