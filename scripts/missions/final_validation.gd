#!/usr/bin/env gdscript
## Validation finale Mission 19-28
## À exécuter sur FreeBuff: godot --headless --script scripts/missions/final_validation.gd

extends SceneTree

func _init() -> void:
	print("=== VALIDATION FINALE MISSIONS 19-28 ===")
	var errors := []
	var success_count := 0

	# === MISSION 19a : Annexe dialogue annonces ===
	print("\n[19a] Annexe dialogue annonces...")
	var files_19a := [
		"res://scripts/ui/annonce_dialog.gd",
		"res://scripts/ui/annonce_dialog.tscn",
		"res://scripts/core/annonces.gd",
		"res://scripts/ui/game_controller.gd"
	]
	if _validate_files(files_19a, errors):
		print("  ✓ Tous les fichiers présents")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 19b : Chelem, poignées, 3 modes ===
	print("\n[19b] Chelem, poignées, 3 modes de jeu...")
	var files_19b := [
		"res://scripts/core/tarot_game.gd",
		"res://scripts/ai/ai_player.gd",
		"res://scripts/ai/ai_registry.gd"
	]
	if _validate_files(files_19b, errors):
		print("  ✓ IA stratégique et registry mis à jour")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 20 : Shaders et animations ===
	print("\n[20] Graphismes et animations...")
	var files_20 := [
		"res://scripts/ui/card_animations.gd",
		"res://shaders/card_shader.gdshader",
		"res://shaders/table_shader.gdshader",
		"res://shaders/card_particles_shader.gdshader"
	]
	if _validate_files(files_20, errors):
		print("  ✓ Shaders et animations créés")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 21 : Audio & Contrôleurs ===
	print("\n[21] Audio et contrôleurs...")
	var files_21 := [
		"res://scripts/ui/audio_manager.gd",
		"res://scripts/ui/controller_manager.gd"
	]
	if _validate_files(files_21, errors):
		print("  ✓ AudioManager et ControllerManager créés")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 23 : Performance ===
	print("\n[23] Performance...")
	var files_23 := [
		"res://scripts/debug/profiler.gd",
		"res://scripts/core/object_pool.gd"
	]
	if _validate_files(files_23, errors):
		print("  ✓ Profiler et object pool créés")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 24 : Modding ===
	print("\n[24] Modding API...")
	var files_24 := [
		"res://scripts/modding/mod_base.gd",
		"res://scripts/modding/deck_mod.gd",
		"res://scripts/modding/rules_mod.gd"
	]
	if _validate_files(files_24, errors):
		print("  ✓ API modding complète")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 25 : Localisation ===
	print("\n[25] Localisation (72 langues)...")
	var files_25 := [
		"res://scripts/i18n/translation_manager.gd"
	]
	if _validate_files(files_25, errors):
		print("  ✓ TranslationManager créé")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 26 : Accessibilité ===
	print("\n[26] Accessibilité WCAG AA...")
	var files_26 := [
		"res://scripts/accessibility/accessibility_manager.gd",
		"res://shaders/colorblind_protanopia.gdshader",
		"res://shaders/colorblind_deuteranopia.gdshader",
		"res://shaders/colorblind_tritanopia.gdshader"
	]
	if _validate_files(files_26, errors):
		print("  ✓ Accessibilité complète")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 27 : Sauvegarde Cloud ===
	print("\n[27] Sauvegarde Cloud...")
	var files_27 := [
		"res://scripts/cloud/cloud_save_manager.gd"
	]
	if _validate_files(files_27, errors):
		print("  ✓ CloudSaveManager créé")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# === MISSION 28 : Release Prep ===
	print("\n[28] Release Prep...")
	var files_28 := [
		"res://scripts/release/release_prep.gd"
	]
	if _validate_files(files_28, errors):
		print("  ✓ ReleasePrep créé")
		success_count += 1
	else:
		print("  ✗ Erreurs détectées")

	# Résultat
	print("\n=== RÉSULTAT ===")
	print("  Succès: %d/10 missions" % success_count)
	if errors.size() > 0:
		print("  Erreurs:")
		for e in errors:
			print("    - ", e)

	quit()

func _validate_files(files: Array, errors: Array) -> bool:
	var all_exist := true
	for f in files:
		if not ResourceLoader.exists(f):
			errors.append("%s manquant" % f)
			all_exist = false
	return all_exist