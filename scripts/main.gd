extends Node2D

const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const SaveManagerScript := preload("res://scripts/core/save_manager.gd")
const AudioManagerScript := preload("res://scripts/core/audio_manager.gd")
const CosmeticsCatalogScript := preload("res://scripts/core/cosmetics_catalog.gd")
const BiomeCatalogScript := preload("res://scripts/core/biome_catalog.gd")
const GameWorldScene := preload("res://scenes/world/game_world.tscn")
const HUDScene := preload("res://scenes/ui/hud.tscn")
const GameOverScene := preload("res://scenes/ui/game_over.tscn")
const PauseToastScene := preload("res://scenes/ui/pause_toast.tscn")
const WardrobeScene := preload("res://scenes/ui/wardrobe_modal.tscn")

var save_mgr = SaveManagerScript.new()
var audio_mgr: Node
var world: Node2D
var hud: CanvasLayer
var game_over: CanvasLayer
var pause_toast: CanvasLayer
var wardrobe: CanvasLayer
var _current_biome_id: String = "rain_pond"


func _ready() -> void:
	save_mgr.load_data()

	audio_mgr = AudioManagerScript.new()
	audio_mgr.name = "AudioManager"
	add_child(audio_mgr)
	audio_mgr.set_muted(save_mgr.muted)

	world = GameWorldScene.instantiate()
	add_child(world)
	world.set_reduced_motion(save_mgr.reduced_motion)
	world.apply_frog_skin(CosmeticsCatalogScript.get_skin_by_id(save_mgr.equipped_skin))
	var start_biome: Dictionary = BiomeCatalogScript.get_biome_for_distance(0.0)
	_current_biome_id = start_biome["id"]
	world.set_biome_palette(start_biome, true)

	hud = HUDScene.instantiate()
	add_child(hud)
	world.hud_top_block_y = hud.get_top_block_y()
	hud.set_mute_state(save_mgr.muted)
	hud.set_reduced_motion_state(save_mgr.reduced_motion)
	hud.update_stats(0.0, save_mgr.best_distance_m, 0)
	hud.set_ready_hints_visible(true, true)

	game_over = GameOverScene.instantiate()
	add_child(game_over)

	pause_toast = PauseToastScene.instantiate()
	add_child(pause_toast)

	wardrobe = WardrobeScene.instantiate()
	add_child(wardrobe)

	# Wire GameWorld -> Audio + UI
	world.state_changed.connect(_on_world_state_changed)
	world.stats_updated.connect(_on_stats_updated)
	world.aim_started.connect(_on_aim_started)
	world.aim_power_step.connect(_on_aim_power_step)
	world.jump_launched.connect(_on_jump_launched)
	world.sink_warning.connect(_on_sink_warning)
	world.landed_feedback.connect(_on_landed_feedback)
	world.run_ended.connect(_on_run_ended)

	# Wire UI -> Main
	hud.mute_toggled.connect(_on_mute_toggled)
	hud.reduced_motion_toggled.connect(_on_reduced_motion_toggled)
	hud.wardrobe_requested.connect(_on_open_wardrobe)
	game_over.replay_requested.connect(_on_replay_requested)
	game_over.wardrobe_requested.connect(_on_open_wardrobe)
	pause_toast.resume_requested.connect(_on_resume_requested)
	wardrobe.skin_selected.connect(_on_skin_selected)
	wardrobe.skin_unlocked.connect(_on_skin_unlocked)
	wardrobe.closed.connect(_on_wardrobe_closed)


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_APPLICATION_FOCUS_OUT
		or what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT
	):
		_handle_focus_lost()


func _handle_focus_lost() -> void:
	if world == null:
		return
	if world.state.game_state == RainhopStateScript.GameState.PLAYING:
		if world.pause_world() and pause_toast != null:
			pause_toast.visible = true
	else:
		world.cancel_active_drag()


func _on_world_state_changed(new_state: int) -> void:
	if hud != null:
		hud.set_ready_hints_visible(new_state == RainhopStateScript.GameState.READY, true)


func _on_stats_updated(distance_m: float, run_fireflies: int) -> void:
	var shown_best: float = maxf(save_mgr.best_distance_m, distance_m)
	hud.update_stats(distance_m, shown_best, run_fireflies)
	var biome: Dictionary = BiomeCatalogScript.get_biome_for_distance(distance_m)
	if biome["id"] != _current_biome_id:
		_current_biome_id = biome["id"]
		world.set_biome_palette(biome, false)
		hud.show_biome_banner(biome["name"])
		audio_mgr.play_sfx("new_record", -3.0, 1.05)


func _on_aim_started() -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("charge", -6.0, 1.0)


func _on_aim_power_step(power_ratio: float) -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("charge_tick", -7.0, lerpf(0.85, 1.42, power_ratio))


func _on_jump_launched(power_ratio: float) -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("jump", -1.5, lerpf(0.90, 1.18, power_ratio))


func _on_sink_warning(progress: float) -> void:
	var urgency: float = clampf((progress - 0.75) / 0.25, 0.0, 1.0)
	audio_mgr.play_sfx("sink_warn", -2.5, lerpf(1.0, 1.38, urgency))


func _on_landed_feedback(zone: int, perfect_bonus: int, pickup_bonus: int, _world_pos: Vector2) -> void:
	if pickup_bonus > 0:
		audio_mgr.play_sfx("firefly_pickup", -1.5, 1.0)
	if perfect_bonus > 0:
		audio_mgr.play_sfx("land_perfect", -1.5, 1.0)
	elif zone == BallisticsScript.LandingZone.EDGE_SAVE:
		audio_mgr.play_sfx("land_edge", -2.0, 1.0)
	else:
		audio_mgr.play_sfx("land_normal", -2.0, 1.0)


func _on_run_ended(loss_reason: int, distance_m: float, run_fireflies: int) -> void:
	audio_mgr.play_sfx("splash_lose", -1.0, 1.0)
	pause_toast.visible = false
	var summary: Dictionary = save_mgr.record_run_result(distance_m, run_fireflies)
	if summary["is_new_best"]:
		audio_mgr.play_sfx("new_record", -2.0, 1.0)
	hud.update_stats(distance_m, save_mgr.best_distance_m, run_fireflies)
	game_over.show_result(
		loss_reason,
		distance_m,
		save_mgr.best_distance_m,
		summary["is_new_best"],
		run_fireflies,
		save_mgr.total_fireflies,
		save_mgr.storage_available,
		true
	)


func _on_mute_toggled() -> void:
	audio_mgr.unlock_audio()
	save_mgr.muted = not save_mgr.muted
	audio_mgr.set_muted(save_mgr.muted)
	if not save_mgr.muted:
		audio_mgr.play_sfx("ui_click", -3.0, 1.0)
	hud.set_mute_state(save_mgr.muted)
	save_mgr.save_data()


func _on_reduced_motion_toggled() -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("ui_click", -3.5, 1.05)
	save_mgr.reduced_motion = not save_mgr.reduced_motion
	world.set_reduced_motion(save_mgr.reduced_motion)
	hud.set_reduced_motion_state(save_mgr.reduced_motion)
	save_mgr.save_data()


func _on_replay_requested() -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("ui_click", -3.0, 1.1)
	game_over.hide_overlay()
	pause_toast.visible = false
	var start_biome: Dictionary = BiomeCatalogScript.get_biome_for_distance(0.0)
	_current_biome_id = start_biome["id"]
	world.set_biome_palette(start_biome, true)
	world.reset_run()
	hud.update_stats(0.0, save_mgr.best_distance_m, 0)


func _on_resume_requested() -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("ui_click", -3.5, 1.0)
	pause_toast.visible = false
	world.resume_world()


func _on_open_wardrobe() -> void:
	audio_mgr.unlock_audio()
	audio_mgr.play_sfx("ui_click", -3.5, 1.0)
	world.cancel_active_drag()
	wardrobe.open_wardrobe(save_mgr.total_fireflies, save_mgr.unlocked_skins, save_mgr.equipped_skin)


func _on_wardrobe_closed() -> void:
	audio_mgr.play_sfx("ui_click", -4.5, 0.92)


func _on_skin_selected(skin_id: String) -> void:
	if save_mgr.equip_skin(skin_id):
		world.apply_frog_skin(CosmeticsCatalogScript.get_skin_by_id(skin_id))
		audio_mgr.play_sfx("ui_click", -3.0, 1.18)
		wardrobe.refresh(save_mgr.total_fireflies, save_mgr.unlocked_skins, save_mgr.equipped_skin)


func _on_skin_unlocked(skin_id: String, cost: int) -> void:
	if save_mgr.unlock_skin(skin_id, cost):
		world.apply_frog_skin(CosmeticsCatalogScript.get_skin_by_id(skin_id))
		audio_mgr.play_sfx("new_record", -2.0, 1.08)
		wardrobe.refresh(save_mgr.total_fireflies, save_mgr.unlocked_skins, save_mgr.equipped_skin)
