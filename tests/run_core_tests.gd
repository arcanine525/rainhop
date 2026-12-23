extends SceneTree

const GameConfigScript := preload("res://scripts/core/game_config.gd")
const RainhopStateScript := preload("res://scripts/core/game_state.gd")
const BallisticsScript := preload("res://scripts/core/ballistics.gd")
const LevelGeneratorScript := preload("res://scripts/core/level_generator.gd")
const SaveManagerScript := preload("res://scripts/core/save_manager.gd")
const CosmeticsCatalogScript := preload("res://scripts/core/cosmetics_catalog.gd")
const BiomeCatalogScript := preload("res://scripts/core/biome_catalog.gd")
const AudioManagerScript := preload("res://scripts/core/audio_manager.gd")
const LilyPadScene := preload("res://scenes/entities/lily_pad.tscn")
const MainScene := preload("res://scenes/main.tscn")

var _failures: int = 0
var _ran: bool = false


func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	print("Running Rainhop full core + boot test suite...")
	_test_game_config_invariants()
	_test_state_machine_guards()
	_test_ballistics_determinism_and_preview()
	_test_swept_landing_and_zones()
	_test_pad_sinking_tiebreaker_and_firefly()
	_test_level_generator_1000_segments()
	_test_save_manager_resilience()
	_test_biome_transitions()
	_test_audio_assets_and_manager()
	_test_main_scene_boots_cleanly()

	if _failures > 0:
		printerr("FAILED: %d assertion(s) failed." % _failures)
		quit(1)
	else:
		print("PASS: All Rainhop core tests passed.")
		quit(0)
	return true


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("  [FAIL] %s" % msg)
	else:
		print("  [OK] %s" % msg)


func _test_game_config_invariants() -> void:
	_assert_true(
		GameConfigScript.VIEWPORT_WIDTH == 540.0 and GameConfigScript.VIEWPORT_HEIGHT == 960.0,
		"Viewport logic size locked at 540x960"
	)
	_assert_true(
		GameConfigScript.GRAVITY > 0.0 and GameConfigScript.FIXED_DT > 0.0,
		"Positive fixed-step physics parameters"
	)
	_assert_true(
		GameConfigScript.DRAG_MIN_PX > 0.0 and GameConfigScript.DRAG_MIN_PX < GameConfigScript.DRAG_MAX_PX,
		"Drag dead-zone strictly less than max drag"
	)
	_assert_true(
		GameConfigScript.RATIO_PERFECT < GameConfigScript.RATIO_NORMAL
		and GameConfigScript.RATIO_NORMAL < GameConfigScript.RATIO_EDGE_SAVE,
		"Landing zone thresholds strictly ordered (Perfect < Normal < Edge)"
	)
	_assert_true(
		GameConfigScript.SINK_DURATION_BASE >= 2.5 and GameConfigScript.SINK_DURATION_BASE <= 3.5,
		"Sink duration hypothesis within 2.5-3.5s band"
	)
	_assert_true(
		GameConfigScript.FIREFLIES_PERFECT_BONUS == 1 and GameConfigScript.FIREFLIES_FAR_PAD_PICKUP == 2,
		"Locked firefly reward values (+1 Perfect, +2 Far Pad)"
	)


func _test_state_machine_guards() -> void:
	var sm = RainhopStateScript.new()
	_assert_true(sm.game_state == RainhopStateScript.GameState.READY, "Starts in READY")
	_assert_true(not sm.launch(), "Cannot launch without aiming first")
	_assert_true(sm.begin_aim() and sm.cancel_aim(), "Can aim and cancel back to IDLE_ON_PAD")
	_assert_true(sm.begin_aim() and sm.launch(), "Launch transitions READY -> PLAYING & AIRBORNE")
	_assert_true(not sm.begin_aim() and not sm.launch(), "Blocks double-launch while AIRBORNE")
	_assert_true(sm.land_on_pad(), "Can land back on pad from AIRBORNE")
	_assert_true(sm.begin_aim() and sm.pause(), "Pause cancels active aim safely")
	_assert_true(sm.frog_state == RainhopStateScript.FrogState.IDLE_ON_PAD, "Aim cleared on pause")
	_assert_true(sm.resume() and sm.trigger_sink_loss(), "Resume + sink loss triggers GAME_OVER")
	_assert_true(not sm.begin_aim() and not sm.launch(), "Blocks all launch input after GAME_OVER")
	sm.reset()
	_assert_true(
		sm.game_state == RainhopStateScript.GameState.READY
		and sm.frog_state == RainhopStateScript.FrogState.IDLE_ON_PAD,
		"Reset restores clean initial state"
	)


func _test_ballistics_determinism_and_preview() -> void:
	# Dead-zone check
	_assert_true(
		BallisticsScript.drag_to_velocity(Vector2(-10.0, 10.0)) == Vector2.ZERO,
		"Drag below dead-zone cancels launch"
	)

	# Angle clamping on extreme drags
	var v_flat: Vector2 = BallisticsScript.drag_to_velocity(Vector2(-120.0, -40.0))
	var flat_deg: float = rad_to_deg(atan2(-v_flat.y, v_flat.x))
	_assert_true(
		absf(flat_deg - GameConfigScript.LAUNCH_ANGLE_MIN_DEG) < 0.05,
		"Low/inverted drag clamps cleanly to min launch angle"
	)
	var v_steep: Vector2 = BallisticsScript.drag_to_velocity(Vector2(60.0, 140.0))
	var steep_deg: float = rad_to_deg(atan2(-v_steep.y, v_steep.x))
	_assert_true(
		absf(steep_deg - GameConfigScript.LAUNCH_ANGLE_MAX_DEG) < 0.05,
		"Backward pull clamps cleanly to max launch angle"
	)

	# Determinism & exact match between preview dots and fixed-step flight
	var origin := Vector2(140.0, 560.0)
	var drag := Vector2(-95.0, 115.0)
	var v1: Vector2 = BallisticsScript.drag_to_velocity(drag)
	var v2: Vector2 = BallisticsScript.drag_to_velocity(drag)
	_assert_true(v1 == v2 and v1.length() > 0.0, "Identical drag produces identical velocity")

	var preview: PackedVector2Array = BallisticsScript.build_preview_points(origin, v1)
	_assert_true(preview.size() >= 5 and preview.size() <= 7, "Short preview yields 5-7 dots")

	var pos: Vector2 = origin
	var vel: Vector2 = v1
	var matched_all := true
	var idx: int = 0
	for tick in range(1, GameConfigScript.PREVIEW_TICKS + 1):
		var stepped: Dictionary = BallisticsScript.step_point(pos, vel, GameConfigScript.FIXED_DT)
		pos = stepped["pos"]
		vel = stepped["vel"]
		if tick % GameConfigScript.PREVIEW_DOT_STEP == 0 or tick == GameConfigScript.PREVIEW_TICKS:
			if pos.distance_to(preview[idx]) > 0.001:
				matched_all = false
			idx += 1
	_assert_true(matched_all and idx == preview.size(), "Preview dots match fixed-step flight exactly")


func _test_swept_landing_and_zones() -> void:
	# High-speed downward plunge (dy = 28px in one step) must NOT tunnel through thin surface y=500
	var high_speed_hit: Dictionary = BallisticsScript.check_landing_segment(
		Vector2(290.0, 486.0),
		Vector2(305.0, 514.0),
		300.0,
		500.0,
		80.0
	)
	_assert_true(high_speed_hit["hit"], "Swept landing prevents tunneling at high downward speed")

	# Upward pass through pad surface from below must NOT trigger landing
	var upward_pass: Dictionary = BallisticsScript.check_landing_segment(
		Vector2(300.0, 520.0),
		Vector2(300.0, 485.0),
		300.0,
		500.0,
		120.0
	)
	_assert_true(not upward_pass["hit"], "Ascending through pad from below does not land")

	# Landing zone classification boundaries (half_w = 50)
	_assert_true(
		BallisticsScript.classify_landing(300.0, 300.0, 50.0) == BallisticsScript.LandingZone.PERFECT,
		"Center hit classifies as PERFECT"
	)
	_assert_true(
		BallisticsScript.classify_landing(314.0, 300.0, 50.0) == BallisticsScript.LandingZone.PERFECT,
		"28% boundary hit classifies as PERFECT"
	)
	_assert_true(
		BallisticsScript.classify_landing(335.0, 300.0, 50.0) == BallisticsScript.LandingZone.NORMAL,
		"70% hit classifies as NORMAL"
	)
	_assert_true(
		BallisticsScript.classify_landing(352.0, 300.0, 50.0) == BallisticsScript.LandingZone.EDGE_SAVE,
		"104% slight rim graze classifies as EDGE_SAVE"
	)
	_assert_true(
		BallisticsScript.classify_landing(360.0, 300.0, 50.0) == BallisticsScript.LandingZone.MISS,
		"120% miss outside rim classifies as MISS"
	)


func _test_pad_sinking_tiebreaker_and_firefly() -> void:
	# Pad 0 (safe start) never sinks
	var pad0 := LilyPadScene.instantiate()
	pad0.setup(0, Vector2(140.0, 560.0), GameConfigScript.PAD_WIDTH_START, true, false, 3.0, false)
	pad0.on_frog_landed(BallisticsScript.LandingZone.PERFECT, 140.0)
	var pad0_sunk := false
	for _i in range(600):
		if pad0.step_pad(GameConfigScript.FIXED_DT):
			pad0_sunk = true
	_assert_true(not pad0_sunk and pad0.get_sink_stage() == 0, "Pad 0 never sinks before first jump")
	pad0.free()

	# Pad 1 sinks at 3.0s and collects +2 firefly only once
	var pad1 := LilyPadScene.instantiate()
	pad1.setup(1, Vector2(360.0, 500.0), GameConfigScript.PAD_WIDTH_RISKY, false, true, 3.0, true)
	var first_pickup: int = pad1.collect_firefly()
	var second_pickup: int = pad1.collect_firefly()
	_assert_true(
		first_pickup == GameConfigScript.FIREFLIES_FAR_PAD_PICKUP and second_pickup == 0,
		"Risky pad firefly awards +2 once and never double-counts"
	)

	pad1.on_frog_landed(BallisticsScript.LandingZone.NORMAL, 360.0)
	var stage1_seen := false
	var stage2_seen := false
	var stage3_seen := false
	var sunk_tick := -1
	for tick in range(1, 200):
		var sunk_now: bool = pad1.step_pad(GameConfigScript.FIXED_DT)
		var st: int = pad1.get_sink_stage()
		if st == 1:
			stage1_seen = true
		elif st == 2:
			stage2_seen = true
		elif st == 3:
			stage3_seen = true
		if sunk_now:
			sunk_tick = tick
			break
	_assert_true(
		stage1_seen and stage2_seen and stage3_seen and sunk_tick >= 179 and sunk_tick <= 182,
		"Regular pad progresses through stages 1->2->3 and sinks at ~3.0s"
	)
	pad1.free()

	# Tie-breaker: launch queued on the exact same tick as sink wins cleanly
	var sm = RainhopStateScript.new()
	sm.begin_aim()
	sm.launch()
	sm.land_on_pad()
	sm.begin_aim()
	var escaped: bool = sm.launch()
	var sink_blocked: bool = not sm.trigger_sink_loss()
	_assert_true(
		escaped and sink_blocked and sm.frog_state == RainhopStateScript.FrogState.AIRBORNE,
		"Same-tick tie-breaker favors successful launch escape over sink loss"
	)


func _test_level_generator_1000_segments() -> void:
	var seeds := [101, 202, 303, 404, 505]
	var total_segments := 0
	var total_branches := 0
	var unreachable_count := 0
	var min_sink_seen := 999.0

	for s in seeds:
		var gen = LevelGeneratorScript.new()
		var start_spec: Dictionary = gen.reset(s, Vector2(140.0, 560.0))
		var prev_anchor: Vector2 = start_spec["pos"]

		for step in range(1, 201):
			var seg: Array = gen.generate_next_segment()
			total_segments += 1

			if step <= 2:
				if seg.size() != 1 or seg[0]["has_firefly"]:
					unreachable_count += 1

			if seg.size() == 1:
				var p: Dictionary = seg[0]
				min_sink_seen = minf(min_sink_seen, p["sink_duration"])
				if not BallisticsScript.can_reach_pad(prev_anchor, p["pos"].x, p["pos"].y, p["width"], 0.25, 0.90)["reachable"]:
					unreachable_count += 1
				prev_anchor = p["pos"]
			elif seg.size() == 4:
				total_branches += 1
				var near1: Dictionary = seg[0]
				var risky: Dictionary = seg[1]
				var near2: Dictionary = seg[2]
				var rejoin: Dictionary = seg[3]
				for p in seg:
					min_sink_seen = minf(min_sink_seen, p["sink_duration"])
				if not risky["has_firefly"] or not risky["is_risky_branch"]:
					unreachable_count += 1
				var ok1: bool = BallisticsScript.can_reach_pad(prev_anchor, near1["pos"].x, near1["pos"].y, near1["width"], 0.25, 0.90)["reachable"]
				var ok2: bool = BallisticsScript.can_reach_pad(near1["pos"], near2["pos"].x, near2["pos"].y, near2["width"], 0.25, 0.90)["reachable"]
				var ok3: bool = BallisticsScript.can_reach_pad(prev_anchor, risky["pos"].x, risky["pos"].y, risky["width"], 0.25, 0.94)["reachable"]
				var ok4: bool = BallisticsScript.can_reach_pad(near2["pos"], rejoin["pos"].x, rejoin["pos"].y, rejoin["width"], 0.25, 0.90)["reachable"]
				var ok5: bool = BallisticsScript.can_reach_pad(risky["pos"], rejoin["pos"].x, rejoin["pos"].y, rejoin["width"], 0.25, 0.90)["reachable"]
				if not (ok1 and ok2 and ok3 and ok4 and ok5):
					unreachable_count += 1
				prev_anchor = rejoin["pos"]
			else:
				unreachable_count += 1

	_assert_true(
		total_segments == 1000 and unreachable_count == 0,
		"1,000 generated segments across 5 seeds are 100%% reachable (branches=%d)" % total_branches
	)
	_assert_true(total_branches >= 150, "Generator regularly produces safe/risky branches (%d)" % total_branches)
	_assert_true(
		min_sink_seen >= GameConfigScript.SINK_DURATION_MIN - 0.001,
		"Sink duration never drops below fair minimum 2.2s (min=%.2fs)" % min_sink_seen
	)


func _test_save_manager_resilience() -> void:
	var tmp_path := "user://test_rainhop_save_v1.json"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	# 1. Missing file falls back cleanly to defaults
	var mgr = SaveManagerScript.new(tmp_path)
	_assert_true(not mgr.load_data() and mgr.best_distance_m == 0.0, "Missing save file uses clean defaults")

	# 2. Recording runs updates best monotonically & accumulates fireflies
	var res1: Dictionary = mgr.record_run_result(14.6, 5)
	_assert_true(res1["is_new_best"] and res1["saved"], "First run sets new best and persists")
	var res2: Dictionary = mgr.record_run_result(8.2, 3)
	_assert_true(
		not res2["is_new_best"] and absf(mgr.best_distance_m - 14.6) < 0.05 and mgr.total_fireflies == 8,
		"Shorter run preserves best distance while accumulating fireflies"
	)

	# 3. Reloading from disk preserves settings, best record, and fireflies
	mgr.muted = true
	mgr.reduced_motion = true
	mgr.save_data()
	var mgr2 = SaveManagerScript.new(tmp_path)
	_assert_true(
		mgr2.load_data()
		and absf(mgr2.best_distance_m - 14.6) < 0.05
		and mgr2.total_fireflies == 8
		and mgr2.muted
		and mgr2.reduced_motion,
		"Reload from disk restores record, fireflies, and settings"
	)

	# 4. Cosmetics unlock & equip persistence
	mgr2.record_run_result(10.0, 10) # total now 18
	_assert_true(not mgr2.unlock_skin("crown", 60), "Cannot unlock skin costing more than balance")
	_assert_true(mgr2.unlock_skin("amber", 12) and mgr2.total_fireflies == 6 and mgr2.equipped_skin == "amber", "Unlocking affordable skin deducts fireflies and equips it")
	_assert_true(CosmeticsCatalogScript.get_skin_by_id("amber")["id"] == "amber", "Catalog returns unlocked skin palette")

	# 5. Corrupted JSON falls back cleanly without crashing
	var bad_file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if bad_file != null:
		bad_file.store_string("{corrupt json!!!")
		bad_file.close()
	var mgr3 = SaveManagerScript.new(tmp_path)
	_assert_true(
		not mgr3.load_data() and mgr3.best_distance_m == 0.0 and mgr3.unlocked_skins.has("jade"),
		"Corrupted save JSON safely resets to defaults"
	)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_biome_transitions() -> void:
	_assert_true(
		BiomeCatalogScript.get_biome_for_distance(0.0)["id"] == "rain_pond",
		"Starts in rain_pond biome at 0m"
	)
	_assert_true(
		BiomeCatalogScript.get_biome_for_distance(25.0)["id"] == "firefly_forest",
		"Transitions to firefly_forest at 25m"
	)
	_assert_true(
		BiomeCatalogScript.get_biome_for_distance(60.0)["id"] == "mist_lake",
		"Transitions to mist_lake at 55m+"
	)


func _test_audio_assets_and_manager() -> void:
	var all_valid := true
	var count := 0
	for sfx_name in AudioManagerScript.SFX_STREAMS.keys():
		var st: AudioStream = AudioManagerScript.SFX_STREAMS[sfx_name]
		if not (st is AudioStreamWAV) or st.mix_rate != 44100 or st.data.size() <= 0:
			all_valid = false
		count += 1
	var rain: AudioStream = AudioManagerScript.RAIN_STREAM
	var music: AudioStream = AudioManagerScript.MUSIC_STREAM
	if not (rain is AudioStreamWAV) or rain.mix_rate != 44100 or rain.data.size() <= 0:
		all_valid = false
	if not (music is AudioStreamWAV) or music.mix_rate != 44100 or music.data.size() <= 0:
		all_valid = false
	_assert_true(all_valid and count == 11, "All 11 SFX + rain + pond BGM load as 44.1kHz WAV streams")

	var mgr = AudioManagerScript.new()
	mgr._ready()
	var jump_p: AudioStreamPlayer = mgr.get_player("jump")
	var bgm_p: AudioStreamPlayer = mgr.get_music_player()
	_assert_true(
		jump_p != null
		and jump_p.playback_type == AudioServer.PLAYBACK_TYPE_STREAM
		and jump_p.max_polyphony == 4
		and bgm_p != null
		and bgm_p.stream is AudioStreamWAV
		and bgm_p.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"AudioManager binds polyphonic STREAM players + looping pond BGM without const mutation"
	)
	mgr.free()


func _test_main_scene_boots_cleanly() -> void:
	var main_node := MainScene.instantiate()
	_assert_true(main_node != null, "Main scene instantiates cleanly")
	get_root().add_child(main_node)
	_assert_true(
		main_node.world != null
		and main_node.hud != null
		and main_node.audio_mgr != null
		and main_node.game_over != null
		and main_node.pause_toast != null
		and main_node.wardrobe != null,
		"Main scene boots with World, HUD, AudioManager, GameOver, PauseToast, and Wardrobe"
	)
	main_node.audio_mgr.unlock_audio()
	main_node.audio_mgr.play_sfx("jump")
	_assert_true(
		main_node.audio_mgr.get_music_player() != null
		and main_node.audio_mgr.get_player("jump") != null,
		"Live Main AudioManager unlocks BGM and triggers SFX without errors"
	)
	get_root().remove_child(main_node)
	main_node.free()
