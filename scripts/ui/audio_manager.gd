class_name AudioManager
extends Node

## Gestionnaire audio avec musique ambient minimalist (Mission 21)
## Ambiance Tarot : piano, synths doux, sonsNatureux

var current_volume := 0.7
var music_volume := 0.5
var sfx_volume := 0.8

var _audio_stream := AudioStreamPlayer.new()
var _sfx_player := AudioStreamPlayer.new()
var _background_music := ""

# Dossiers audio
const MUSIC_DIR := "res://audio/music/"
const SFX_DIR := "res://audio/sfx/"

# Ambiance douce pour le tarot
var ambient_tracks := [
	"tarot_meditation_loop.ogg",
	"mystic_forest_ambient.ogg",
	"card_deal_soft.ogg",
	"ritual_chant_loop.ogg"
]

func _ready() -> void:
	add_child(_audio_stream)
	add_child(_sfx_player)
	_audio_stream.stream = AudioStreamOGGVorbis.new()
	_audio_stream.autoplay = false

func play_background_music(track_name: String = "tarot_meditation_loop") -> void:
	var path := MUSIC_DIR + track_name + ".ogg"

	if ResourceLoader.exists(path):
		var stream := ResourceLoader.load(path) as AudioStream
		_audio_stream.stream = stream
		_audio_stream.volume_db = linear_to_db(music_volume * current_volume)
		_audio_stream.play()
		_background_music = track_name

func play_sfx(sound_name: String, volume_scale: float = 1.0) -> void:
	var path := SFX_DIR + sound_name + ".ogg"

	if ResourceLoader.exists(path):
		var stream := ResourceLoader.load(path) as AudioStream
		_sfx_player.stream = stream
		_sfx_player.volume_db = linear_to_db(sfx_volume * volume_scale)
		_sfx_player.play()

func stop_music(fade_out: bool = true) -> void:
	if fade_out:
		var tween := create_tween()
		tween.tween_property(_audio_stream, "volume_db", -80, 1.0)
		tween.tween_callback(_audio_stream.stop)
	else:
		_audio_stream.stop()

func set_volume(volume: float) -> void:
	current_volume = clamp(volume, 0.0, 1.0)
	if _audio_stream.playing:
		_audio_stream.volume_db = linear_to_db(music_volume * current_volume)

func get_track_list() -> Array:
	return ambient_tracks.duplicate(true)