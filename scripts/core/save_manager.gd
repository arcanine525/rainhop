class_name SaveManager
extends RefCounted

const GameConfigScript := preload("res://scripts/core/game_config.gd")

var save_path: String = GameConfigScript.SAVE_PATH
var storage_available: bool = true

var best_distance_m: float = 0.0
var total_fireflies: int = 0
var best_run_fireflies: int = 0
var runs_played: int = 0
var muted: bool = false
var reduced_motion: bool = false
var unlocked_skins: Array = ["jade"]
var equipped_skin: String = "jade"


func _init(custom_path: String = GameConfigScript.SAVE_PATH) -> void:
	save_path = custom_path
	reset_defaults()


func reset_defaults() -> void:
	best_distance_m = 0.0
	total_fireflies = 0
	best_run_fireflies = 0
	runs_played = 0
	muted = false
	reduced_motion = false
	unlocked_skins = ["jade"]
	equipped_skin = "jade"


func to_dict() -> Dictionary:
	return {
		"version": GameConfigScript.SAVE_VERSION,
		"best_distance_m": snappedf(best_distance_m, 0.1),
		"total_fireflies": total_fireflies,
		"best_run_fireflies": best_run_fireflies,
		"runs_played": runs_played,
		"unlocked_skins": unlocked_skins.duplicate(),
		"equipped_skin": equipped_skin,
		"settings": {
			"muted": muted,
			"reduced_motion": reduced_motion,
		},
	}


func load_data() -> bool:
	reset_defaults()
	if not FileAccess.file_exists(save_path):
		return false

	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		storage_available = false
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		# Corrupted JSON: fall back safely to defaults without crashing
		reset_defaults()
		return false

	var data: Dictionary = parsed
	best_distance_m = maxf(0.0, float(data.get("best_distance_m", 0.0)))
	total_fireflies = maxi(0, int(data.get("total_fireflies", 0)))
	best_run_fireflies = maxi(0, int(data.get("best_run_fireflies", 0)))
	runs_played = maxi(0, int(data.get("runs_played", 0)))

	var raw_skins: Variant = data.get("unlocked_skins", ["jade"])
	if typeof(raw_skins) == TYPE_ARRAY:
		unlocked_skins.clear()
		for item in raw_skins:
			if typeof(item) == TYPE_STRING and not unlocked_skins.has(item):
				unlocked_skins.append(item)
	if not unlocked_skins.has("jade"):
		unlocked_skins.insert(0, "jade")

	var raw_equipped: String = str(data.get("equipped_skin", "jade"))
	equipped_skin = raw_equipped if unlocked_skins.has(raw_equipped) else "jade"

	var settings: Variant = data.get("settings", {})
	if typeof(settings) == TYPE_DICTIONARY:
		muted = bool(settings.get("muted", false))
		reduced_motion = bool(settings.get("reduced_motion", false))

	storage_available = true
	return true


func save_data() -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		storage_available = false
		return false
	var serialized: String = JSON.stringify(to_dict(), "\t")
	file.store_string(serialized)
	file.flush()
	var err: Error = file.get_error()
	file.close()
	storage_available = (err == OK)
	return storage_available


func record_run_result(distance_m: float, run_fireflies: int) -> Dictionary:
	var clean_dist: float = snappedf(maxf(0.0, distance_m), 0.1)
	var clean_flies: int = maxi(0, run_fireflies)
	var is_new_best: bool = clean_dist > best_distance_m and clean_dist > 0.0
	if is_new_best:
		best_distance_m = clean_dist
	total_fireflies += clean_flies
	if clean_flies > best_run_fireflies:
		best_run_fireflies = clean_flies
	runs_played += 1
	var saved: bool = save_data()
	return {
		"is_new_best": is_new_best,
		"saved": saved,
	}


func can_unlock_skin(skin_id: String, cost: int) -> bool:
	return not unlocked_skins.has(skin_id) and total_fireflies >= cost


func unlock_skin(skin_id: String, cost: int) -> bool:
	if not can_unlock_skin(skin_id, cost):
		return false
	total_fireflies -= cost
	unlocked_skins.append(skin_id)
	equipped_skin = skin_id
	save_data()
	return true


func equip_skin(skin_id: String) -> bool:
	if not unlocked_skins.has(skin_id):
		return false
	equipped_skin = skin_id
	save_data()
	return true
