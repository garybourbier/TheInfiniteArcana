#!/usr/bin/env gdscript
## Mission 25-28 : Localisation, Accessibilité, Cloud, Release (FreeBuff)
## Usage: godot --headless --script scripts/missions/mission_25_28_freebuff.gd

extends SceneTree

func _init() -> void:
	print("=== Mission 25-28 — FreeBuff Auto Execution ===")
	var success := true

	# Mission 25 : Localisation
	if not _task_25_localization():
		success = false

	# Mission 26 : Accessibilité
	if not _task_26_accessibility():
		success = false

	# Mission 27 : Sauvegarde Cloud
	if not _task_27_cloud_save():
		success = false

	# Mission 28 : Release Prep
	if not _task_28_release():
		success = false

	if success:
		print("=== TOUTES LES MISSIONS 25-28 TERMINÉES ===")
	else:
		print("=== CERTAINES MISSIONS ÉCHOUÉES ===")

	quit()

func _task_25_localization() -> bool:
	print("[25] Localisation (72 langues)...")

	var files := [
		"res://scripts/i18n/translation_manager.gd"
	]

	var all_present := true
	for f in files:
		if ResourceLoader.exists(f):
			print("  OK: ", f)
		else:
			print("  MANQUANT: ", f)
			all_present = false

	# Vérifier les dossiers de traduction
	var dir_access := DirAccess.open("res://translations/")
	if dir_access:
		var count := 0
		dir_access.list_dir_begin()
		var file_name := dir_access.get_next()
		while file_name != "":
			if file_name.ends_with(".csv") or file_name.ends_with(".translation"):
				count += 1
			file_name = dir_access.get_next()
		dir_access.list_dir_end()
		print("  Fichiers de traduction trouvés: %d" % count)
	else:
		print("  [!] Dossier translations/ non trouvé (création nécessaire)")

	return all_present

func _task_26_accessibility() -> bool:
	print("[26] Accessibilité WCAG AA...")

	var files := [
		"res://scripts/accessibility/accessibility_manager.gd",
		"res://shaders/colorblind_protanopia.gdshader",
		"res://shaders/colorblind_deuteranopia.gdshader",
		"res://shaders/colorblind_tritanopia.gdshader"
	]

	var all_present := true
	for f in files:
		if ResourceLoader.exists(f):
			print("  OK: ", f)
		else:
			print("  MANQUANT: ", f)
			all_present = false

	return all_present

func _task_27_cloud_save() -> bool:
	print("[27] Sauvegarde Cloud...")

	var files := [
		"res://scripts/cloud/cloud_save_manager.gd"
	]

	var all_present := true
	for f in files:
		if ResourceLoader.exists(f):
			print("  OK: ", f)
		else:
			print("  MANQUANT: ", f)
			all_present = false

	return all_present

func _task_28_release() -> bool:
	print("[28] Release Prep...")

	var files := [
		"res://scripts/release/release_prep.gd"
	]

	var all_present := true
	for f in files:
		if ResourceLoader.exists(f):
			print("  OK: ", f)
		else:
			print("  MANQUANT: ", f)
			all_present = false

	# Vérifier export_presets.cfg
	if ResourceLoader.exists("res://export_presets.cfg"):
		print("  OK: export_presets.cfg présent")
	else:
		print("  [!] export_presets.cfg manquant (requis pour builds)")

	return all_present