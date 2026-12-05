class_name CloudSaveManager
extends Node

## Gestionnaire de sauvegarde cloud - Synchronisation état partagé

signal save_completed(success: bool, message: String)
signal load_completed(data: Dictionary, success: bool)

var api_endpoint := "https://api.theinfinitearcana.com/v1"
var sync_interval := 300  # 5 minutes
var auto_sync := true

var _http_request := HTTPRequest.new()
var _last_sync := 0
var _pending_save := false
var _local_data := {}

func _ready() -> void:
	add_child(_http_request)
	_http_request.request_completed.connect(_on_request_completed)
	_load_local_save()

func _load_local_save() -> void:
	var file := FileAccess.open("user://save_game.json", FileAccess.READ)
	if file:
		var json_str := file.get_as_text()
		file.close()
		_local_data = JSON.parse_string(json_str)
	else:
		_local_data = _create_default_save()

func _create_default_save() -> Dictionary:
	return {
		"version": 1,
		"profile": {
			"name": "Joueur",
			"avatar": "default",
			"created": Time.get_unix_time_from_datetime(Time.get_datetime_dict_from_system())
		},
		"statistics": {
			"games_played": 0,
			"games_won": 0,
			"total_score": 0,
			"chelems_achieved": 0,
			"poignees_declared": 0,
			"annonces_success": 0
		},
		"settings": {
			"difficulty": "normal",
			"game_mode": "normal",
			"music_volume": 0.5,
			"sfx_volume": 0.8,
			"locale": "fr"
		},
		"unlocks": [],
		"last_sync": 0
	}

func save_game(data: Dictionary) -> void:
	_local_data = data
	_local_data["last_save"] = Time.get_unix_time_from_datetime(Time.get_datetime_dict_from_system())
	_write_local_save()

	if auto_sync:
		_pending_save = true
		_try_sync()

func _write_local_save() -> void:
	var file := FileAccess.open("user://save_game.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_local_data, "\t"))
		file.close()

func load_game() -> Dictionary:
	return _local_data.duplicate(true)

func _try_sync() -> void:
	if _pending_save:
		_upload_save()

func _upload_save() -> void:
	var headers = [
		"Content-Type: application/json",
		"Authorization: Bearer %s" % _get_auth_token()
	]

	var payload := JSON.stringify({
		"data": _local_data,
		"timestamp": Time.get_unix_time_from_datetime(Time.get_datetime_dict_from_system())
	})

	_http_request.request("%s/save" % api_endpoint, headers, HTTPClient.METHOD_POST, payload)

func download_save() -> void:
	var headers = [
		"Authorization: Bearer %s" % _get_auth_token()
	]
	_http_request.request("%s/save" % api_endpoint, headers, HTTPClient.METHOD_GET)

func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	var response := JSON.parse_string(body.get_string_from_utf8())

	if response_code == 200:
		if result == HTTPClient.RESPONSE_OK:
			_pending_save = false
			_last_sync = Time.get_unix_time_from_datetime(Time.get_datetime_dict_from_system())
			_local_data["last_sync"] = _last_sync
			_write_local_save()
			save_completed.emit(true, "Sauvegarde synchronisée")
		else:
			save_completed.emit(false, "Erreur serveur: %d" % response_code)
	else:
		save_completed.emit(false, "Erreur réseau: %d" % response_code)

func _get_auth_token() -> String:
	# À implémenter avec authentification réelle
	return "demo_token"

func export_save() -> String:
	return JSON.stringify(_local_data, "\t")

func import_save(json_str: String) -> bool:
	var parsed := JSON.parse_string(json_str)
	if parsed:
		_local_data = parsed
		_write_local_save()
		return true
	return false

func get_sync_status() -> Dictionary:
	return {
		"last_sync": _last_sync,
		"pending": _pending_save,
		"auto_sync": auto_sync,
		"local_version": _local_data.get("version", 1)
	}

func set_auto_sync(enabled: bool) -> void:
	auto_sync = enabled
	if enabled and _pending_save:
		_try_sync()