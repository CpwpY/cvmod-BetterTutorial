extends Node
## BetterTutorial 0.10.0 shared tutorial runtime (0.73.1 + 0.73.2 parry/no-parry-zone compatibility).
## Three appended offline Stage cards: BasicOps_v3 / BasicSkills_v3 / Advanced_v3 (new IDs, old stars inert).

const TITLES := {
	"Tutor01_BasicOps_v10": {"no": "22", "name": "基础操作", "hint": "移动 / 发球回位 / 张臂接一 / 普通拦网 / 规则"},
	"Tutor02_BasicSkills_v10": {"no": "23", "name": "基础技巧", "hint": "落点 / 扣线 / 探头 / 二触 / 跳传背传挑球假动作 / 冲刺扣 / 助跑 / 提前起跳 / 二触早攻 / 低球调整 / 多轮保护"},
	"Tutor03_Advanced_v10": {"no": "24", "name": "进阶技巧", "hint": "补扣 / 摘拦网球 / 弹反 / 完美拦网 / 空中横移 / 落地再起 / 下冲 / 跳法分用"},
}

const GOLD := Color(1.0, 0.78, 0.24)
const GOOD := Color(0.55, 1.0, 0.72)
const WARN := Color(1.0, 0.66, 0.32)
const SOFT := Color(0.72, 0.82, 0.92)
const PANEL_BG := Color(0.045, 0.065, 0.105, 0.93)

var host: MapScript
var level_id := ""
var info := {}
var ball: Ball
var own: Array = []
var enemy: Array = []

var khud: CanvasLayer
var ui_root: Control
var panel: PanelContainer
var title_label: Label
var main_label: Label
var meta_label: Label
var feedback_label: Label
var slow_label: Label
var _fb_token := 0

var events := {"dig": [], "atk": [], "jump": [], "dash": [], "window": [], "result": [], "defend": []}
var fall_history: Array = []
var _release_on_dig := false
var _release_on_atk := false

var _active: Player = null
var _flags_saved := false
var _bt_saved_match_settings: Dictionary = {}
var _bt_match_settings_touched := false
var _flags_restored := false
var _prev_skip := false
var _prev_score_change := true
var _prev_can_add_1 := true
var _prev_can_add_2 := true
var _done := false
var _entered := false
var _task_done := 0
var _task_total := 0
var _v4_cam_active := false
var _v4_cam_prev_manual := false
var _v4_cam_prev_zoom := Vector2.ONE
var _v4_cam_prev_pos := Vector2.ZERO
var _v4_cam_prev_manual_pos := Vector2.ZERO
var _v4_cam_prev_manual_zoom := Vector2.ONE
var _v4_cam_prev_process_input := true
var _v4_cam_prev_parent: Node = null
var _v4_cam_prev_current: Camera2D = null
var _v4_cam_prev_unit: Unit = null
var _v4_cam_prev_first_person := false
var _v4_slow_pref := 0.5
var _v4_slow_target := 0.0
var _v4_slow_station_active := false
var _v4_slow_validation := false
var _v4_slow_pref_loaded := false
var _v4_slow_focus_paused := false
var _bt_raw_prompt := ""
var _bt_raw_meta := ""
var _bt_raw_feedback := ""
var _bt_sig := ""
var _bt_last_device := "keyboard"
var _bt_quiz_row: HBoxContainer = null
var _bt_quiz_yes: Button = null
var _bt_quiz_no: Button = null
var coll_log: Array = []


func run() -> void:
	host = get_parent()
	var lvl = LevelManager.cur_level
	level_id = str(lvl.resource_name) if lvl != null else ""
	info = TITLES.get(level_id, {"no": "?", "name": level_id, "hint": ""})
	if OS.has_feature("dedicated_server") or not Game.is_host_handler:
		return
	_build_hud()
	_set_title()
	_set_prompt("准备训练场。")
	_set_meta("本地离线教学关（BetterTutorial 0.10.0）")
	_v4_camera_begin()
	await _sleep(0.25)
	await _prepare_session()
	if not is_instance_valid(self) or _done:
		return
	_entered = true
	print("[BetterTutorial] ENTER level=", level_id, " version=", Game.version, " own=", own.size())
	if OS.get_environment("BTUT_LAB_FREEPLAY") == "1":
		# Automated mechanics lab only: prepare arena/HUD but run no station coroutine.
		return
	match level_id:
		"Tutor01_BasicOps_v10":
			await _v4_run_basic_ops()
		"Tutor02_BasicSkills_v10":
			await _v4_run_basic_skills()
		"Tutor03_Advanced_v10":
			await _v4_run_advanced()
		_:
			await _finish(true)


func _exit_tree() -> void:
	_v4_camera_end()
	_restore_flags()
	_ui_layer_free()


# ---------------------------------------------------------------------------
# Tutorial camera (0.4.0): isolated fixed framing; parked players at +-5000
# and the stashed ball would otherwise make the game's auto zoom collapse to
# 0.05 on every station. Manual mode is restored on exit so other modes are
# untouched.
# ---------------------------------------------------------------------------

func _v4_camera_target() -> Dictionary:
	var vp := Vector2(1000.0, 625.0)
	var v := get_viewport()
	if v != null:
		vp = v.get_visible_rect().size
	# Frame the whole teaching area: server run-up at x~-1180, landing zone
	# up to x~+900 and high balls down to y~-600. Wider windows (20:9, 2.21:1)
	# show the same horizontal world span, using the extra width instead of
	# shrinking the court into a strip.
	var need_w := 2020.0
	var need_h := 700.0
	var cx := -245.0
	var cy := -195.0
	var z := minf(minf(vp.x / need_w, vp.y / need_h), 0.80)
	z = clampf(z, 0.34, 0.80)
	# Honor the game's own lock-view toggle (FirstPerson, set by the official
	# mobile ButtonBox "锁定视角" button or the FirstPerson input action).
	# Camera.unit ignores assignments while is_manual=true, so the tutorial
	# implements the same lock inside its manual framing: follow cur_player
	# at a readable fixed zoom; toggling off returns to the court overview.
	if is_instance_valid(GameCanvs) and GameCanvs.FirstPerson and is_instance_valid(Game.cur_player):
		return {"pos": Game.cur_player.global_position, "zoom": Vector2(z, z), "lock": true}
	return {"pos": Vector2(cx, cy), "zoom": Vector2(z, z)}


func _v4_camera_begin() -> void:
	if OS.has_feature("dedicated_server"):
		return
	var cam = Game.camera
	if cam == null or not is_instance_valid(cam):
		return
	_v4_cam_prev_manual = bool(cam.is_manual)
	_v4_cam_prev_zoom = cam.zoom
	_v4_cam_prev_pos = cam.global_position
	_v4_cam_prev_manual_pos = cam.manual_target_position
	_v4_cam_prev_manual_zoom = cam.manual_target_zoom
	_v4_cam_prev_process_input = cam.is_processing_input()
	_v4_cam_prev_parent = cam.get_parent()
	_v4_cam_prev_unit = cam.unit
	_v4_cam_prev_first_person = GameCanvs.FirstPerson
	_v4_cam_active = true
	# load_defalut_level() builds a fresh BaseMap2/Camera while the old
	# BaseMap/Camera can still be the viewport's active camera. Make our map's
	# camera current first, otherwise the old camera keeps framing the scene.
	_v4_cam_prev_current = get_viewport().get_camera_2d()
	cam.is_manual = true
	if cam.get_parent() != Game.map:
		cam.reparent(Game.map, true)
	cam.set_process(true)
	# The tutorial consumes all gameplay input itself; disable free-camera hotkeys.
	cam.set_process_input(false)
	cam.make_current()
	var t := _v4_camera_target()
	# Camera2D manual mode lerps its LOCAL position; map node may be offset.
	var local_pos: Vector2 = t["pos"] - (cam.get_parent() as Node2D).global_position
	cam.manual_target_position = local_pos
	cam.manual_target_zoom = t["zoom"]
	cam.global_position = t["pos"]
	cam.zoom = t["zoom"]
	print("[BetterTutorial] CAMERA manual pos=", t["pos"], " zoom=", t["zoom"], " viewport=", get_viewport().get_visible_rect().size)


func _v4_camera_end() -> void:
	if not _v4_cam_active:
		return
	_v4_cam_active = false
	var cam = Game.camera
	if cam == null or not is_instance_valid(cam):
		return
	cam.is_manual = _v4_cam_prev_manual
	cam.manual_target_position = _v4_cam_prev_manual_pos
	cam.manual_target_zoom = _v4_cam_prev_manual_zoom
	cam.zoom = _v4_cam_prev_zoom
	if is_instance_valid(Game.map) and cam.get_parent() != Game.map and _v4_cam_prev_parent == Game.map:
		cam.reparent(Game.map, true)
	cam.global_position = _v4_cam_prev_pos
	cam.set_process_input(_v4_cam_prev_process_input)
	if not cam.is_manual:
		# If the user enabled/kept official lock-view during the tutorial,
		# hand it back to the official camera follow logic on exit.
		if GameCanvs.FirstPerson and is_instance_valid(Game.cur_player):
			cam.unit = Game.cur_player
		elif not GameCanvs.FirstPerson:
			cam.unit = _v4_cam_prev_unit
	cam.reset_smoothing()
	var cur := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cur == cam and is_instance_valid(_v4_cam_prev_current) and _v4_cam_prev_current.is_inside_tree():
		_v4_cam_prev_current.make_current()


# ---------------------------------------------------------------------------
# Slow-motion teaching scaffold (0.4.0): only parry + perfect-block stations.
# Uses the game's own Game.time_scale/Engine.time_scale pipeline (same one
# Game.slowmo uses); physics, ball, charge, animations and windows all slow.
# A slow success never passes the station: it unlocks the 1.0x validation.
# Preference persisted in user://BetterTutorial_slowmo.json; F8 cycles
# 0.5x -> 0.35x -> 1.0x(off) inside an eligible practice phase.
# ---------------------------------------------------------------------------
const V4_SLOW_PATH := "user://BetterTutorial_slowmo.json"
const V4_SLOW_SPEEDS := [0.5, 0.35, 1.0]


func _v4_slow_load() -> void:
	if _v4_slow_pref_loaded:
		return
	_v4_slow_pref_loaded = true
	_v4_slow_pref = 0.5
	if FileAccess.file_exists(V4_SLOW_PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(V4_SLOW_PATH))
		if d is Dictionary:
			var v := float(d.get("speed", 0.5))
			if v >= 0.9:
				_v4_slow_pref = 1.0
			elif v <= 0.4:
				_v4_slow_pref = 0.35
			else:
				_v4_slow_pref = 0.5


func _v4_slow_save() -> void:
	var f := FileAccess.open(V4_SLOW_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"speed": _v4_slow_pref}))
		f.close()


func _v4_slow_set_engine(target: float) -> void:
	_v4_slow_target = target
	if target <= 0.0 or not is_instance_valid(Game):
		return
	if get_tree() != null and get_tree().paused:
		return
	if Game.is_stop:
		return
	Game.time_scale = target
	print("[BetterTutorial] SLOW_ENGINE target=", target, " Game.time_scale=", Game.time_scale, " Engine.time_scale=", Engine.time_scale, " physics_ticks=", Engine.physics_ticks_per_second)


func _v4_slow_refresh_label() -> void:
	if not is_instance_valid(slow_label):
		return
	if not _v4_slow_station_active:
		slow_label.text = ""
		slow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	slow_label.mouse_filter = Control.MOUSE_FILTER_STOP
	var touch: bool = str(_bt_env().get("platform", "pc")) == "mobile"
	var suffix := "点此切换" if touch else "F8 切换"
	var suffix_off := "点此慢动作" if touch else "F8 慢动作"
	if _v4_slow_validation:
		slow_label.text = "正常速度考核 1.0x"
	elif _v4_slow_pref < 0.999:
		slow_label.text = "慢动作 " + str(_v4_slow_pref) + "x ｜ " + suffix
	else:
		slow_label.text = "正常速度 1.0x ｜ " + suffix_off


func _bt_on_slow_gui_input(event: InputEvent) -> void:
	var press := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		press = true
	elif event is InputEventScreenTouch and event.pressed:
		press = true
	if press and _v4_slow_station_active and not _v4_slow_validation:
		_v4_slow_cycle()
		get_viewport().set_input_as_handled()


func _bt_on_quiz_button(answer: int) -> void:
	if _v3_quiz_wait:
		_v3_quiz_answer = answer
		_v3_quiz_wait = false


func _v4_slow_station_begin() -> void:
	_v4_slow_load()
	_v4_slow_station_active = true
	_v4_slow_validation = _v4_slow_pref >= 0.999
	_v4_slow_focus_paused = false
	_v4_slow_set_engine(1.0 if _v4_slow_validation else _v4_slow_pref)
	_v4_slow_refresh_label()


func _v4_slow_to_validation() -> void:
	_v4_slow_validation = true
	_v4_slow_set_engine(1.0)
	_v4_slow_refresh_label()
	if _bt_raw_prompt.find("慢动作：") >= 0:
		_set_prompt(_bt_raw_prompt.replace("慢动作：", "正常速度考核："))


func _v4_slow_cycle() -> void:
	var idx := 0
	for i in V4_SLOW_SPEEDS.size():
		if absf(_v4_slow_pref - float(V4_SLOW_SPEEDS[i])) < 0.01:
			idx = i
	idx = (idx + 1) % V4_SLOW_SPEEDS.size()
	_v4_slow_pref = float(V4_SLOW_SPEEDS[idx])
	_v4_slow_save()
	_v4_slow_set_engine(1.0 if _v4_slow_pref >= 0.999 else _v4_slow_pref)
	_v4_slow_refresh_label()
	_flash(("慢动作 " + str(_v4_slow_pref) + "x") if _v4_slow_pref < 0.999 else "正常速度 1.0x", SOFT, 1.0)


func _v4_slow_station_end() -> void:
	_v4_slow_station_active = false
	_v4_slow_validation = false
	_v4_slow_target = 0.0
	_v4_slow_focus_paused = false
	if is_instance_valid(Game):
		Game.time_scale = 1.0
	_v4_slow_refresh_label()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _v4_slow_station_active and _v4_slow_target > 0.0 and _v4_slow_target < 0.999:
			_v4_slow_focus_paused = true
			_v4_slow_to_validation()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_v4_slow_focus_paused = false


func _process(_delta: float) -> void:
	# Keep slow-motion timing authoritative, unless paused/stopped/focus-lost.
	if _v4_slow_station_active and _v4_slow_target > 0.0 and _v4_slow_target < 0.999 and is_instance_valid(Game):
		if get_tree().paused or Game.is_stop:
			# pause / stop: abandon slow practice and come back at normal speed
			_v4_slow_to_validation()
	if _v4_slow_target > 0.0 and not _v4_slow_focus_paused and is_instance_valid(Game):
		if not get_tree().paused and not Game.is_stop:
			if absf(Game.time_scale - _v4_slow_target) > 0.015:
				Game.time_scale = _v4_slow_target
	# Platform / control-mode changes mid-station re-render the HUD and title.
	var sig_now := str(_bt_env().get("sig", ""))
	if sig_now != _bt_sig:
		_bt_sig = sig_now
		_set_title()
		if is_instance_valid(main_label):
			main_label.text = _bt_render(_bt_raw_prompt)
		if is_instance_valid(meta_label):
			meta_label.text = _bt_render(_bt_raw_meta)
		if is_instance_valid(feedback_label):
			feedback_label.text = _bt_render(_bt_raw_feedback)
		_v4_slow_refresh_label()
	if not _v4_cam_active:
		return
	var cam = Game.camera
	if cam == null or not is_instance_valid(cam):
		return
	if not bool(cam.is_manual):
		cam.is_manual = true
	var t := _v4_camera_target()
	var par = cam.get_parent()
	var local_pos: Vector2 = t["pos"]
	if par is Node2D:
		local_pos = t["pos"] - par.global_position
	cam.manual_target_position = local_pos
	cam.manual_target_zoom = t["zoom"]


# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------

func _build_hud() -> void:
	khud = CanvasLayer.new()
	khud.name = "BetterTutorialHUD"
	khud.layer = 40
	add_child(khud)
	ui_root = Control.new()
	ui_root.name = "Root"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var game_theme = load("res://theme.tres")
	if game_theme is Theme:
		ui_root.theme = game_theme
	khud.add_child(ui_root)
	panel = PanelContainer.new()
	panel.name = "CoachPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -445.0
	panel.offset_right = 445.0
	panel.offset_top = 92.0
	panel.offset_bottom = 92.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_END
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = GOLD
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	panel.add_theme_stylebox_override("panel", sb)
	ui_root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 17)
	title_label.add_theme_color_override("font_color", GOLD)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title_label)
	main_label = Label.new()
	main_label.name = "CoachPrompt"
	main_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	main_label.add_theme_font_size_override("font_size", 22)
	main_label.add_theme_color_override("font_color", Color(0.98, 0.985, 1.0))
	main_label.custom_minimum_size = Vector2(840, 0)
	main_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(main_label)
	meta_label = Label.new()
	meta_label.name = "CoachMeta"
	meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_label.add_theme_font_size_override("font_size", 15)
	meta_label.add_theme_color_override("font_color", SOFT)
	meta_label.custom_minimum_size = Vector2(840, 0)
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(meta_label)
	feedback_label = Label.new()
	feedback_label.name = "CoachFeedback"
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.add_theme_font_size_override("font_size", 19)
	feedback_label.add_theme_color_override("font_color", GOOD)
	feedback_label.custom_minimum_size = Vector2(840, 0)
	feedback_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(feedback_label)
	feedback_label.text = ""
	slow_label = Label.new()
	slow_label.name = "CoachSlow"
	slow_label.add_theme_font_size_override("font_size", 14)
	slow_label.add_theme_color_override("font_color", GOLD)
	slow_label.custom_minimum_size = Vector2(0, 0)
	slow_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	slow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slow_label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slow_label.text = ""
	vb.add_child(slow_label)
	slow_label.gui_input.connect(_bt_on_slow_gui_input)
	if is_instance_valid(panel):
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(vb):
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bt_quiz_row = HBoxContainer.new()
	_bt_quiz_row.name = "CoachQuizRow"
	_bt_quiz_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bt_quiz_row.add_theme_constant_override("separation", 24)
	_bt_quiz_row.visible = false
	vb.add_child(_bt_quiz_row)
	_bt_quiz_yes = Button.new()
	_bt_quiz_yes.name = "CoachQuizYes"
	_bt_quiz_yes.text = "对"
	_bt_quiz_yes.custom_minimum_size = Vector2(150, 46)
	_bt_quiz_yes.pressed.connect(_bt_on_quiz_button.bind(1))
	_bt_quiz_row.add_child(_bt_quiz_yes)
	_bt_quiz_no = Button.new()
	_bt_quiz_no.name = "CoachQuizNo"
	_bt_quiz_no.text = "错"
	_bt_quiz_no.custom_minimum_size = Vector2(150, 46)
	_bt_quiz_no.pressed.connect(_bt_on_quiz_button.bind(2))
	_bt_quiz_row.add_child(_bt_quiz_no)


func _ui_layer_free() -> void:
	if is_instance_valid(khud):
		khud.queue_free()
	khud = null
	ui_root = null
	panel = null
	title_label = null
	main_label = null
	meta_label = null
	feedback_label = null
	slow_label = null
	_bt_quiz_row = null
	_bt_quiz_yes = null
	_bt_quiz_no = null


func _set_title() -> void:
	if is_instance_valid(title_label):
		title_label.text = "三关教学营 ｜ %s %s ｜ %s" % [info.get("no", "?"), info.get("name", ""), _bt_mode_badge()]


func _set_prompt(text: String) -> void:
	_bt_raw_prompt = text
	if is_instance_valid(main_label):
		main_label.text = _bt_render(text)


func _set_meta(text: String) -> void:
	_bt_raw_meta = text
	if is_instance_valid(meta_label):
		meta_label.text = _bt_render(text)


func _flash(msg: String, color: Color = GOOD, dur: float = 1.8) -> void:
	if not is_instance_valid(feedback_label):
		return
	_fb_token += 1
	var token := _fb_token
	_bt_raw_feedback = msg
	feedback_label.add_theme_color_override("font_color", color)
	feedback_label.text = _bt_render(msg)
	await _sleep(dur)
	if token == _fb_token and is_instance_valid(feedback_label):
		_bt_raw_feedback = ""
		feedback_label.text = ""


func _clear_feedback() -> void:
	_fb_token += 1
	if is_instance_valid(feedback_label):
		_bt_raw_feedback = ""
		feedback_label.text = ""


func _hide_hud() -> void:
	if is_instance_valid(khud):
		khud.visible = false


func _task_meta(label: String = "", extra: String = "") -> void:
	var s := "进度 %d/%d" % [mini(_task_done + 1, maxi(_task_total, 1)), maxi(_task_total, 1)]
	if not label.is_empty():
		s += " ｜ " + label
	if not extra.is_empty():
		s += " ｜ " + extra
	_set_meta(s)


func _task_passed(label: String = "") -> void:
	_task_done += 1
	if not label.is_empty():
		await _flash("✓ " + label, GOOD, 1.25)
	else:
		await _sleep(0.25)


# ---------------------------------------------------------------------------
# session setup / cleanup
# ---------------------------------------------------------------------------

func _prepare_session() -> void:
	_flags_saved = true
	_bt_apply_tutorial_match_settings()
	_prev_skip = Game.skip_fall_delay
	_prev_score_change = RoundManager.can_score_change
	_prev_can_add_1 = Game.teams[1].can_add_score
	_prev_can_add_2 = Game.teams[2].can_add_score
	Game.time_scale = 1
	Game.skip_fall_delay = true
	RoundManager.can_score_change = false
	Game.teams[1].can_add_score = false
	Game.teams[2].can_add_score = false
	# Release the old score icon binding before replacing the trial roster.
	Game.cur_player = null
	await LevelManager.load_defalut_level()
	if not is_inside_tree():
		return
	own = []
	enemy = []
	for p in Game.teams[1].players:
		own.append(p)
	for p in Game.teams[2].players:
		enemy.append(p)
		if p is Player:
			p.action_node.ai_enabled = false
			p.state = Player.State.AI
			p.visible = false
			p.set_physics_process(false)
			p.global_position = Vector2(3600.0 + enemy.size() * 140.0, -300.0)
	own.sort_custom(func(a, b): return a.index < b.index)
	for p in own:
		if p is Player:
			p.action_node.ai_enabled = false
			p.visible = true
			p.set_physics_process(true)
			if p.index == 1:
				pass
	ball = RoundManager.ball
	if ball != null and not ball.on_ball_falled.is_connected(_on_ball_falled):
		ball.on_ball_falled.connect(_on_ball_falled)
	if ball != null and not ball.colled.is_connected(_on_ball_collided):
		ball.colled.connect(_on_ball_collided)
	for p in own:
		_bind_player(p)
		if p is Player:
			p.global_position = Vector2(-420.0 - p.index * 120.0, -20.0)
			p.velocity = Vector2.ZERO
			p.move_dir = 0
			p.action_node.ai_enabled = false
	RoundManager.static_team = null
	_ball_stash()


func _restore_flags() -> void:
	if not _flags_saved or _flags_restored:
		return
	_flags_restored = true
	_bt_restore_match_settings()
	if is_instance_valid(Game):
		Game.skip_fall_delay = _prev_skip
		Game.time_scale = 1.0
	_v4_slow_target = 0.0
	_v4_slow_station_active = false
	_v4_slow_validation = false
	_v4_slow_focus_paused = false
	if is_instance_valid(RoundManager):
		RoundManager.can_score_change = _prev_score_change
		RoundManager.static_team = null
		if is_instance_valid(RoundManager.ball):
			RoundManager.ball.stop = false
			RoundManager.ball.clear_force()
	if is_instance_valid(Game) and Game.teams.has(1):
		Game.teams[1].can_add_score = _prev_can_add_1
	if is_instance_valid(Game) and Game.teams.has(2):
		Game.teams[2].can_add_score = _prev_can_add_2


# 0.73.0 MatchSettings / back-row rules: teaching stations use fixed court/net/
# ball geometry and front-row attack/block poses. Temporarily force the
# official default match settings while a BetterTutorial station is running,
# then restore the player's own settings on finish/leave (no user config edit).
func _bt_apply_tutorial_match_settings() -> void:
	if not is_instance_valid(Game) or not Game.has_method("get_match_settings_data") or not Game.has_method("apply_match_settings"):
		return
	_bt_saved_match_settings = Game.get_match_settings_data()
	_bt_match_settings_touched = false
	var defaults := {
		"court_size_factor": 1.0,
		"net_height_factor": 1.0,
		"ball_size_factor": 1.0,
		"match_count": 0,
		"regular_set_score": 25,
		"final_set_score": 15,
		"serve_rotation": false,
		"back_row_count": 0,
		"back_row_line_percent": 0,
	}
	# 0.73.2 added no_parry_zone_percent; 0.73.1 rejects unknown keys, so add it
	# only when the running MatchSettings exposes that key (saved dict or current).
	var supports_no_parry: bool = _bt_saved_match_settings.has("no_parry_zone_percent") or Game.get_match_settings_data().has("no_parry_zone_percent")
	if supports_no_parry:
		defaults["no_parry_zone_percent"] = 0
	var res = Game.apply_match_settings(defaults)
	if (res is Dictionary and bool(res.get("succeed", false))) or res == null or not (res is Dictionary):
		_bt_match_settings_touched = true
	if Game.has_method("apply_match_settings_to_map"):
		Game.apply_match_settings_to_map()
	print("[BetterTutorial] MATCH_SETTINGS tutorial_defaults=", Game.get_match_settings_data(), " back_row_saved=", int(_bt_saved_match_settings.get("back_row_count", 0)), " no_parry_supported=", supports_no_parry, " no_parry_saved=", _bt_saved_match_settings.get("no_parry_zone_percent", "<absent>"))


func _bt_restore_match_settings() -> void:
	if not _bt_match_settings_touched or _bt_saved_match_settings.is_empty():
		return
	_bt_match_settings_touched = false
	if not is_instance_valid(Game) or not Game.has_method("apply_match_settings"):
		return
	var res = Game.apply_match_settings(_bt_saved_match_settings)
	if is_instance_valid(Game.map) and Game.has_method("apply_match_settings_to_map"):
		Game.apply_match_settings_to_map()
	print("[BetterTutorial] MATCH_SETTINGS restored=", Game.get_match_settings_data(), " back_row_saved=", int(_bt_saved_match_settings.get("back_row_count", 0)), " no_parry_saved=", _bt_saved_match_settings.get("no_parry_zone_percent", "<absent>"), " res=", res)


func _bind_player(p: Player) -> void:
	if not p.on_player_dig.is_connected(_on_dig):
		p.on_player_dig.connect(_on_dig.bind(p))
	if not p.on_player_atk.is_connected(_on_atk):
		p.on_player_atk.connect(_on_atk.bind(p))
	if not p.on_player_jump.is_connected(_on_jump):
		p.on_player_jump.connect(_on_jump.bind(p))
	if not p.on_player_dash.is_connected(_on_dash):
		p.on_player_dash.connect(_on_dash.bind(p))
	if not p.on_player_defend.is_connected(_on_defend):
		p.on_player_defend.connect(_on_defend.bind(p))
	if not p.on_perfect_block_window.is_connected(_on_pb_window):
		p.on_perfect_block_window.connect(_on_pb_window.bind(p))
	if not p.on_perfect_block_result.is_connected(_on_pb_result):
		p.on_perfect_block_result.connect(_on_pb_result.bind(p))


func _clear_events() -> void:
	for k in events.keys():
		events[k].clear()
	fall_history.clear()
	coll_log.clear()
	_release_on_dig = false
	_release_on_atk = false


func _on_ball_collided(collider) -> void:
	coll_log.append(collider)


func _on_dig(type: Player.DigType, is_cancel: bool, angle: Vector2, length: float, p: Player) -> void:
	print("[BetterTutorial] EV dig type=", int(type), " p=", p.player_name, " py=", int(p.global_position.y))
	events["dig"].append({"p": p, "type": int(type), "is_cancel": is_cancel, "angle": angle, "length": length, "py": p.global_position.y})
	if _release_on_dig and is_instance_valid(ball):
		ball.stop = false


func _on_atk(type: Player.AtkType, is_custom: bool, angle: Vector2, length: float, p: Player) -> void:
	print("[BetterTutorial] EV atk type=", int(type), " p=", p.player_name, " value=", int(p.cur_atk_value))
	events["atk"].append({"p": p, "type": int(type), "is_custom": is_custom, "angle": angle, "length": length, "value": int(p.cur_atk_value)})
	if _release_on_atk and is_instance_valid(ball):
		ball.stop = false
		ball.set_physics_process(true)


func _on_jump(value: float, p: Player) -> void:
	events["jump"].append({"p": p, "value": value})


func _on_dash(dir: Vector2, p: Player) -> void:
	events["dash"].append({"p": p, "dir": dir})


func _on_defend(value: bool, p: Player) -> void:
	events["defend"].append({"p": p, "value": value})


func _on_pb_window(active: bool, p: Player) -> void:
	print("[BetterTutorial] EV pb_window=", active, " p=", p.player_name, " pf=", Engine.get_physics_frames(), " t_ms=", Time.get_ticks_msec(), " Engine.ts=", Engine.time_scale)
	events["window"].append({"p": p, "active": active})


func _on_pb_result(success: bool, p: Player) -> void:
	print("[BetterTutorial] EV pb_result=", success, " p=", p.player_name, " pf=", Engine.get_physics_frames(), " t_ms=", Time.get_ticks_msec(), " Engine.ts=", Engine.time_scale)
	events["result"].append({"p": p, "success": success})


func _on_ball_falled(team: Team) -> void:
	var x := 0.0
	if is_instance_valid(ball):
		x = ball.global_position.x
	fall_history.append({"x": x, "team": team.id if team != null else 0})


func _sleep(sec: float) -> void:
	await get_tree().create_timer(maxf(sec, 0.01), true, false, true).timeout


func _frames(n: int) -> void:
	for i in n:
		if not is_inside_tree():
			return
		await get_tree().process_frame


func _alive() -> bool:
	return is_inside_tree() and not _done


# ---------------------------------------------------------------------------
# player / ball helpers
# ---------------------------------------------------------------------------

func _stop_timer(p: Player, name: String) -> void:
	var t = p.get_node_or_null(NodePath(name))
	if t != null and t is Timer:
		t.stop()


func _soft_reset(p: Player) -> void:
	if not is_instance_valid(p):
		return
	p.velocity = Vector2.ZERO
	p.move_dir = 0
	p.is_hit = false
	p.is_dig_cd = false
	p.is_atk_cd = false
	p.is_cancel = false
	p.can_dash = true
	p.jump_cd = true
	p.st_value = 1.0
	p.is_knocked_back = false
	if p.has_method("cancel_jump"):
		p.cancel_jump()
	p.jump_bar.visible = false
	p.jump_bar.value = 0.0
	if p.atk_area != null:
		p.atk_area.range = p.atk_area.max_range
	_stop_timer(p, "%DigCd")
	_stop_timer(p, "%JumpCD")
	_stop_timer(p, "%DashCD")
	_stop_timer(p, "%AtkCd")


func _activate(p: Player) -> void:
	if not is_instance_valid(p):
		return
	if _active != null and is_instance_valid(_active) and _active != p:
		_active.move_dir = 0
		_active.state = Player.State.AI
		_active.action_node.ai_enabled = false
	_active = p
	p.action_node.ai_enabled = false
	Game.cur_player = p
	p.state = Player.State.Player
	p.action_node.ai_enabled = false


func _park(p: Player, x: float = -5000.0) -> void:
	if not is_instance_valid(p):
		return
	p.action_node.ai_enabled = false
	p.visible = false
	p.global_position = Vector2(x, -300.0)
	p.velocity = Vector2.ZERO
	p.move_dir = 0


func _bench_except(active: Player) -> void:
	var i := 0
	for p in own:
		if p == active:
			continue
		_park(p, -5200.0 - i * 160.0)
		i += 1


func _place(p: Player, x: float, y: float = -20.0, visible: bool = true, defending: bool = false) -> void:
	if not is_instance_valid(p):
		return
	_soft_reset(p)
	p.action_node.ai_enabled = false
	p.visible = visible
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	p.move_dir = 0
	p.is_defend = defending
	# Tutorial rig teleports players after parking them far outside the court;
	# Area2D overlap flags can lag behind a teleport. Every x used here is a
	# valid in-court teaching position, so arm the native dig/attack flag.
	if visible and x > -1000.0 and x < 1000.0:
		p.is_in_atk_area = true


func _park_enemies() -> void:
	for i in enemy.size():
		var e: Player = enemy[i]
		if not is_instance_valid(e):
			continue
		e.visible = false
		e.state = Player.State.AI
		e.global_position = Vector2(3800.0 + i * 160.0, -300.0)
		e.velocity = Vector2.ZERO


func _single_active(index: int, x: float, visible: bool = true, defending: bool = false) -> Player:
	_park_enemies()
	_ball_stash()
	_clear_feedback()
	var p: Player = own[index]
	_bench_except(p)
	_place(p, x, -20.0, visible, defending)
	_activate(p)
	_clear_events()
	return p


func _ball_stash() -> void:
	if not is_instance_valid(ball):
		ball = RoundManager.ball
	if not is_instance_valid(ball):
		return
	ball.stop = true
	ball.set_physics_process(true)
	ball.disable = true
	ball.velocity = Vector2.ZERO
	ball.clear_force()
	ball.is_service = false
	ball.is_service_over = true
	ball.is_falled = false
	ball.clear_perfect_block_dig_lock()
	ball.global_position = Vector2(-4800.0, -340.0)
	ball.update_target_pos()


func _hold_ball(pos: Vector2, hit_times: int = 0, belonging_team: Team = null, shooter: Player = null) -> void:
	if not is_instance_valid(ball):
		ball = RoundManager.ball
	ball.stop = true
	ball.set_physics_process(true)
	ball.disable = false
	ball.velocity = Vector2.ZERO
	ball.clear_force()
	ball.is_service = false
	ball.is_service_over = true
	ball.is_falled = false
	ball.clear_perfect_block_dig_lock()
	ball.global_position = pos
	ball.atker = null
	ball.last_shooter = null
	ball.last_blocker = null
	ball.last_block_speed = 0.0
	var bteam: Team = belonging_team if belonging_team != null else Game.teams[1]
	if ball.belonging != bteam:
		ball.belonging = bteam
	ball.hit_times = hit_times
	ball.shooter = shooter
	ball.update_target_pos()


func _launch_ball(pos: Vector2, vel: Vector2, hit_times: int = 0, belonging_team: Team = null, shooter: Player = null) -> void:
	if not is_instance_valid(ball):
		ball = RoundManager.ball
	ball.stop = false
	ball.set_physics_process(true)
	ball.disable = false
	ball.clear_force()
	ball.is_service = false
	ball.is_service_over = true
	ball.is_falled = false
	ball.clear_perfect_block_dig_lock()
	ball.global_position = pos
	ball.velocity = vel
	ball.atker = null
	ball.last_shooter = null
	ball.last_blocker = null
	ball.last_block_speed = 0.0
	var bteam: Team = belonging_team if belonging_team != null else Game.teams[1]
	if ball.belonging != bteam:
		ball.belonging = bteam
	ball.hit_times = hit_times
	ball.shooter = shooter
	ball.update_target_pos()


func _wait_attack_ready(p: Player, max_frames: int = 90) -> void:
	var n := 0
	while is_instance_valid(p) and p.animation_player != null and p.animation_player.is_playing() and n < max_frames:
		n += 1
		await get_tree().process_frame


func _hint_after(warned: Array, key: String, frames: int, threshold: int, text: String, color: Color = WARN) -> void:
	if not warned.has(key) and frames >= threshold:
		warned.append(key)
		_flash(text, color, 2.4)


# ---------------------------------------------------------------------------
# shared finishing
# ---------------------------------------------------------------------------

func _finish(passed: bool, summary: String = "") -> void:
	if _done:
		return
	_done = true
	_hide_hud()
	_restore_flags()
	if passed:
		print("[BetterTutorial] COMPLETE level=", level_id)
		await _sleep(0.05)
		LevelManager.game_over(true, 1)
	else:
		print("[BetterTutorial] LEAVE level=", level_id, " (no reward)")
		Game.back_title()


# ---------------------------------------------------------------------------
# 22 基础操作
# ---------------------------------------------------------------------------

func _run_basic_ops() -> void:
	_task_total = 4
	_task_done = 0
	_set_prompt("欢迎来到基础操作训练。先热身，再把球发过网。")
	_task_meta("热身")
	await _sleep(1.6)
	if not _alive():
		return

	# 1) move left/right + dash
	var p := _single_active(0, -430.0)
	_task_meta("移动：先左后右走一步")
	_set_prompt("按 A / D 左右移动：先往左走一点，再往右走一点。")
	var start_x := p.global_position.x
	var went_left := false
	var went_right := false
	var f := 0
	var warned: Array = []
	while _alive():
		var dx := p.global_position.x - start_x
		if dx < -45.0:
			went_left = true
		if dx > 45.0:
			went_right = true
		if went_left and went_right:
			break
		f += 1
		_hint_after(warned, "move_far", f, 420, "按住 A 或 D 久一点；先往左，再往右。", SOFT)
		await get_tree().process_frame
	if not _alive():
		return
	await _flash("✓ 左右都走动了", GOOD, 1.1)
	_task_done += 1

	_clear_events()
	_task_meta("移动：按住方向 + Shift 冲刺")
	_set_prompt("冲刺：按住 A 或 D 的方向键，再按一下 Shift。")
	f = 0
	warned = []
	while _alive() and events["dash"].is_empty():
		f += 1
		_hint_after(warned, "dash", f, 360, "先按住方向键，再按 Shift；只按 Shift 不会动。", SOFT)
		await get_tree().process_frame
	if not _alive():
		return
	await _flash("✓ 冲刺成功", GOOD, 1.1)
	_task_done += 1

	# 2) charged jump
	_place(p, -430.0)
	_activate(p)
	_clear_events()
	_task_meta("蓄力跳：按住空格蓄力再松手")
	_set_prompt("按住空格蓄力，蓄到八成就松手起跳；跳得越高越好。")
	f = 0
	warned = []
	var jumped := false
	while _alive() and not jumped:
		for e in events["jump"]:
			if e["value"] >= 0.75:
				jumped = true
		if jumped:
			break
		f += 1
		_hint_after(warned, "jump_tap", f, 240, "蓄力不够：按住空格久一点，看到蓄力条涨到八成再松手。", WARN)
		await get_tree().process_frame
	if not _alive():
		return
	await _flash("✓ 蓄力跳成功", GOOD, 1.1)
	_task_done += 1
	await _sleep(0.8)

	# 3) real serve until one valid serve lands in the opponent court
	_task_meta("发球：K 抛球 → 蓄力跳 → J 击球过网")
	_set_prompt("发球三连：按 K 抛球 → 原地按住空格蓄满，松手起跳 → 跳起后按住 D 追上球，再按 J（或 U）打过网，落进右边场地。")
	var attempt := 0
	var valid := 0
	while _alive() and valid < 1:
		attempt += 1
		_clear_events()
		_setup_real_serve(p)
		if attempt > 1:
			_set_meta("进度 4/4 ｜ 发球 ｜ 第 %d 次尝试：K 抛球 → 原地蓄力跳 → 按 D 追球 → J" % attempt)
		else:
			_set_meta("进度 4/4 ｜ 发球 ｜ K 抛球 → 原地蓄力跳 → 按住 D 追球 → J")
		var frames := 0
		var whiff_warned := false
		while _alive() and fall_history.is_empty() and frames < 60 * 18:
			frames += 1
			if not whiff_warned and frames > 260 and events["atk"].is_empty() and events["jump"].is_empty():
				whiff_warned = true
				_flash("先按 K 把球抛起来；原地按住空格蓄满，松手起跳后按住 D 追球，再按 J。", WARN, 3.2)
			await get_tree().process_frame
		if not _alive():
			return
		if fall_history.is_empty():
			_flash("这一球还没发出去。再来：先 K 抛球，再蓄力跳，按 J。", WARN, 2.2)
			continue
		var fx: float = float(fall_history[0]["x"])
		var good_serve := fx > 0.0 and fx <= 900.0
		if good_serve:
			valid += 1
			await _flash("✓ 好发球！球落进了对方场地（x=%.0f）" % fx, GOOD, 1.8)
			break
		else:
			await _flash("发球失误：下网/出界/落在左边（x=%.0f）。别急，调整蓄力和击球时机再来一球。" % fx, WARN, 2.6)
			await _sleep(0.35)
	if not _alive():
		return
	await _task_passed("基础操作完成：移动、冲刺、蓄力跳、发球")
	await _sleep(0.7)
	await _finish(true)


func _setup_real_serve(p: Player) -> void:
	_park_enemies()
	_bench_others_disabled_for_serve(p)
	RoundManager.servicer = p
	if is_instance_valid(ball):
		ball.fall_time = 0
		ball.stop = false
		ball.disable = true
	_park_enemies()
	_activate(p)
	_soft_reset(p)
	fall_history.clear()


func _bench_others_disabled_for_serve(active: Player) -> void:
	for q in own:
		if q == active:
			continue
		q.action_node.ai_enabled = false


# ---------------------------------------------------------------------------
# 23 基础技巧：分段喂球式三拍接力（K -> K -> J）
# ---------------------------------------------------------------------------

func _show_own_positions(p0: Player, p1: Player, p2: Player) -> void:
	for p in own:
		p.visible = true
		p.action_node.ai_enabled = false
	_place(p0, -540.0)
	_place(p1, -360.0)
	_place(p2, -220.0)


func _run_basic_skills() -> void:
	_task_total = 3
	_task_done = 0
	_park_enemies()
	_ball_stash()
	var p0: Player = own[0]
	var p1: Player = own[1]
	var p2: Player = own[2]
	_show_own_positions(p0, p1, p2)
	_set_prompt("基础技巧·三拍接力：这关是一段一段喂球的接力练习，你依次扮演接发、二传、攻手。")
	_set_meta("进度 0/3 ｜ 准备三拍")
	await _sleep(1.3)
	if not _alive():
		return

	# ---- 第一拍：接发垫高 K ----
	_task_meta("第 1 拍｜接发垫高")
	_set_prompt("第一拍：队友的发球到你面前了。按 K 把球垫高——先别管打多远。")
	var done := false
	while _alive() and not done:
		_show_own_positions(p0, p1, p2)
		_soft_reset(p0)
		_clear_events()
		_activate(p0)
		await _frames(3)
		_hold_ball(p0.global_position + Vector2(30.0, -55.0), 0, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 1200:
			if not events["dig"].is_empty():
				var e = events["dig"][0]
				if e["p"] == p0 and int(e["type"]) == 0:
					done = true
					ball.stop = false
				else:
					await _flash("第一拍要按 K（高传/垫球键），把球高高垫起来。", WARN, 1.8)
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return
		if not done:
			await _sleep(0.25)
	await _flash("第 1 拍 ✓ 接起来了！", GOOD, 1.25)
	_task_done = 1
	await _sleep(0.35)

	# ---- 第二拍：二传高传 K ----
	_task_meta("第 2 拍｜高传送到攻手区")
	_set_prompt("第二拍：现在你是二传。按 K 把球高高送到攻手头顶，别自己扣。")
	done = false
	while _alive() and not done:
		_show_own_positions(p0, p1, p2)
		_soft_reset(p1)
		_clear_events()
		_activate(p1)
		await _frames(3)
		_hold_ball(p1.global_position + Vector2(30.0, -55.0), 1, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 1200:
			if not events["dig"].is_empty():
				var e = events["dig"][0]
				if e["p"] == p1 and int(e["type"]) == 0:
					done = true
					ball.stop = false
				else:
					await _flash("第二拍还是按 K 高传；把球送到攻手区，不是吊球。", WARN, 1.8)
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return
		if not done:
			await _sleep(0.25)
	await _flash("第 2 拍 ✓ 送到位了！", GOOD, 1.25)
	_task_done = 2
	await _sleep(0.35)

	# ---- 第三拍：平扣 J ----
	_task_meta("第 3 拍｜看准高点用 J 平扣")
	_set_prompt("第三拍：现在你是攻手。按住空格蓄力，松手起跳；人在空中、球到高点时按 J 平扣。这一关只练 J，U 留给控点关。")
	done = false
	while _alive() and not done:
		_show_own_positions(p0, p1, p2)
		await _wait_attack_ready(p2)
		_soft_reset(p2)
		_clear_events()
		_activate(p2)
		await _frames(3)
		_hold_ball(p2.global_position + Vector2(0.0, -230.0), 2, Game.teams[1])
		_release_on_atk = true
		var f := 0
		while _alive() and f < 720:
			if not events["atk"].is_empty():
				var e = events["atk"][0]
				if e["p"] == p2 and int(e["type"]) == 1:
					done = true
					ball.stop = false
				elif e["p"] == p2 and int(e["type"]) == 2:
					await _flash("这一拍练 J 平扣；U 钉地板留到控点关。再按 J 试试。", WARN, 2.0)
				break
			if not events["dig"].is_empty():
				await _flash("第三拍是扣球：按 J，不是 K 垫球。", WARN, 1.9)
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return
		if not done:
			await _wait_attack_ready(p2)
			await _sleep(0.25)
	await _flash("三拍成串！接 → 传 → 扣，你打出来了。", GOOD, 2.0)
	_task_done = 3
	await _sleep(0.5)
	await _finish(true)


# ---------------------------------------------------------------------------
# 24 进阶·控点：J 平扣打深 / U 钉地板压前（真实攻球动画 + 真实落点）
# ---------------------------------------------------------------------------

func _attack_attempt(p: Player, x: float, above: float = 230.0, max_wait_attack: int = 720, ball_dx: float = 0.0) -> Dictionary:
	var res := {"ok": false, "kind": "idle", "type": -1, "x": 0.0, "value": 0, "is_custom": false}
	if not _alive():
		return res
	await _wait_attack_ready(p)
	_park_enemies()
	_bench_except(p)
	_soft_reset(p)
	_place(p, x, -20.0, true, false)
	_activate(p)
	await _frames(4)
	_clear_events()
	_hold_ball(Vector2(x + ball_dx, p.global_position.y - above), 2, Game.teams[1])
	_release_on_atk = true
	var f := 0
	while _alive() and f < max_wait_attack and events["atk"].is_empty() and events["dig"].is_empty():
		f += 1
		await get_tree().process_frame
	if not _alive():
		return res
	if not events["dig"].is_empty():
		res["kind"] = "dig"
		res["type"] = int(events["dig"][0]["type"])
		return res
	if events["atk"].is_empty():
		res["kind"] = "timeout"
		return res
	var a = events["atk"][0]
	res["kind"] = "atk"
	res["type"] = int(a["type"])
	res["value"] = int(a["value"])
	res["is_custom"] = bool(a.get("is_custom", false))
	var g := 0
	while _alive() and g < 480 and fall_history.is_empty():
		g += 1
		await get_tree().process_frame
	if not _alive():
		return res
	if fall_history.is_empty():
		res["kind"] = "no_land"
		return res
	res["x"] = float(fall_history[0]["x"])
	res["ok"] = true
	print("[BetterTutorial] SHOT type=", int(res["type"]), " x=", int(round(float(res["x"]))), " value=", int(res["value"]))
	return res


func _run_control() -> void:
	_task_total = 2
	_task_done = 0
	_park_enemies()
	_ball_stash()
	var p: Player = own[2]
	_bench_except(p)
	_place(p, -250.0)
	_activate(p)
	_set_prompt("控点训练：同一颗高球，用 J 打深、用 U 压前。先练 J 平扣。")
	_task_meta("扣球 A｜高点 J 打深区")
	_set_prompt("按住空格蓄力，松手起跳；球在空中高点时按 J 平扣，把球打向对方深区（右侧远端）。")
	await _sleep(1.0)
	var attempts := 0
	# ---- J deep ----
	var done := false
	while _alive() and not done:
		attempts += 1
		await _wait_attack_ready(p)
		var r: Dictionary = await _attack_attempt(p, -250.0, 230.0)
		if not _alive():
			return
		if r["kind"] == "dig":
			await _flash("先按 J 平扣，不是 K/I/L/O 垫球。再来一球。", WARN, 1.9)
			await _sleep(0.3)
			continue
		if not r["ok"]:
			await _flash("还没打出去。球在头顶上方，按 J 平扣。", WARN, 1.9)
			await _sleep(0.3)
			continue
		var land_x: float = float(r["x"])
		if int(r["type"]) == 1 and land_x >= 450.0 and land_x <= 900.0:
			done = true
			await _flash("✓ 好深球！J 平扣落点 x=%.0f（深区）。" % land_x, GOOD, 1.9)
		elif int(r["type"]) != 1:
			await _flash("这次不是 J 平扣。想打深区，先按 J；U 留给下一球压前。", WARN, 2.1)
		elif land_x > 900.0:
			await _flash("出界了（x=%.0f）。等球在头顶偏前的高点按 J，收一点力。" % land_x, WARN, 2.1)
		elif land_x > 0.0:
			await _flash("落点 x=%.0f 还不够深（目标 ≥450）。等球更高、更靠前时按 J 往深处送。" % land_x, WARN, 2.3)
		else:
			await _flash("没过网或落在本方（x=%.0f）。等球升到网前高点再按 J。" % land_x, WARN, 2.1)
		if not done:
			await _wait_attack_ready(p)
			await _sleep(0.35)
	_task_done = 1
	await _sleep(0.5)
	if not _alive():
		return
	# ---- U short ----
	_task_meta("扣球 B｜高点 U 钉地板压前")
	_set_prompt("同样先蓄力起跳；球在空中高点时按 U 钉地板，把球压向对方近网/中前区（落点小于 600，比 J 更深更靠前）。")
	done = false
	attempts = 0
	while _alive() and not done:
		attempts += 1
		await _wait_attack_ready(p)
		var r: Dictionary = await _attack_attempt(p, -100.0, 250.0, 720, 70.0)
		if not _alive():
			return
		if r["kind"] == "dig":
			await _flash("这球要用攻球键：高点按 U 钉地板，不是 K/I/L/O。", WARN, 1.9)
			await _sleep(0.3)
			continue
		if not r["ok"]:
			await _flash("还没打出去。球在头顶上方，按 U 钉地板。", WARN, 1.9)
			await _sleep(0.3)
			continue
		var land_x: float = float(r["x"])
		if int(r["type"]) == 2 and land_x > 0.0 and land_x < 600.0:
			done = true
			await _flash("✓ 压前成功！U 钉地板落点 x=%.0f（比 J 更浅，压进前中区）。" % land_x, GOOD, 1.9)
		elif int(r["type"]) != 2:
			await _flash("这次不是 U。想压前，高点按 U 钉地板；J 会打得更深。", WARN, 2.1)
		elif land_x > 900.0:
			await _flash("出界了（x=%.0f）。等球升到高点再按 U，让它陡一点落下。" % land_x, WARN, 2.1)
		elif land_x > 0.0:
			await _flash("落点 x=%.0f 还是偏深（目标 <600）。等球更高、更靠近网口时按 U。" % land_x, WARN, 2.3)
		else:
			await _flash("没过网（x=%.0f）。等球高过网顶，按 U 往下钉。" % land_x, WARN, 2.0)
		if not done:
			await _wait_attack_ready(p)
			await _sleep(0.35)
	_task_done = 2
	await _flash("控点完成：J 打深，U 压前。可以再去发球/扣球训练里练手感。", GOOD, 2.0)
	await _sleep(0.6)
	await _finish(true)


# ---------------------------------------------------------------------------
# 25 进阶·应变：K 高传 / O 吊球 / J 高速弹反
# ---------------------------------------------------------------------------

func _second_touch_attempt(p: Player) -> Dictionary:
	var res := {"ok": false, "type": -1, "x": 0.0, "kind": "idle"}
	if not _alive():
		return res
	_park_enemies()
	_bench_except(p)
	_soft_reset(p)
	_place(p, -260.0, -20.0, true, false)
	_activate(p)
	await _frames(4)
	_clear_events()
	_hold_ball(p.global_position + Vector2(30.0, -110.0), 1, Game.teams[1])
	_release_on_dig = true
	var f := 0
	while _alive() and f < 720 and events["dig"].is_empty():
		f += 1
		await get_tree().process_frame
	if not _alive():
		return res
	if events["dig"].is_empty():
		res["kind"] = "timeout"
		return res
	var e = events["dig"][0]
	res["type"] = int(e["type"])
	res["kind"] = "dig"
	if int(e["type"]) == 3:
		var g := 0
		while _alive() and g < 480 and fall_history.is_empty():
			g += 1
			await get_tree().process_frame
		if not _alive():
			return res
		if not fall_history.is_empty():
			res["x"] = float(fall_history[0]["x"])
			res["ok"] = true
		else:
			res["kind"] = "no_land"
	else:
		res["ok"] = true
	return res


func _run_adapt() -> void:
	_task_total = 3
	_task_done = 0
	_park_enemies()
	_ball_stash()
	var setter: Player = own[0]
	var attacker: Player = own[2]
	_bench_except(setter)
	_place(setter, -260.0)
	_activate(setter)
	_set_prompt("应变训练：第二拍既可以传，也可以自己吊；防守时还能用攻球动作弹反重球。先练二传。")
	_set_meta("进度 0/3 ｜ 准备二传二触")
	await _sleep(1.2)
	if not _alive():
		return
	# ---- K high set ----
	_task_meta("二传｜K 高传送到攻手区")
	_set_prompt("队友把球垫起来了，你是二传：按 K 把球高高送到攻手区。")
	var done := false
	while _alive() and not done:
		var r: Dictionary = await _second_touch_attempt(setter)
		if not _alive():
			return
		if r["ok"] and int(r["type"]) == 0:
			done = true
			await _flash("✓ K 高传：球出去了，稳稳送到攻手头顶。", GOOD, 1.7)
		elif r["kind"] == "timeout":
			await _flash("球停在身前，按 K（高传）把它传高。", WARN, 1.8)
			await _sleep(0.2)
		elif int(r["type"]) == 3:
			await _flash("这次按 O 是吊球；这拍练二传，按 K 高传。", WARN, 1.9)
			await _sleep(0.35)
		else:
			await _flash("这拍要按 K 高传。", WARN, 1.8)
			await _sleep(0.3)
	_task_done = 1
	await _sleep(0.5)
	if not _alive():
		return
	# ---- O drop ----
	_task_meta("二触｜O 吊球打空档")
	_set_prompt("这次对手前场空着，别等第三拍了：按 O 吊球，让球弧线刚好过网，落进对方前中场。")
	done = false
	while _alive() and not done:
		var r: Dictionary = await _second_touch_attempt(setter)
		if not _alive():
			return
		if int(r["type"]) == 3:
			if r["ok"]:
				var ox: float = float(r["x"])
				if ox > 0.0 and ox <= 900.0:
					done = true
					await _flash("✓ O 吊球成功！直接过网落对方场地 x=%.0f。" % ox, GOOD, 1.9)
				else:
					await _flash("吊球没过网/出界（x=%.0f）。等球高一点再按 O，别在太低时出手。" % ox, WARN, 2.2)
			else:
				await _flash("吊球没落稳，再等球高一点按 O。", WARN, 1.9)
		elif r["kind"] == "timeout":
			await _flash("球停在身前，按 O（吊球）偷空档。", WARN, 1.8)
			await _sleep(0.2)
		else:
			await _flash("这次是 K 高传；对手前场空着，按 O 直接吊过去。", WARN, 2.0)
			await _sleep(0.3)
		if not done:
			await _sleep(0.35)
	_task_done = 2
	await _sleep(0.5)
	if not _alive():
		return
	# ---- J parry ----
	_task_meta("一触｜高速弹反：用 J 攻球顶回去")
	_set_prompt("现在换你弹反：这是一颗定点高速训练球（速度已超过弹反门槛）。别用 K 垫——按住空格蓄力，松手起跳，在空中高点按 J 攻球动作把它弹起来！")
	await _sleep(0.6)
	var shooter: Player = enemy[0]
	done = false
	var attempts := 0
	while _alive() and not done:
		attempts += 1
		await _wait_attack_ready(attacker)
		_park_enemies()
		_soft_reset(attacker)
		_place(attacker, -360.0, -20.0, true, false)
		_activate(attacker)
		await _frames(4)
		_clear_events()
		# A stationary high-speed training ball for the first teaching prototype:
	# keep the native speed above the parry threshold (0.73.1 >1500, 0.73.2 >2000)
		# the player practices the real jump + J contact; ball drag would otherwise
		# drop a travelling ball below the parry threshold before the novice's strike zone.
		_hold_ball(Vector2(-360.0, -250.0), 1, Game.teams[2], shooter)
		ball.velocity = Vector2(-2400.0, -360.0)
		ball.stop = false
		ball.set_physics_process(false)
		ball.update_target_pos()
		_release_on_atk = true
		print("[BetterTutorial] PARRY_BALL shooter_valid=", is_instance_valid(shooter), " ball_shooter=", (ball.shooter != null), " speed=", int(ball.speed), " frozen=", not ball.is_physics_processing())
		await _flash("高速训练球就位！蓄力跳起来，高点按 J！", GOLD, 0.55)
		var f := 0
		var outcome := "miss"
		while _alive() and f < 150:
			if not events["atk"].is_empty():
				var a = events["atk"][0]
				if a["p"] == attacker and int(a["value"]) == 5000000:
					outcome = "parry"
				else:
					outcome = "normal_atk"
				break
			if not events["dig"].is_empty():
				outcome = "dig"
				break
			if not fall_history.is_empty():
				outcome = "fall"
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return
		if outcome == "parry":
			done = true
			var still_live := not _ball_is_dead()
			await _flash("✓ 高速弹反成功！球被高高弹起，慢动作都出来了。" + ("球还在场上。" if still_live else ""), GOOD, 2.2)
		elif outcome == "dig":
			await _flash("按 K 接重球不算弹反，球也没被顶起来。高速球用 J（攻球动作）顶回去。", WARN, 2.6)
		elif outcome == "normal_atk":
			await _flash("这次只是普通攻球。要在球高速且进身前时按 J，才会触发弹反。", WARN, 2.4)
		elif outcome == "fall":
			await _flash("没打中高速球。按住空格蓄力起跳，在空中高点按 J 用攻球动作碰它。", WARN, 2.4)
		else:
			await _flash("还没碰到高速球：蓄力起跳后，在空中高点按 J。再来一次。", WARN, 2.2)
		if not done:
			await _wait_attack_ready(attacker)
			await _sleep(0.65)
	_task_done = 3
	await _flash("应变完成：能传、能吊、能用 J 弹反重球。", GOOD, 2.0)
	await _sleep(0.6)
	await _finish(true)


func _ball_is_dead() -> bool:
	return is_instance_valid(ball) and (ball.is_falled or ball.global_position.y > -80.0 or absf(ball.global_position.x) > 1200.0)


# ---------------------------------------------------------------------------
# 26 进阶·硬仗：完美拦网（真实窗口/碰撞/惩罚）+ 后场保护 K
# ---------------------------------------------------------------------------

var _pb_mode := "native"   # native / skill_only / jump_only / both / blocked
var _pb_jump_label := "空格"
var _pb_skill_label := "R"


func _action_key_label(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var code: int = int(ev.physical_keycode)
			if code == 0:
				code = int(ev.keycode)
			if code == 0:
				continue
			var s := OS.get_keycode_string(code)
			if s == "Space":
				return "空格"
			if s == "Shift":
				return "Shift"
			if not s.is_empty():
				return s.to_upper() if s.length() == 1 else s
	return ""


func _refresh_perfect_block_hints() -> void:
	# Runtime detection of BetterPerfectBlock's applied settings (never edits them).
	# Native 0.72.10: Jump opens. BPB default: Skill opens, Jump suppressed.
	# BPB with "jump also opens" fallback: both paths work.
	_pb_mode = "native"
	_pb_jump_label = _action_key_label("Jump1")
	if _pb_jump_label.is_empty():
		_pb_jump_label = "空格"
	_pb_skill_label = _action_key_label("Skill1")
	if _pb_skill_label.is_empty():
		_pb_skill_label = "技能键"
	for n in get_tree().get_nodes_in_group("perfect_block_skill_prehook"):
		if n == null or not is_instance_valid(n):
			continue
		if not n.has_method("intercept_skill"):
			continue
		var applied = n.get("_applied")
		var allow_skill = n.get("_skill_triggers")
		var allow_jump = n.get("_allow_jump")
		if applied == null or allow_skill == null or allow_jump == null:
			continue
		if not bool(applied):
			continue
		var can_skill := bool(allow_skill)
		var can_jump := bool(allow_jump)
		if can_skill and not can_jump:
			_pb_mode = "skill_only"
		elif can_jump and not can_skill:
			_pb_mode = "jump_only"
		elif can_skill and can_jump:
			_pb_mode = "both"
		else:
			_pb_mode = "blocked"
		break
	print("[BetterTutorial] perfect-block hints: mode=", _pb_mode, " jump=", _pb_jump_label, " skill=", _pb_skill_label)


func _pb_jump_phrase() -> String:
	return "跳跃键（%s）" % _pb_jump_label


func _pb_skill_phrase() -> String:
	return "技能键 %s" % _pb_skill_label


func _pb_open_phrase() -> String:
	match _pb_mode:
		"skill_only":
			return _pb_skill_phrase()
		"both":
			return "%s 或 %s" % [_pb_jump_phrase(), _pb_skill_phrase()]
		_:
			return _pb_jump_phrase()


func _pb_short_step() -> String:
	match _pb_mode:
		"skill_only":
			return "起跳，空中按%s" % _pb_skill_phrase()
		"both":
			return "起跳，空中按%s或%s" % [_pb_jump_phrase(), _pb_skill_phrase()]
		_:
			return "起跳，空中再按%s" % _pb_jump_phrase()


func _pb_initial_prompt() -> String:
	match _pb_mode:
		"skill_only":
			return "张臂已自动就绪（不用按 S）。你装了完美拦网增强，默认用技能键开窗：按住空格蓄力、松手起跳；人在空中时按%s 开窗（不用改设置），让高球撞上你的拦网手。" % _pb_skill_phrase()
		"both":
			return "张臂已自动就绪（不用按 S）。按住空格蓄力、松手起跳；人在空中时按%s或%s都能开窗，让高球撞上你的拦网手。" % [_pb_jump_phrase(), _pb_skill_phrase()]
		"jump_only":
			return "张臂已自动就绪（不用按 S）。按住空格蓄力、松手起跳；人在空中时再按%s开窗，让高球撞上你的拦网手。" % _pb_jump_phrase()
		_:
			return "张臂姿态已自动就绪（图标亮着，不用按 S）。站到网前：按住空格蓄力、松手起跳；人在空中时再按一次%s开窗，让高球撞上你的拦网手。" % _pb_jump_phrase()


func _run_clutch() -> void:
	_task_total = 2
	_task_done = 0
	_refresh_perfect_block_hints()
	_park_enemies()
	_ball_stash()
	var blocker: Player = own[1]
	var defender: Player = own[2]
	_bench_except(blocker)
	_set_prompt("硬仗训练：先读秒拦网，再练后场保护。每个球之间都会回满体力、复位窗口，放心试。")
	if _pb_mode == "skill_only":
		_set_meta("进度 0/2 ｜ 已检测到完美拦网增强：默认用技能键开窗")
	else:
		_set_meta("进度 0/2 ｜ 准备完美拦网")
	await _sleep(1.3)
	if not _alive():
		return
	if _pb_mode == "blocked":
		# Only happens if the player explicitly disabled BOTH BPB input routes (not the default).
		_task_meta("完美拦网｜开窗输入被 mod 设置关闭")
		_set_prompt("检测到完美拦网增强把“技能键触发”和“跳跃键也可开窗”都关了，本关无法开窗。请到设置→操作恢复其中一项，或暂时停用该 mod，再重新进入本关。")
		return
	# ---- task 1: perfect block ----
	_task_meta("站 1｜完美拦网：" + _pb_short_step())
	_set_prompt(_pb_initial_prompt())
	var done := false
	var attempts := 0
	while _alive() and not done:
		attempts += 1
		_park_enemies()
		_soft_reset(blocker)
		_place(blocker, -70.0, -20.0, true, true)
		await _frames(5)
		if not blocker.is_defend:
			blocker.is_defend = true
		_activate(blocker)
		await _frames(3)
		_clear_events()
		_hold_ball(Vector2(-68.0, -286.0), 0, Game.teams[2], enemy[0])
		# The ball is a fixed training target above the net; real jump/window/collision apply.
		var f := 0
		var window_seen := false
		var empty_flash := false
		while _alive() and f < 900:
			for w in events["window"]:
				if w["p"] == blocker and bool(w["active"]):
					window_seen = true
			for rr in events["result"]:
				if rr["p"] == blocker and bool(rr["success"]):
					done = true
			if done:
				break
			if window_seen and events["result"].is_empty() and not empty_flash and f > 0:
				var still_open := blocker.is_in_perfect_block_window()
				if not still_open:
					empty_flash = true
					await _flash("金环走完了，扣 0.3 体力；别急，下一球回满。等球到手臂前再按一次%s。" % _pb_open_phrase(), WARN, 2.8)
			if not is_instance_valid(blocker) or not blocker.visible:
				break
			# If the ball was knocked away without a perfect result, the rally can no longer succeed.
			if is_instance_valid(ball) and not events["result"].is_empty():
				break
			if is_instance_valid(ball) and (ball.global_position.distance_to(Vector2(-68.0, -286.0)) > 160.0 or fall_history.size() > 0):
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return
		if done:
			await _flash("✓ 完美拦网！球没被击退，体力与拦网姿态回满（金边约 0.5s）。", GOOD, 2.5)
			break
		# explain likely failure
		if events["result"].is_empty() and window_seen:
			await _flash("这球没能完美拦下：下次等球更靠近网口/手臂时，在空中再按一次%s。" % _pb_open_phrase(), WARN, 2.6)
		elif events["result"].is_empty():
			if _pb_mode == "skill_only":
				await _flash("还没开成完美窗口：本关已自动张臂，别再按 S；起跳后人在空中时按%s开窗（跳跃键只负责起跳），环亮时被球撞到才算。" % _pb_skill_phrase(), WARN, 3.2)
			else:
				await _flash("还没开成完美窗口：本关已自动张臂，别再按 S；起跳后人在空中时按%s，环亮时被球撞到才算。" % _pb_open_phrase(), WARN, 3.0)
		else:
			await _flash("这次只碰到普通拦网。试试在空中提前一点点按%s，让 0.25 秒环包住触球。" % _pb_open_phrase(), WARN, 2.8)
		_ball_stash()
		await _sleep(0.55)
		if attempts >= 100:
			break
	if not _alive():
		return
	_task_done = 1
	await _sleep(0.5)
	# ---- task 2: backcourt protection ----
	_task_meta("站 2｜保护补位：走到后场落点，按 K 救球")
	_set_prompt("球还没死！对方把球打向我方后场。按住 A 往左跑到后场，等球到身前按 K 把球垫高。")
	_bench_except(defender)
	done = false
	while _alive() and not done:
		_soft_reset(defender)
		_place(defender, -560.0, -20.0, true, false)
		_activate(defender)
		await _frames(4)
		# Move test: require the player to actually walk into the back court first.
		_set_meta("进度 2/2 ｜ 保护补位：按住 A 走到后场（x<-690）")
		var f := 0
		var walked := false
		while _alive() and f < 900:
			if defender.global_position.x < -695.0:
				walked = true
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return
		if not walked:
			# user did not walk; give an honest nudge and keep listening without spawning impossible timing
			await _flash("还站在前中场！先按住 A 或左方向键，跑到后场 x<-700 附近。", WARN, 2.4)
			continue
		_activate(defender)
		await _frames(2)
		# Guided drop: once in position, the ball is fed into the defender's reach.
		_clear_events()
		_soft_reset(defender)
		_hold_ball(defender.global_position + Vector2(-28.0, -58.0), 0, Game.teams[2], enemy[0])
		_release_on_dig = true
		_set_prompt("到位了！球落到后场——按 K 把球垫起来，救回这一球。")
		_set_meta("进度 2/2 ｜ 保护补位：按 K 救球")
		var g := 0
		while _alive() and g < 720:
			if not events["dig"].is_empty():
				var e = events["dig"][0]
				if e["p"] == defender and int(e["type"]) == 0:
					done = true
				else:
					await _flash("救球按 K（高传/垫球键）把球垫高；不是吊球 O 或攻球 J。", WARN, 2.2)
				break
			g += 1
			await get_tree().process_frame
		if not _alive():
			return
		if not done:
			await _sleep(0.3)
	await _flash("✓ 保护救球成功！记住：短球走过去、长球再冲刺，到点用 K 垫起。", GOOD, 2.3)
	_task_done = 2
	await _sleep(0.5)
	await _finish(true)


# ===========================================================================
# 24 进阶技巧（0.2.0）：一张卡 · 3 章 × 2 站 = 6 站；全部通过才写第 3 关 1★
# 3-1 控点：站1 发球定点 / 站2 扣球两条线
# 3-2 应变：站3 二传与二触（传或吊） / 站4 高速弹反
# 3-3 硬仗：站5 完美拦网（BPB 兼容） / 站6 保护与续航·关键分
# ===========================================================================

const ADV_SERVE_MIN_X := 320.0


func _run_advanced() -> void:
	_task_total = 6
	_task_done = 0
	_refresh_perfect_block_hints()
	_park_enemies()
	_ball_stash()
	_set_prompt("进阶技巧·三章六站：3-1 控点（发球定点→扣球两条线）→ 3-2 应变（二传与二触→高速弹反）→ 3-3 硬仗（完美拦网→保护与关键分）。六站全过才通关，记 1★。")
	_set_meta("进度 0/6 ｜ 3-1 控点章 → 3-2 应变章 → 3-3 硬仗章 ｜ 一张卡，六站全过才通关")
	await _sleep(1.8)
	if not _alive():
		return
	# ---------------- 3-1 控点章 ----------------
	if not await _station_serve_target():
		return
	_task_done = 1
	await _flash("站1 ✓ 发球定点通过（1/6）", GOOD, 1.25)
	await _sleep(0.35)
	if not _alive():
		return
	if not await _station_attack_lines():
		return
	_task_done = 2
	await _flash("第1章「控点」通过！章印 1/3（进度 2/6）", GOOD, 2.0)
	await _sleep(0.65)
	if not _alive():
		return
	# ---------------- 3-2 应变章 ----------------
	if not await _station_set_or_dump():
		return
	_task_done = 3
	await _flash("站3 ✓ 二传与二触通过（3/6）", GOOD, 1.25)
	await _sleep(0.35)
	if not _alive():
		return
	if not await _station_parry():
		return
	_task_done = 4
	await _flash("第2章「应变」通过！章印 2/3（进度 4/6）", GOOD, 2.0)
	await _sleep(0.65)
	if not _alive():
		return
	# ---------------- 3-3 硬仗章 ----------------
	if not await _station_perfect_block():
		return
	_task_done = 5
	await _flash("站5 ✓ 完美拦网通过（5/6）", GOOD, 1.25)
	await _sleep(0.35)
	if not _alive():
		return
	if not await _station_protection_clutch():
		return
	_task_done = 6
	await _flash("第3章「硬仗」通过！三章六站全部通过，第3关通关，记 1★。", GOOD, 2.6)
	await _sleep(0.9)
	await _finish(true)


# ---- 站1：真实发球定点（打到对方深区目标带；不改物理/只重发）----
func _station_serve_target() -> bool:
	_task_meta("3-1 控点章｜站1 发球定点", "目标深区 x≥%.0f" % ADV_SERVE_MIN_X)
	_set_prompt("站1 发球定点：按 K 抛球 → 原地按住空格蓄满，松手起跳 → 起跳后按住 D 追上球，在球还在高点时按 J（或 U）把球打过网，落进对方深区（x≥%.0f）。" % ADV_SERVE_MIN_X)
	await _sleep(0.9)
	var p: Player = own[0]
	var attempts := 0
	while _alive():
		attempts += 1
		_clear_events()
		_setup_real_serve(p)
		if attempts > 1:
			_set_meta("进度 1/6 ｜ 3-1 控点｜站1 发球定点 ｜ 第 %d 次发球：K → 原地蓄力跳 → D 追球 → 高点 J" % attempts)
		var f := 0
		var warned := false
		while _alive() and fall_history.is_empty() and f < 60 * 18:
			f += 1
			if not warned and f > 260 and events["jump"].is_empty():
				warned = true
				await _flash("先按 K 抛球；按住空格蓄满，松手起跳，再按住 D 追球，高点按 J 打进深区。", WARN, 3.0)
			await get_tree().process_frame
		if not _alive():
			return false
		if fall_history.is_empty():
			await _flash("这一球还没发出去。再来：K 抛球 → 原地蓄力跳 → 按住 D 追球 → 高点 J。", WARN, 2.6)
			await _sleep(0.3)
			continue
		var fx: float = float(fall_history[0]["x"])
		print("[BetterTutorial] SERVE_TARGET x=", int(round(fx)), " target_min=", int(ADV_SERVE_MIN_X), " attempt=", attempts)
		if fx >= ADV_SERVE_MIN_X and fx <= 900.0:
			await _flash("✓ 发球定点成功！球落对方深区 x=%.0f。" % fx, GOOD, 1.9)
			return true
		if fx > 900.0:
			await _flash("发球出界（x=%.0f）。收一点力，往场内发。" % fx, WARN, 2.1)
		elif fx > 0.0:
			await _flash("过网了但 x=%.0f 还不够深（目标≥%.0f）。起跳追球，在更高点按 J 往深处压。" % [fx, ADV_SERVE_MIN_X], WARN, 2.5)
		else:
			await _flash("发球下网或落在本方（x=%.0f）。抛球后原地蓄力跳，再追球按 J。" % fx, WARN, 2.2)
		await _sleep(0.35)
	return false


# ---- 站2：扣球两条线（J 打深 ≥450 + U 压前 <600）----
func _station_attack_lines() -> bool:
	var p: Player = own[2]
	_bench_except(p)
	_task_meta("3-1 控点章｜站2 扣球两条线", "A：J 平扣打深区 x≥450")
	_set_prompt("站2 扣球两条线 A：按住空格蓄力起跳，球在空中高点按 J 平扣，把球打进对方深区（x≥450）。")
	await _sleep(0.8)
	var done := false
	while _alive() and not done:
		await _wait_attack_ready(p)
		var r: Dictionary = await _attack_attempt(p, -250.0, 230.0)
		if not _alive():
			return false
		if r["kind"] == "dig":
			await _flash("先按 J 平扣，不是 K/I/L/O 垫球。再来一球。", WARN, 1.9)
			await _sleep(0.3)
			continue
		if not r["ok"]:
			await _flash("还没打出去。球在头顶上方，按 J 平扣。", WARN, 1.9)
			await _sleep(0.3)
			continue
		var land_x: float = float(r["x"])
		if int(r["type"]) == 1 and land_x >= 450.0 and land_x <= 900.0:
			done = true
			await _flash("✓ 好深球！J 平扣落点 x=%.0f（深区）。" % land_x, GOOD, 1.9)
		elif int(r["type"]) != 1:
			await _flash("这次不是 J 平扣。想打深区，高点按 J；U 留给下一拍压前。", WARN, 2.1)
		elif land_x > 900.0:
			await _flash("出界了（x=%.0f）。等球在头顶偏前的高点按 J，收一点力。" % land_x, WARN, 2.1)
		elif land_x > 0.0:
			await _flash("落点 x=%.0f 还不够深（目标≥450）。等球更高、更靠前时按 J 往深处送。" % land_x, WARN, 2.3)
		else:
			await _flash("没过网或落在本方（x=%.0f）。等球升到网前高点再按 J。" % land_x, WARN, 2.1)
		if not done:
			await _wait_attack_ready(p)
			await _sleep(0.35)
	if not _alive():
		return false
	_task_meta("3-1 控点章｜站2 扣球两条线", "B：U 钉地板压前 x<600")
	_set_prompt("站2 扣球两条线 B：同样先蓄力起跳；球到高点时按 U 钉地板，把球压向对方前中区（落点小于 600，比 J 更浅更靠前）。")
	done = false
	while _alive() and not done:
		await _wait_attack_ready(p)
		var r: Dictionary = await _attack_attempt(p, -100.0, 250.0, 720, 70.0)
		if not _alive():
			return false
		if r["kind"] == "dig":
			await _flash("这球要用攻球键：高点按 U 钉地板，不是 K/I/L/O。", WARN, 1.9)
			await _sleep(0.3)
			continue
		if not r["ok"]:
			await _flash("还没打出去。球在头顶上方，按 U 钉地板。", WARN, 1.9)
			await _sleep(0.3)
			continue
		var land_x: float = float(r["x"])
		if int(r["type"]) == 2 and land_x > 0.0 and land_x < 600.0:
			done = true
			await _flash("✓ 压前成功！U 钉地板落点 x=%.0f（比 J 更浅、压进前中区）。" % land_x, GOOD, 1.9)
		elif int(r["type"]) != 2:
			await _flash("这次不是 U。想压前，高点按 U 钉地板；J 会打得更深。", WARN, 2.1)
		elif land_x > 900.0:
			await _flash("出界了（x=%.0f）。等球升到高点再按 U，让它陡一点落下。" % land_x, WARN, 2.1)
		elif land_x > 0.0:
			await _flash("落点 x=%.0f 还是偏深（目标<600）。等球更高、更靠近网口时按 U。" % land_x, WARN, 2.3)
		else:
			await _flash("没过网（x=%.0f）。等球高过网顶，按 U 往下钉。" % land_x, WARN, 2.0)
		if not done:
			await _wait_attack_ready(p)
			await _sleep(0.35)
	return _alive()


# ---- 站3：二传与二触（K 高传 + O 吊球）----
func _station_set_or_dump() -> bool:
	var setter: Player = own[0]
	_bench_except(setter)
	_task_meta("3-2 应变章｜站3 二传与二触：传还是吊", "A：队友要球 → K 高传")
	_set_prompt("站3 二传与二触 A：队友把球垫起来了。你是二传——按 K 把球高高送到攻手区。")
	await _sleep(0.8)
	var done := false
	while _alive() and not done:
		var r: Dictionary = await _second_touch_attempt(setter)
		if not _alive():
			return false
		if r["ok"] and int(r["type"]) == 0:
			done = true
			await _flash("✓ K 高传：球出去了，稳稳送到攻手头顶。", GOOD, 1.7)
		elif r["kind"] == "timeout":
			await _flash("球停在身前，按 K（高传）把它传高。", WARN, 1.8)
			await _sleep(0.2)
		elif int(r["type"]) == 3:
			await _flash("这次按 O 是吊球；这一拍练二传，按 K 高传。", WARN, 1.9)
			await _sleep(0.35)
		else:
			await _flash("这拍要按 K 高传。", WARN, 1.8)
			await _sleep(0.3)
	if not _alive():
		return false
	_task_meta("3-2 应变章｜站3 二传与二触：传还是吊", "B：前场空了 → O 吊球")
	_set_prompt("站3 二传与二触 B：这次对手前场空着，别等第三拍——按 O 吊球，让球刚好过网落进对方前中场。")
	done = false
	while _alive() and not done:
		var r: Dictionary = await _second_touch_attempt(setter)
		if not _alive():
			return false
		if int(r["type"]) == 3:
			if r["ok"]:
				var ox: float = float(r["x"])
				if ox > 0.0 and ox <= 900.0:
					done = true
					await _flash("✓ O 吊球成功！直接过网落对方场地 x=%.0f。" % ox, GOOD, 1.9)
				else:
					await _flash("吊球没过网/出界（x=%.0f）。等球高一点再按 O，别在太低时出手。" % ox, WARN, 2.2)
			else:
				await _flash("吊球没落稳，再等球高一点按 O。", WARN, 1.9)
		elif r["kind"] == "timeout":
			await _flash("球停在身前，按 O（吊球）偷空档。", WARN, 1.8)
			await _sleep(0.2)
		else:
			await _flash("这次是 K 高传；对手前场空着，按 O 直接吊过去。", WARN, 2.0)
			await _sleep(0.3)
		if not done:
			await _sleep(0.35)
	return _alive()


# ---- 站4：高速弹反（定点高速训练球，J 攻球顶起）----
func _station_parry() -> bool:
	var attacker: Player = own[2]
	var shooter: Player = enemy[0]
	_bench_except(attacker)
	_task_meta("3-2 应变章｜站4 高速弹反", "定点高速训练球：蓄力跳后高点按 J")
	_set_prompt("站4 高速弹反：这是一颗定点高速训练球（速度已超过弹反门槛）。别用 K 垫——按住空格蓄力，松手起跳，在空中高点按 J 攻球动作把它弹起来！")
	await _sleep(0.7)
	while _alive():
		await _wait_attack_ready(attacker)
		_park_enemies()
		_soft_reset(attacker)
		_place(attacker, -360.0, -20.0, true, false)
		_activate(attacker)
		await _frames(4)
		_clear_events()
		_hold_ball(Vector2(-360.0, -250.0), 1, Game.teams[2], shooter)
		ball.velocity = Vector2(-2400.0, -360.0)
		ball.stop = false
		ball.set_physics_process(false)
		ball.update_target_pos()
		_release_on_atk = true
		print("[BetterTutorial] PARRY_BALL shooter_valid=", is_instance_valid(shooter), " ball_shooter=", (ball.shooter != null), " speed=", int(ball.speed), " frozen=", not ball.is_physics_processing())
		await _flash("高速训练球就位！蓄力跳起来，高点按 J！", GOLD, 0.55)
		var f := 0
		var outcome := "miss"
		while _alive() and f < 150:
			if not events["atk"].is_empty():
				var a = events["atk"][0]
				if a["p"] == attacker and int(a["value"]) == 5000000:
					outcome = "parry"
				else:
					outcome = "normal_atk"
				break
			if not events["dig"].is_empty():
				outcome = "dig"
				break
			if not fall_history.is_empty():
				outcome = "fall"
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if outcome == "parry":
			await _flash("✓ 高速弹反成功！球被高高弹起，慢动作都出来了。", GOOD, 2.2)
			return true
		elif outcome == "dig":
			await _flash("按 K 接重球不算弹反，球也没被顶起来。高速球用 J（攻球动作）顶回去。", WARN, 2.6)
		elif outcome == "normal_atk":
			await _flash("这次只是普通攻球。要在球高速且进身前时按 J，才会触发弹反。", WARN, 2.4)
		elif outcome == "fall":
			await _flash("没打中高速球。按住空格蓄力起跳，在空中高点按 J 用攻球动作碰它。", WARN, 2.4)
		else:
			await _flash("还没碰到高速球：蓄力起跳后，在空中高点按 J。再来一次。", WARN, 2.2)
		await _wait_attack_ready(attacker)
		await _sleep(0.65)
	return false


# ---- 站5：完美拦网（原生窗口/碰撞；BPB 动态提示沿用）----
func _station_perfect_block() -> bool:
	var blocker: Player = own[1]
	_bench_except(blocker)
	if _pb_mode == "blocked":
		_task_meta("3-3 硬仗章｜站5 完美拦网", "开窗输入被 mod 设置关闭")
		_set_prompt("检测到完美拦网增强把“技能键触发”和“跳跃键也可开窗”都关了，站5 无法开窗。请到设置→操作恢复其中一项，或暂时停用该 mod，再重新进入本关。")
		return false
	_task_meta("3-3 硬仗章｜站5 完美拦网：" + _pb_short_step())
	_set_prompt(_pb_initial_prompt())
	await _sleep(0.6)
	var attempts := 0
	while _alive():
		attempts += 1
		_park_enemies()
		_soft_reset(blocker)
		_place(blocker, -70.0, -20.0, true, true)
		await _frames(5)
		if not blocker.is_defend:
			blocker.is_defend = true
		_activate(blocker)
		await _frames(3)
		_clear_events()
		_hold_ball(Vector2(-68.0, -286.0), 0, Game.teams[2], enemy[0])
		# Fixed training target above the net; real jump/window/collision/result signals apply.
		var f := 0
		var window_seen := false
		var empty_flash := false
		var success := false
		while _alive() and f < 900:
			for w in events["window"]:
				if w["p"] == blocker and bool(w["active"]):
					window_seen = true
			for rr in events["result"]:
				# First-pass condition ONLY: native on_perfect_block_result(true).
				if rr["p"] == blocker and bool(rr["success"]):
					success = true
			if success:
				break
			if window_seen and events["result"].is_empty() and not empty_flash and f > 0:
				if not blocker.is_in_perfect_block_window():
					empty_flash = true
					await _flash("金环走完了，扣 0.3 体力；别急，下一球回满。等球到手臂前再按一次%s。" % _pb_open_phrase(), WARN, 2.8)
			if not is_instance_valid(blocker) or not blocker.visible:
				break
			if is_instance_valid(ball) and not events["result"].is_empty():
				break
			if is_instance_valid(ball) and (ball.global_position.distance_to(Vector2(-68.0, -286.0)) > 160.0 or fall_history.size() > 0):
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if success:
			await _flash("✓ 完美拦网！球没被击退，体力与拦网姿态回满（金边约 0.5s）。", GOOD, 2.4)
			return true
		if events["result"].is_empty() and window_seen:
			await _flash("这球没能完美拦下：下次等球更靠近网口/手臂时，在空中再按一次%s。" % _pb_open_phrase(), WARN, 2.6)
		elif events["result"].is_empty():
			if _pb_mode == "skill_only":
				await _flash("还没开成完美窗口：本关已自动张臂，别再按 S；起跳后人在空中时按%s开窗（跳跃键只负责起跳），环亮时被球撞到才算。" % _pb_skill_phrase(), WARN, 3.2)
			else:
				await _flash("还没开成完美窗口：本关已自动张臂，别再按 S；起跳后人在空中时按%s，环亮时被球撞到才算。" % _pb_open_phrase(), WARN, 3.0)
		else:
			await _flash("这次只碰到普通拦网。试试在空中提前一点点按%s，让 0.25 秒环包住触球。" % _pb_open_phrase(), WARN, 2.8)
		_ball_stash()
		await _sleep(0.55)
		if attempts >= 100:
			return false
	return false


# ---- 站6：保护与续航·关键分（连续两球 K 救起，第二球为关键分模拟）----
func _station_protection_clutch() -> bool:
	var defender: Player = own[2]
	_bench_except(defender)
	_task_meta("3-3 硬仗章｜站6 保护与续航·关键分", "第一球：跑到后场按 K")
	_set_prompt("站6 保护与续航：先救常规球——按住 A 往左跑到后场（x<-695），到位后按 K 把球垫起。")
	await _sleep(0.7)
	# --- ball 1: must walk to backcourt, then save with K ---
	var first_done := false
	while _alive() and not first_done:
		_soft_reset(defender)
		_place(defender, -560.0, -20.0, true, false)
		_activate(defender)
		await _frames(4)
		_set_meta("进度 6/6 ｜ 3-3 硬仗｜站6 保护续航·关键分 ｜ 第一球：按住 A 走到后场 x<-690")
		var f := 0
		var walked := false
		while _alive() and f < 900:
			if defender.global_position.x < -690.0:
				walked = true
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not walked:
			await _flash("还站在前中场！先按住 A 或左方向键，跑到后场 x<-690 附近。", WARN, 2.4)
			continue
		_activate(defender)
		await _frames(2)
		_clear_events()
		_soft_reset(defender)
		_hold_ball(defender.global_position + Vector2(-28.0, -58.0), 0, Game.teams[2], enemy[0])
		_release_on_dig = true
		_set_meta("进度 6/6 ｜ 3-3 硬仗｜站6 保护续航·关键分 ｜ 第一球：到位后按 K 救球")
		var g := 0
		while _alive() and g < 720:
			if not events["dig"].is_empty():
				var e = events["dig"][0]
				if e["p"] == defender and int(e["type"]) == 0:
					first_done = true
				else:
					await _flash("救球按 K（高传/垫球键）把球垫高；不是吊球 O 或攻球 J。", WARN, 2.2)
				break
			g += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not first_done:
			await _sleep(0.3)
	await _flash("第一球 ✓ 救回来了！别松劲，还没结束。", GOOD, 1.3)
	await _sleep(0.35)
	if not _alive():
		return false
	# --- ball 2: simulated key point, consecutive second save ---
	_task_meta("3-3 硬仗章｜站6 保护与续航·关键分", "关键分模拟 10:10：再按 K 救一球")
	_set_prompt("站6 关键分（模拟 10:10，只是教学标签，不改真实比分）：顶住！球又来了——按 K 把关键球垫起，连续两球守住才算通过。")
	await _sleep(0.4)
	var key_done := false
	while _alive() and not key_done:
		_bench_except(defender)
		_soft_reset(defender)
		_place(defender, -705.0, -20.0, true, false)
		_activate(defender)
		await _frames(3)
		_clear_events()
		_hold_ball(defender.global_position + Vector2(-24.0, -58.0), 0, Game.teams[2], enemy[0])
		_release_on_dig = true
		var g := 0
		while _alive() and g < 720:
			if not events["dig"].is_empty():
				var e = events["dig"][0]
				if e["p"] == defender and int(e["type"]) == 0:
					key_done = true
				else:
					await _flash("关键球同样按 K（高传/垫球键）垫起，不是吊球 O 或攻球 J。", WARN, 2.2)
				break
			g += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not key_done:
			await _sleep(0.3)
	await _flash("✓ 关键分救起！两球连续守住，保护与续航通过。", GOOD, 2.0)
	return _alive()


# ===========================================================================
# 0.3.0 新三档：全部在游戏内只给短断言/动作指令（≤约20字，最多两行）
# 22 基础操作：现实新人操作 + 全部纯移动
# 23 基础技巧：现实高手可做的技巧 + 移动/冲刺搭配 + 配合意识
# 24 进阶技巧：只有游戏里才有的动作/连招
# ===========================================================================

var _v3_quiz_wait := false
var _v3_quiz_answer := 0


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_bt_last_device = "gamepad"
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_bt_last_device = "keyboard"
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = int(event.physical_keycode)
		if kc == 0:
			kc = int(event.keycode)
		if kc == KEY_F8 and _v4_slow_station_active and not _v4_slow_validation:
			_v4_slow_cycle()
			get_viewport().set_input_as_handled()
			return
		if not _v3_quiz_wait:
			return
		if kc == KEY_1:
			_v3_quiz_answer = 1
			_v3_quiz_wait = false
		elif kc == KEY_2:
			_v3_quiz_answer = 2
			_v3_quiz_wait = false


# ---- shared v3 helpers ----
func _v3_attack_feed(p: Player, x: float, ball_pos: Vector2, hit_times: int, max_wait: int = 720, check_land: bool = true) -> Dictionary:
	var res := {"ok": false, "kind": "idle", "type": -1, "x": 0.0, "value": 0, "is_custom": false}
	if not _alive():
		return res
	await _wait_attack_ready(p)
	_park_enemies()
	_bench_except(p)
	_soft_reset(p)
	_place(p, x, -20.0, true, false)
	_activate(p)
	await _frames(4)
	_clear_events()
	_hold_ball(ball_pos, hit_times, Game.teams[1])
	_release_on_atk = true
	var f := 0
	while _alive() and f < max_wait and events["atk"].is_empty() and events["dig"].is_empty():
		f += 1
		await get_tree().process_frame
	if not _alive():
		return res
	if not events["dig"].is_empty():
		res["kind"] = "dig"
		res["type"] = int(events["dig"][0]["type"])
		return res
	if events["atk"].is_empty():
		res["kind"] = "timeout"
		return res
	var a = events["atk"][0]
	res["kind"] = "atk"
	res["type"] = int(a["type"])
	res["value"] = int(a["value"])
	res["is_custom"] = bool(a.get("is_custom", false))
	if not check_land:
		res["ok"] = true
		print("[BetterTutorial] SHOT type=", int(res["type"]), " no_land_check value=", int(res["value"]))
		return res
	var g := 0
	while _alive() and g < 480 and fall_history.is_empty():
		g += 1
		await get_tree().process_frame
	if not _alive():
		return res
	if fall_history.is_empty():
		res["kind"] = "no_land"
		return res
	res["x"] = float(fall_history[0]["x"])
	res["ok"] = true
	print("[BetterTutorial] SHOT type=", int(res["type"]), " x=", int(round(float(res["x"]))), " value=", int(res["value"]))
	return res


func _v3_serve_to(p: Player, min_x: float, max_x: float, success_text: String) -> bool:
	await _sleep(0.8)
	var attempts := 0
	while _alive():
		attempts += 1
		_clear_events()
		_setup_real_serve(p)
		var f := 0
		var warned := false
		while _alive() and fall_history.is_empty() and f < 60 * 18:
			f += 1
			if not warned and f > 260 and events["jump"].is_empty():
				warned = true
				await _flash("先按 K 抛球。", SOFT, 1.6)
			await get_tree().process_frame
		if not _alive():
			return false
		if fall_history.is_empty():
			await _flash("重发一次。", WARN, 1.4)
			continue
		var fx: float = float(fall_history[0]["x"])
		print("[BetterTutorial] SERVE x=", int(round(fx)), " target=", int(min_x), "..", int(max_x), " attempt=", attempts)
		if fx > min_x and fx <= max_x:
			await _flash(success_text, GOOD, 1.5)
			return true
		if fx > max_x:
			await _flash("出界，重发。", WARN, 1.4)
		elif fx > 0.0:
			await _flash("偏浅，再发深一点。", WARN, 1.5)
		else:
			await _flash("下网，重发。", WARN, 1.4)
		await _sleep(0.3)
	return false


func _v3_pb_prompt() -> String:
	match _pb_mode:
		"skill_only":
			return "蓄力跳；空中按技能键 R 开完美拦网（不用改设置）。"
		"both":
			return "蓄力跳；空中按跳跃键或技能键 R 开完美拦网。"
		"jump_only", "native":
			return "蓄力跳；空中再按跳跃键开完美拦网。"
		_:
			return "设置→操作：开启技能键或跳跃开窗。"


func _v3_pb_meta() -> String:
	match _pb_mode:
		"skill_only":
			return "蓄力跳 → 空中技能键 R"
		"both":
			return "蓄力跳 → 跳跃键或 R"
		"jump_only", "native":
			return "蓄力跳 → 空中跳跃键"
		_:
			return "开窗方式被关闭"


# ===================== 22 基础操作（7 站） =====================
func _v3_run_basic_ops() -> void:
	_task_total = 7
	_task_done = 0
	_park_enemies()
	_ball_stash()
	_set_prompt("七站全过，才算通关。")
	_set_meta("进度 0/7 ｜ 22 基础操作")
	await _sleep(1.0)
	if not _alive():
		return
	if not await _v3_basic_move_dash():
		return
	_task_done = 1
	await _flash("✓ 站1 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_basic_jump_updash():
		return
	_task_done = 2
	await _flash("✓ 站2 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_basic_serve():
		return
	_task_done = 3
	await _flash("✓ 站3 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_basic_receive_set():
		return
	_task_done = 4
	await _flash("✓ 站4 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_basic_normal_block():
		return
	_task_done = 5
	await _flash("✓ 站5 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_basic_three_touch():
		return
	_task_done = 6
	await _flash("✓ 站6 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_basic_rules():
		return
	_task_done = 7
	await _flash("✓ 基础操作通过", GOOD, 1.8)
	await _sleep(0.6)
	await _finish(true)


func _v3_basic_move_dash() -> bool:
	var p: Player = own[0]
	# 0.6.0: full real 3v3 stays visible; teammates/opponents AI active.
	await _real22_wait_serve(p)
	_clear_events()
	_task_meta("站1 移动与冲刺")
	_set_prompt("先向左：A。")
	var start_x: float = p.global_position.x
	var left := false
	var right := false
	var f := 0
	var hinted := false
	while _alive() and not left:
		var dx: float = p.global_position.x - start_x
		if dx < -28.0 or (p.velocity.x < -35.0 and p.move_dir < 0.0):
			left = true
		f += 1
		if not hinted and f > 300:
			hinted = true
			await _flash("按住 A 或 D 走一步。", SOFT, 1.8)
		await get_tree().process_frame
	if not _alive():
		return false
	await _flash("✓ 向左", GOOD, 0.65)
	# Second direction measured from the CURRENT position, so touch users who
	# pushed right first (or stopped past the origin) can still pass reliably.
	start_x = p.global_position.x
	_set_prompt("再向右：D。")
	f = 0
	hinted = false
	while _alive() and not right:
		var dx2: float = p.global_position.x - start_x
		if dx2 > 28.0 or (p.velocity.x > 35.0 and p.move_dir > 0.0):
			right = true
		f += 1
		if not hinted and f > 300:
			hinted = true
			await _flash("推住摇杆或按住方向键。", SOFT, 1.8)
		await get_tree().process_frame
	if not _alive():
		return false
	await _flash("✓ 向右", GOOD, 0.75)
	_clear_events()
	_set_prompt("按住方向，再按 Shift。")
	f = 0
	hinted = false
	while _alive() and not _dash_seen(p):
		f += 1
		if not hinted and f > 320:
			hinted = true
			await _flash("先按住方向，再按 Shift。", SOFT, 1.8)
		await get_tree().process_frame
	if not _alive():
		return false
	await _flash("✓ 冲刺通过", GOOD, 1.0)
	return _alive()


func _dash_seen(p: Player) -> bool:
	for e in events["dash"]:
		if e["p"] == p:
			return true
	return false


func _v3_basic_jump_updash() -> bool:
	var p: Player = own[0]
	await _real22_wait_serve(p)
	_clear_events()
	_task_meta("站2 蓄力跳与空中上冲")
	while _alive():
		await _real22_wait_serve(p)
		_clear_events()
		_set_prompt("按住空格蓄力，松手起跳。")
		var f := 0
		var jumped := false
		var hinted := false
		while _alive() and f < 720 and not jumped:
			for e in events["jump"]:
				if e["p"] == p and float(e["value"]) >= 0.75:
					jumped = true
			f += 1
			if not hinted and f > 260:
				hinted = true
				await _flash("空格多按一会儿，再松开。", SOFT, 1.8)
			if not jumped:
				await get_tree().process_frame
		if not _alive():
			return false
		if not jumped:
			await _flash("蓄力不够，再试。", WARN, 1.3)
			continue
		# Do not block the short airtime with a sleep: show the success marker
		# while immediately switching to the air up-dash prompt/listener.
		_flash("✓ 蓄力跳", GOOD, 0.7)
		_set_prompt("空中按住 W，再按 Shift。")
		f = 0
		var up_dashed := false
		hinted = false
		while _alive() and f < 300:
			for e in events["dash"]:
				if e["p"] == p and (e["dir"] as Vector2).y < -0.05:
					up_dashed = true
			f += 1
			if not hinted and f > 100:
				hinted = true
				await _flash("按住 W 再按 Shift。", SOFT, 1.5)
			if not up_dashed:
				await get_tree().process_frame
		if not _alive():
			return false
		if up_dashed:
			await _flash("✓ 空中上冲", GOOD, 1.1)
			return true
		await _flash("没冲上去，再试。", WARN, 1.3)
		await _sleep(0.35)
	return false


func _v3_basic_serve() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站3 发球入界")
	_set_prompt("发球：K 抛球 → 蓄力跳 → D 追球 → J。")
	return await _v3_serve_to(p, 0.0, 900.0, "✓ 发进界内")


func _v3_basic_receive_set() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站4 接发与二传", "轮班：一传")
	_set_prompt("接发：按 K 把球垫高。")
	var got := false
	while _alive() and not got:
		_park_enemies()
		_bench_except(p)
		_place(p, -520.0, -20.0, true, false)
		_activate(p)
		_clear_events()
		_hold_ball(p.global_position + Vector2(-24.0, -58.0), 0, Game.teams[2], enemy[0])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 720 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			if e["p"] == p and int(e["type"]) == 0:
				got = true
				await _flash("✓ 一传垫起", GOOD, 0.9)
			else:
				await _flash("用 K 垫高。", WARN, 1.2)
		else:
			await _flash("按 K 垫高。", WARN, 1.2)
		if not got:
			await _sleep(0.25)
	if not _alive():
		return false
	await _sleep(0.25)
	var setter: Player = own[1]
	_bench_except(setter)
	_task_meta("站4 接发与二传", "轮班：二传")
	_set_prompt("二传：按 K 把球传高。")
	got = false
	while _alive() and not got:
		var r: Dictionary = await _second_touch_attempt(setter)
		if not _alive():
			return false
		if r["ok"] and int(r["type"]) == 0:
			got = true
			await _flash("✓ 二传传高", GOOD, 0.9)
		else:
			await _flash("用 K 把球传高。", WARN, 1.2)
			await _sleep(0.25)
	return _alive()


func _v3_basic_normal_block() -> bool:
	var p: Player = own[1]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站5 张臂与普通拦网", "角色：拦网手")
	while _alive():
		_park_enemies()
		_bench_except(p)
		_soft_reset(p)
		_place(p, -70.0, -20.0, true, false)
		_activate(p)
		await _frames(3)
		_clear_events()
		_set_prompt("按 S 张臂。")
		var f := 0
		var armed := false
		while _alive() and f < 600 and not armed:
			for e in events["defend"]:
				if e["p"] == p and bool(e["value"]):
					armed = true
			f += 1
			if not armed:
				await get_tree().process_frame
		if not _alive():
			return false
		if not armed:
			await _flash("按 S 张臂。", WARN, 1.3)
			continue
		await _flash("✓ 张臂", GOOD, 0.7)
		_clear_events()
		_set_prompt("起跳拦球：按住空格，松手起跳。")
		_hold_ball(Vector2(-68.0, -286.0), 0, Game.teams[2], enemy[0])
		await _sleep(0.3)
		f = 0
		var blocked := false
		var hinted := false
		while _alive() and f < 520:
			if p.is_knocked_back or ball.global_position.distance_to(Vector2(-68.0, -286.0)) > 6.0:
				blocked = true
				break
			f += 1
			if not hinted and f > 200:
				hinted = true
				await _flash("按住空格，松开起跳。", SOFT, 1.5)
			await get_tree().process_frame
		if not _alive():
			return false
		if blocked:
			await _flash("✓ 普通拦网", GOOD, 1.1)
			return true
		await _flash("没拦到，再试。", WARN, 1.2)
		await _sleep(0.3)
	return false


func _v3_basic_three_touch() -> bool:
	var p0: Player = own[0]
	var p1: Player = own[1]
	var p2: Player = own[2]
	_park_enemies()
	_ball_stash()
	_show_own_positions(p0, p1, p2)
	_task_meta("站6 三拍过网", "轮班：一传")
	_set_prompt("第一拍：按 K 把球垫高。")
	await _sleep(0.6)
	var done := false
	while _alive() and not done:
		_show_own_positions(p0, p1, p2)
		_soft_reset(p0)
		_clear_events()
		_activate(p0)
		await _frames(3)
		_hold_ball(p0.global_position + Vector2(30.0, -55.0), 0, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 900 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			if e["p"] == p0 and int(e["type"]) == 0:
				done = true
				ball.stop = false
			else:
				await _flash("第一拍：用 K 垫高。", WARN, 1.2)
		else:
			await _flash("按 K 垫高。", WARN, 1.0)
		if not done:
			await _sleep(0.2)
	if not _alive():
		return false
	await _flash("✓ 第一拍", GOOD, 0.8)
	_task_meta("站6 三拍过网", "轮班：二传")
	_set_prompt("第二拍：按 K 把球传高。")
	await _sleep(0.3)
	done = false
	while _alive() and not done:
		_show_own_positions(p0, p1, p2)
		_soft_reset(p1)
		_clear_events()
		_activate(p1)
		await _frames(3)
		_hold_ball(p1.global_position + Vector2(30.0, -55.0), 1, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 900 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			if e["p"] == p1 and int(e["type"]) == 0:
				done = true
				ball.stop = false
			else:
				await _flash("第二拍：用 K 传高。", WARN, 1.2)
		else:
			await _flash("按 K 传高。", WARN, 1.0)
		if not done:
			await _sleep(0.2)
	if not _alive():
		return false
	await _flash("✓ 第二拍", GOOD, 0.8)
	_task_meta("站6 三拍过网", "轮班：攻手")
	_set_prompt("第三拍：蓄力跳，高点按 J 过网。")
	await _sleep(0.3)
	done = false
	while _alive() and not done:
		_show_own_positions(p0, p1, p2)
		await _wait_attack_ready(p2)
		_soft_reset(p2)
		_clear_events()
		_activate(p2)
		await _frames(3)
		_hold_ball(p2.global_position + Vector2(0.0, -230.0), 2, Game.teams[1])
		_release_on_atk = true
		var f := 0
		var hit := false
		while _alive() and f < 720 and events["atk"].is_empty() and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["atk"].is_empty():
			var a = events["atk"][0]
			if a["p"] == p2 and (int(a["type"]) == 1 or bool(a.get("is_custom", false))):
				hit = true
				ball.stop = false
			elif a["p"] == p2 and int(a["type"]) == 2:
				await _flash("第三拍用 J 平扣。", WARN, 1.3)
			else:
				await _flash("用 J 平扣过网。", WARN, 1.2)
		elif not events["dig"].is_empty():
			await _flash("第三拍按 J，不用 K。", WARN, 1.3)
		else:
			await _flash("起跳，高点按 J。", WARN, 1.2)
		if hit:
			var g := 0
			while _alive() and g < 600 and fall_history.is_empty():
				g += 1
				await get_tree().process_frame
			if not _alive():
				return false
			if not fall_history.is_empty():
				var fx: float = float(fall_history[0]["x"])
				print("[BetterTutorial] THREE_TOUCH_LAND x=", int(round(fx)))
				if fx > 0.0 and fx <= 900.0:
					done = true
					await _flash("✓ 三拍过网", GOOD, 1.2)
					break
				await _flash("没过网，重来。", WARN, 1.3)
			else:
				await _flash("没过网，重来。", WARN, 1.3)
		await _wait_attack_ready(p2)
		await _sleep(0.25)
	return _alive()


func _v3_basic_rules() -> bool:
	var qs: Array = [
		{"q": "一队最多三次触球。", "a": 1, "fix": "一队最多三触。"},
		{"q": "球压边线算出界。", "a": 2, "fix": "压线算界内。"},
		{"q": "同一人连触两次算连击。", "a": 1, "fix": "连触两次算连击。"},
		{"q": "发球后要回位防守。", "a": 1, "fix": "发完球回位防守。"},
	]
	_task_meta("站7 规则四问")
	if is_instance_valid(_bt_quiz_row):
		_bt_quiz_row.visible = true
	for i in qs.size():
		var qi = qs[i]
		_set_prompt(str(qi["q"]))
		_set_meta("进度 7/7 ｜ 站7 规则四问 ｜ 第 %d/4 题 ｜ 对按 1 · 错按 2" % (i + 1))
		var solved := false
		while _alive() and not solved:
			_v3_quiz_answer = 0
			_v3_quiz_wait = true
			while _alive() and _v3_quiz_answer == 0:
				await get_tree().process_frame
			_v3_quiz_wait = false
			if not _alive():
				return false
			if int(_v3_quiz_answer) == int(qi["a"]):
				solved = true
				await _flash("✓ 答对", GOOD, 0.8)
			else:
				await _flash("✗ " + str(qi["fix"]), WARN, 1.7)
		if not _alive():
			return false
		await _sleep(0.2)
	if is_instance_valid(_bt_quiz_row):
		_bt_quiz_row.visible = false
	return _alive()


# ===================== 23 基础技巧（6 站） =====================
func _v3_run_basic_skills() -> void:
	_task_total = 6
	_task_done = 0
	_park_enemies()
	_ball_stash()
	_set_prompt("六站全过，才算通关。")
	_set_meta("进度 0/6 ｜ 23 基础技巧")
	await _sleep(1.0)
	if not _alive():
		return
	if not await _v3_skill_serve_placement():
		return
	_task_done = 1
	await _flash("✓ 站1 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_skill_attack_lines():
		return
	_task_done = 2
	await _flash("✓ 站2 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_skill_probe():
		return
	_task_done = 3
	await _flash("✓ 站3 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_skill_second_attack():
		return
	_task_done = 4
	await _flash("✓ 站4 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_skill_high_ball_updash():
		return
	_task_done = 5
	await _flash("✓ 站5 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_skill_no_steal():
		return
	_task_done = 6
	await _flash("✓ 基础技巧通过", GOOD, 1.8)
	await _sleep(0.6)
	await _finish(true)


func _v3_skill_serve_placement() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站1 发球落点·深区")
	_set_prompt("发球到深区：K → 蓄力跳 → D → J。")
	return await _v3_serve_to(p, 380.0, 900.0, "✓ 落点深区")


func _v3_skill_attack_lines() -> bool:
	var p: Player = own[2]
	_bench_except(p)
	_task_meta("站2 扣球两条线", "先 J 打深")
	_set_prompt("J 平扣：蓄力跳，高点按 J。")
	await _sleep(0.7)
	var done := false
	while _alive() and not done:
		await _wait_attack_ready(p)
		var r: Dictionary = await _attack_attempt(p, -250.0, 230.0)
		if not _alive():
			return false
		if r["ok"] and (int(r["type"]) == 1 or bool(r.get("is_custom", false))) and float(r["x"]) >= 450.0 and float(r["x"]) <= 900.0:
			done = true
			await _flash("✓ 落点深区", GOOD, 1.0)
		elif r["kind"] == "dig":
			await _flash("按 J 平扣。", WARN, 1.2)
		elif r["ok"] and (int(r["type"]) == 1 or bool(r.get("is_custom", false))) and float(r["x"]) > 0.0 and float(r["x"]) < 450.0:
			await _flash("太浅，再打深一点。", WARN, 1.4)
		elif r["ok"]:
			await _flash("出界，再收一点。", WARN, 1.4)
		else:
			await _flash("高点按 J 平扣。", WARN, 1.2)
		if not done:
			await _wait_attack_ready(p)
			await _sleep(0.25)
	_task_meta("站2 扣球两条线", "再 U 压前")
	_set_prompt("U 压前：蓄力跳，高点按 U。")
	await _sleep(0.5)
	done = false
	while _alive() and not done:
		await _wait_attack_ready(p)
		var r: Dictionary = await _attack_attempt(p, -100.0, 250.0, 720, 70.0)
		if not _alive():
			return false
		if r["ok"] and (int(r["type"]) == 2 or bool(r.get("is_custom", false))) and float(r["x"]) > 0.0 and float(r["x"]) > 0.0 and float(r["x"]) < 600.0:
			done = true
			await _flash("✓ 压前成功", GOOD, 1.0)
		elif r["kind"] == "dig":
			await _flash("按 U 钉地板。", WARN, 1.2)
		elif r["ok"] and (int(r["type"]) == 2 or bool(r.get("is_custom", false))) and float(r["x"]) > 0.0 and float(r["x"]) >= 600.0:
			await _flash("偏深，再压前一点。", WARN, 1.4)
		elif r["ok"]:
			await _flash("出界，再压前一点。", WARN, 1.4)
		else:
			await _flash("高点按 U 钉地板。", WARN, 1.2)
		if not done:
			await _wait_attack_ready(p)
			await _sleep(0.25)
	return _alive()


func _v3_skill_probe() -> bool:
	var p: Player = own[2]
	_bench_except(p)
	_task_meta("站3 探头·一触攻")
	_set_prompt("探头：蓄力跳，高点按 J。")
	await _sleep(0.6)
	while _alive():
		var r: Dictionary = await _v3_attack_feed(p, -200.0, Vector2(-200.0, -255.0), 0, 720, true)
		if not _alive():
			return false
		if r["ok"] and (int(r["type"]) in [1, 2] or bool(r.get("is_custom", false))) and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
			await _flash("✓ 探头成功", GOOD, 1.1)
			return true
		if r["kind"] == "dig":
			await _flash("用 J 或 U 扣，不用 K。", WARN, 1.3)
		elif r["ok"]:
			await _flash("出界，再收一点。", WARN, 1.3)
		else:
			await _flash("高点按 J 扣下去。", WARN, 1.2)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false


func _v3_skill_second_attack() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_task_meta("站4 二触攻", "轮班：攻手")
	_set_prompt("二触攻：跳起按 J 过网。")
	await _sleep(0.6)
	while _alive():
		var r: Dictionary = await _v3_attack_feed(p, -260.0, Vector2(-260.0, -250.0), 1, 720, true)
		if not _alive():
			return false
		if r["ok"] and (int(r["type"]) in [1, 2] or bool(r.get("is_custom", false))) and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
			await _flash("✓ 二触攻成功", GOOD, 1.1)
			return true
		if r["kind"] == "dig":
			await _flash("用 J 或 U 扣，不用 K。", WARN, 1.3)
		elif r["ok"]:
			await _flash("出界，再收一点。", WARN, 1.3)
		else:
			await _flash("高点按 J 扣下去。", WARN, 1.2)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false


func _v3_skill_high_ball_updash() -> bool:
	var p: Player = own[2]
	_bench_except(p)
	_task_meta("站5 高球·上冲够高")
	_set_prompt("高球：跳 → W+Shift 上冲 → J。")
	await _sleep(0.6)
	while _alive():
		var r: Dictionary = await _v3_attack_feed(p, -250.0, Vector2(-250.0, -380.0), 2, 720, true)
		if not _alive():
			return false
		if r["ok"] and (int(r["type"]) in [1, 2] or bool(r.get("is_custom", false))) and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
			await _flash("✓ 高球扣过", GOOD, 1.1)
			return true
		if r["kind"] == "dig":
			await _flash("用 J 或 U 扣。", WARN, 1.2)
		elif r["ok"]:
			await _flash("出界，再收一点。", WARN, 1.3)
		else:
			await _flash("跳起，W+Shift 上冲够球。", WARN, 1.4)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false


func _v3_skill_no_steal() -> bool:
	var p: Player = own[1]
	var mate: Player = own[0]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站6 不抢球")
	while _alive():
		_park_enemies()
		_bench_except(p)
		_soft_reset(p)
		_place(p, -400.0, -20.0, true, false)
		_activate(p)
		await _frames(3)
		_clear_events()
		_set_prompt("这球归队友：按 S 张臂。")
		var f := 0
		var armed := false
		while _alive() and f < 600 and not armed:
			for e in events["defend"]:
				if e["p"] == p and bool(e["value"]):
					armed = true
			f += 1
			if not armed:
				await get_tree().process_frame
		if not _alive():
			return false
		if not armed:
			await _flash("按 S 张臂让开。", WARN, 1.2)
			continue
		await _flash("✓ 让开", GOOD, 0.8)
		break
	if not _alive():
		return false
	await _sleep(0.2)
	_bench_except(mate)
	_park_enemies()
	_place(mate, -260.0, -20.0, true, false)
	_activate(mate)
	_task_meta("站6 不抢球", "队友接球")
	while _alive():
		_bench_except(mate)
		_soft_reset(mate)
		_place(mate, -260.0, -20.0, true, false)
		_activate(mate)
		_clear_events()
		_set_prompt("队友接球：按 K 把球垫高。")
		_hold_ball(mate.global_position + Vector2(30.0, -55.0), 0, Game.teams[1])
		_release_on_dig = true
		var f := 0
		var got := false
		while _alive() and f < 720 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			if e["p"] == mate and int(e["type"]) == 0:
				got = true
				await _flash("✓ 不抢球", GOOD, 1.1)
				return true
			await _flash("按 K 垫高。", WARN, 1.2)
		else:
			await _flash("按 K 垫高。", WARN, 1.1)
		await _sleep(0.2)
	return false


# ===================== 24 进阶技巧（4 站，仅游戏专属） =====================
func _v3_run_advanced() -> void:
	_task_total = 4
	_task_done = 0
	_refresh_perfect_block_hints()
	_park_enemies()
	_ball_stash()
	_set_prompt("四站全过，才算通关。")
	_set_meta("进度 0/4 ｜ 24 进阶技巧")
	await _sleep(1.0)
	if not _alive():
		return
	if not await _v3_adv_putback():
		return
	_task_done = 1
	await _flash("✓ 站1 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_adv_air_adjust():
		return
	_task_done = 2
	await _flash("✓ 站2 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_adv_parry():
		return
	_task_done = 3
	await _flash("✓ 站3 通过", GOOD, 0.9)
	await _sleep(0.25)
	if not await _v3_adv_perfect_block():
		return
	_task_done = 4
	await _flash("✓ 进阶技巧通过", GOOD, 1.8)
	await _sleep(0.6)
	await _finish(true)


func _v3_adv_putback() -> bool:
	var p: Player = own[2]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站1 补扣（拦回直接攻）", "第一板：跳起按 J")
	_set_prompt("第一板：蓄力跳，高点按 J。")
	await _sleep(0.6)
	while _alive():
		await _wait_attack_ready(p)
		var r1: Dictionary = await _v3_attack_feed(p, -220.0, Vector2(-220.0, -250.0), 0, 720, false)
		if not _alive():
			return false
		if r1["ok"] and (int(r1["type"]) in [1, 2] or bool(r1.get("is_custom", false))):
			break
		if r1["kind"] == "dig":
			await _flash("按 J 扣出去。", WARN, 1.2)
		else:
			await _flash("蓄力跳，高点按 J。", WARN, 1.2)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	await _flash("被拦回了！", WARN, 0.9)
	await _sleep(0.25)
	_task_meta("站1 补扣", "再扣：高点按 J")
	_set_prompt("补扣：再跳，高点按 J。")
	while _alive():
		await _wait_attack_ready(p)
		var r2: Dictionary = await _v3_attack_feed(p, -220.0, Vector2(-220.0, -250.0), 0, 720, true)
		if not _alive():
			return false
		if r2["ok"] and (int(r2["type"]) in [1, 2] or bool(r2.get("is_custom", false))) and float(r2["x"]) > 0.0 and float(r2["x"]) <= 900.0:
			await _flash("✓ 补扣成功", GOOD, 1.1)
			return true
		if r2["kind"] == "dig":
			await _flash("用 J 或 U 扣。", WARN, 1.2)
		elif r2["ok"]:
			await _flash("出界，再收一点。", WARN, 1.3)
		else:
			await _flash("再跳，高点按 J。", WARN, 1.2)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false



func _v3_adv_parry() -> bool:
	var attacker: Player = own[2]
	var shooter: Player = enemy[0]
	_bench_except(attacker)
	_park_enemies()
	_v4_slow_station_begin()
	_task_meta("站3 高速弹反", "定点高速球（超过弹反门槛）")
	if _v4_slow_validation:
		_set_prompt("正常速度考核：蓄力跳，高点按 J。")
	else:
		_set_prompt("慢动作：看准来球，高点按 J。")
	await _sleep(0.6)
	while _alive():
		await _wait_attack_ready(attacker)
		_park_enemies()
		_soft_reset(attacker)
		_place(attacker, -360.0, -20.0, true, false)
		_activate(attacker)
		await _frames(4)
		_clear_events()
		_hold_ball(Vector2(-360.0, -250.0), 1, Game.teams[2], shooter)
		# Speed ~2427: exceeds both 0.73.1 (>1500) and 0.73.2 (>2000) parry gates.
		ball.velocity = Vector2(-2400.0, -360.0)
		ball.stop = false
		ball.set_physics_process(false)
		ball.update_target_pos()
		_release_on_atk = true
		var parry_cap := attacker.has_method("is_parry_ball")
		var native_parry_ball := true
		var native_forbidden := false
		if parry_cap:
			native_parry_ball = bool(attacker.call("is_parry_ball"))
			native_forbidden = bool(attacker.call("is_parry_forbidden"))
		print("[BetterTutorial] PARRY_BALL speed=", int(ball.speed), " frozen=", not ball.is_physics_processing(), " native_gate=", parry_cap, " is_parry_ball=", native_parry_ball, " forbidden=", native_forbidden)
		var f := 0
		# Patience budget scales with slow motion; judging still uses native window.
		var patience := int(round(180.0 / maxf(_v4_slow_target, 0.2)))
		var outcome := "miss"
		while _alive() and f < patience:
			if not events["atk"].is_empty():
				var a = events["atk"][0]
				if a["p"] == attacker and int(a["value"]) == 5000000:
					outcome = "parry"
				else:
					outcome = "normal_atk"
				break
			if not events["dig"].is_empty():
				outcome = "dig"
				break
			if not fall_history.is_empty():
				outcome = "fall"
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if outcome == "parry":
			if _v4_slow_target >= 0.999:
				await _flash("✓ 弹反成功（正常速度）", GOOD, 1.2)
				_v4_slow_station_end()
				return true
			_v4_slow_to_validation()
			await _flash("✓ 慢动作通过：进入正常速度考核", GOOD, 1.1)
			_set_prompt("正常速度考核：蓄力跳，高点按 J。")
			await _sleep(0.35)
			continue
		if outcome == "dig":
			await _flash("用 J 顶回去，不用 K。", WARN, 1.4)
		elif outcome == "normal_atk":
			await _flash("太早了，等球进身前。", WARN, 1.4)
		elif outcome == "fall":
			await _flash("没碰到球，再试。", WARN, 1.2)
		else:
			await _flash("高点按 J 顶回去。", WARN, 1.2)
		await _wait_attack_ready(attacker)
		await _sleep(0.45)
	return false


func _v4_pb_normal_prompt() -> String:
	match _pb_mode:
		"skill_only":
			return "正常速度考核：蓄力跳，空中按技能键 R。"
		"both":
			return "正常速度考核：蓄力跳，空中按跳跃键或 R。"
		_:
			return "正常速度考核：蓄力跳，空中再按跳跃键。"


func _v3_adv_perfect_block() -> bool:
	var blocker: Player = own[1]
	_bench_except(blocker)
	_park_enemies()
	_ball_stash()
	_task_meta("站4 完美拦网", _v3_pb_meta())
	_set_prompt(_v3_pb_prompt())
	if _pb_mode == "blocked":
		return false
	_v4_slow_load()
	_v4_slow_station_active = true
	_v4_slow_validation = _v4_slow_pref >= 0.999
	_v4_slow_focus_paused = false
	_v4_slow_set_engine(1.0 if _v4_slow_validation else _v4_slow_pref)
	_v4_slow_refresh_label()
	if _v4_slow_validation:
		_set_prompt(_v4_pb_normal_prompt())
	await _sleep(0.6)
	while _alive():
		_park_enemies()
		_soft_reset(blocker)
		_place(blocker, -70.0, -20.0, true, true)
		await _frames(5)
		if not blocker.is_defend:
			blocker.is_defend = true
		_activate(blocker)
		await _frames(3)
		_clear_events()
		_hold_ball(Vector2(-68.0, -286.0), 0, Game.teams[2], enemy[0])
		var f := 0
		var window_seen := false
		var empty_done := false
		var success := false
		while _alive() and f < 900:
			for w in events["window"]:
				if w["p"] == blocker and bool(w["active"]):
					window_seen = true
			for rr in events["result"]:
				if rr["p"] == blocker and bool(rr["success"]):
					success = true
			if success:
				break
			if window_seen and events["result"].is_empty() and not empty_done and f > 0 and not blocker.is_in_perfect_block_window():
				empty_done = true
				await _flash("开早了，等球到手臂前再开。", WARN, 1.5)
			if not is_instance_valid(blocker) or not blocker.visible:
				break
			if is_instance_valid(ball) and not events["result"].is_empty():
				break
			if is_instance_valid(ball) and (ball.global_position.distance_to(Vector2(-68.0, -286.0)) > 160.0 or fall_history.size() > 0):
				break
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if success:
			if _v4_slow_target >= 0.999:
				await _flash("✓ 完美拦网（正常速度）", GOOD, 1.3)
				_v4_slow_station_end()
				return true
			_v4_slow_to_validation()
			await _flash("✓ 慢动作通过：进入正常速度考核", GOOD, 1.1)
			_set_prompt(_v4_pb_normal_prompt())
			_ball_stash()
			await _sleep(0.4)
			continue
		if events["result"].is_empty() and window_seen:
			await _flash("等球到手臂前再开。", WARN, 1.5)
		elif events["result"].is_empty():
			if _pb_mode == "skill_only":
				await _flash("再按技能键 R 开窗。", WARN, 1.4)
			else:
				await _flash("空中再按跳跃键开窗。", WARN, 1.4)
		else:
			await _flash("开晚了，提前一点点。", WARN, 1.4)
		_ball_stash()
		await _sleep(0.4)
	return false


# ===========================================================================
# 0.4.0 完整技巧补齐：新关卡 ID _v4；每关站点进度持久化（user:// mod 私有文件）
# 22 张臂接一/发球回位等；23 跳传/背传/挑球/假动作平快传等（0.7.0 已取消旧配合三球站）；
# 24 补扣=拦回球一触直接攻（脚本分段）；站2=摘拦网球（分段模拟拦回→跳起摘住→调整攻）。
# 游戏内仍只显示短断言/动作指令。
# ===========================================================================

const V4_PROGRESS_PATH := "user://BetterTutorial_progress.json"
const V4_SERVE_REQUIRED := 2


func _v4_progress_read() -> Dictionary:
	if not FileAccess.file_exists(V4_PROGRESS_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(V4_PROGRESS_PATH))
	if parsed is Dictionary:
		return parsed
	return {}


func _v4_progress_get(lid: String, count: int) -> int:
	var d := _v4_progress_read()
	return clampi(int(d.get(lid, 0)), 0, count)


func _v4_progress_set(lid: String, done: int) -> void:
	var d := _v4_progress_read()
	if done <= 0:
		d.erase(lid)
	else:
		d[lid] = done
	var f := FileAccess.open(V4_PROGRESS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()


func _v4_progress_clear(lid: String) -> void:
	_v4_progress_set(lid, 0)


func _v4_common_start(total: int, intro_text: String, meta_text: String) -> int:
	_task_total = total
	_park_enemies()
	_ball_stash()
	var start := _v4_progress_get(level_id, total)
	_task_done = start
	if start > 0 and start < total:
		_set_prompt("继续上次进度。")
		_set_meta("进度 %d/%d ｜ %s ｜ 继续" % [start, total, meta_text])
	else:
		_set_prompt(intro_text)
		_set_meta("进度 %d/%d ｜ %s" % [start, total, meta_text])
	await _sleep(1.0)
	return start


func _v4_common_finish(station_idx: int, done_text: String) -> void:
	_v4_slow_station_end()
	_task_done = station_idx + 1
	_v4_progress_set(level_id, station_idx + 1)
	await _flash("✓ 站%d 通过" % (station_idx + 1), GOOD, 0.9)
	await _sleep(0.25)


func _v4_common_pass(pass_text: String) -> void:
	await _flash(pass_text, GOOD, 1.8)
	await _sleep(0.6)
	_v4_progress_clear(level_id)
	await _finish(true)


# ------------------------- 22 基础操作 v4（7 站；站3 两次发球+回位） -------------------------
# ===========================================================================
# 0.6.0 real 3v3 squad helpers for level 22 (official-style teaching assists:
# real AI teammates/opponents stay visible and play; the human controls one
# role at a time; all touch/attack outcomes are native player events).
# ===========================================================================
const REAL22_WAIT_OWN := {"SecondAtker": -1125.0, "SubAtker": -650.0, "MainAtker": -350.0}
const REAL22_WAIT_ENEMY := {"SecondAtker": 230.0, "SubAtker": 450.0, "MainAtker": 670.0}


func _real22_make_visible_roster(cur: Player, own_ai: bool, enemy_ai: bool) -> void:
	for q in own:
		if not is_instance_valid(q):
			continue
		_soft_reset(q)
		q.visible = true
		q.disabled = false
		q.set_physics_process(true)
		q.state = Player.State.AI
		q.action_node.ai_enabled = (q != cur and own_ai)
	for e in enemy:
		if not is_instance_valid(e):
			continue
		_bind_player(e)
		_soft_reset(e)
		e.visible = true
		e.disabled = false
		e.set_physics_process(true)
		e.state = Player.State.AI
		e.action_node.ai_enabled = enemy_ai
	_active = cur
	Game.cur_player = cur
	cur.state = Player.State.Player
	cur.action_node.ai_enabled = false
	cur.visible = true
	cur.disabled = false
	cur.set_physics_process(true)
	RoundManager.static_team = null
	RoundManager.can_score_change = false
	Game.teams[1].can_add_score = false
	Game.teams[2].can_add_score = false


func _real22_wait_serve(cur: Player) -> void:
	# Real squad stands on court around the official service setup; all six
	# players are visible with AI enabled; no one is parked or hidden.
	_setup_real_serve(cur)
	_soft_reset(cur)
	for q in own:
		_place(q, float(REAL22_WAIT_OWN.get(q.player_name, -500.0)), -20.0, true, false)
		q.set_physics_process(true)
		q.disabled = false
		q.state = Player.State.AI if q != cur else Player.State.Player
		q.action_node.ai_enabled = false
	for e in enemy:
		_bind_player(e)
		_place(e, float(REAL22_WAIT_ENEMY.get(e.player_name, 400.0)), -20.0, true, false)
		e.set_physics_process(true)
		e.disabled = false
		e.state = Player.State.AI
		e.action_node.ai_enabled = false
	_active = cur
	Game.cur_player = cur
	cur.state = Player.State.Player
	cur.action_node.ai_enabled = false
	RoundManager.static_team = null
	RoundManager.can_score_change = false
	Game.teams[1].can_add_score = false
	Game.teams[2].can_add_score = false
	await _frames(18)


func _real22_enable_everyone(cur: Player) -> void:
	# Turn on the real AI teammates and opponents once the human has started
	# the drill/rally; all six are already visible and standing in formation.
	for q in own:
		q.visible = true
		q.set_physics_process(true)
		q.disabled = false
		if q != cur:
			q.state = Player.State.AI
			q.action_node.ai_enabled = true
	for e in enemy:
		e.visible = true
		e.set_physics_process(true)
		e.disabled = false
		e.state = Player.State.AI
		e.action_node.ai_enabled = true


func _real22_rally_start(cur: Player, own_ai_before: bool = true) -> void:
	# Official opponent service: static_team=team2 + next_round makes the real
	# opposing AI serve; teammates AI and all opponents stay on court.
	_real22_make_visible_roster(cur, own_ai_before, true)
	if is_instance_valid(ball):
		ball.fall_time = 30
		ball.stop = false
		ball.disable = false
		ball.set_physics_process(true)
	await _frames(6)
	RoundManager.static_team = Game.teams[2]
	RoundManager.next_round()
	await _frames(24)
	_active = cur
	Game.cur_player = cur
	cur.state = Player.State.Player
	cur.action_node.ai_enabled = false
	cur.disabled = false
	cur.set_physics_process(true)
	for q in own:
		if q == cur:
			continue
		q.visible = true
		q.set_physics_process(true)
		q.state = Player.State.AI
		q.action_node.ai_enabled = own_ai_before
	for e in enemy:
		e.visible = true
		e.set_physics_process(true)
		e.state = Player.State.AI
		e.action_node.ai_enabled = true
	_clear_events()
	_release_on_dig = false
	_release_on_atk = false
	await _frames(3)


func _real22_set_teammates_ai(active_ai: bool) -> void:
	for q in own:
		if q == _active:
			continue
		q.visible = true
		q.set_physics_process(true)
		if q.state != Player.State.AI:
			q.state = Player.State.AI
		q.action_node.ai_enabled = active_ai


func _own_dig_since(mark: int, who: Player = null, type_filter: int = -1) -> Array:
	var out: Array = []
	for i in range(mark, events["dig"].size()):
		var d = events["dig"][i]
		if who != null and d["p"] != who:
			continue
		if type_filter >= 0 and int(d["type"]) != type_filter:
			continue
		out.append(d)
	return out


func _own_other_dig_after(mark: int, not_who: Player, type_filter: int = -1) -> bool:
	for i in range(mark, events["dig"].size()):
		var d = events["dig"][i]
		if d["p"] == not_who:
			continue
		if d["p"] is Player and d["p"].team == Game.teams[1]:
			if type_filter < 0 or int(d["type"]) == type_filter:
				return true
	return false


func _own_other_atk_after(mark: int, not_who: Player) -> bool:
	for i in range(mark, events["atk"].size()):
		var a = events["atk"][i]
		if a["p"] != not_who and a["p"] is Player and a["p"].team == Game.teams[1]:
			return true
	return false


func _v6_basic_serve_real() -> bool:
	# Full 3v3: real teammates/opponents AI stay on court; after the human
	# serves, the opposing AI really receives/sets/attacks and our AI teammates
	# cover/rotate. Two valid serves + real backpedal return are required.
	var p: Player = own[0]
	var valid := 0
	var attempts := 0
	await _sleep(0.4)
	while _alive() and valid < V4_SERVE_REQUIRED:
		attempts += 1
		await _real22_wait_serve(p)
		_clear_events()
		_task_meta("站3 发球与回位", "已成功 %d/%d ｜ 第 %d 次发球" % [valid, V4_SERVE_REQUIRED, attempts])
		_set_prompt("发球：K 抛球 → 蓄力跳 → D 追球 → J。")
		var f := 0
		var hit_x := -99999.0
		var returned := false
		var rally_prompt := false
		var enemy_touched := false
		var fallen := false
		var fx := 0.0
		var after_hit := 0
		var warned := false
		while _alive() and f < 60 * 34:
			f += 1
			var b = RoundManager.ball
			if hit_x < -90000.0:
				for a in events["atk"]:
					if a["p"] == p:
						hit_x = p.global_position.x
						break
				if hit_x > -90000.0:
					_set_prompt("发完回位：按住 A 后退。")
					# Human served: wake real AI teammates and opponents for real rally.
					_real22_enable_everyone(p)
				elif not warned and f > 300 and events["jump"].is_empty():
					warned = true
					_flash("先按 K 抛球。", SOFT, 1.5)
			if hit_x > -90000.0:
				after_hit += 1
				if p.global_position.x < hit_x - 55.0:
					returned = true
					if not rally_prompt:
						rally_prompt = true
						_set_prompt("看队友配合。")
				for d in events["dig"]:
					if d["p"] is Player and d["p"].team == Game.teams[2] and d["p"].visible:
						enemy_touched = true
			if not fall_history.is_empty():
				fallen = true
				fx = float(fall_history[0]["x"])
				break
			if hit_x > -90000.0 and after_hit > 60 * 26:
				break
			await get_tree().process_frame
		if not _alive():
			return false
		var in_court := fallen and fx > 0.0 and fx <= 900.0
		var serve_in := enemy_touched or in_court
		print("[BetterTutorial] REAL_SERVE valid_count=", valid, " attempt=", attempts, " hit_x=", int(round(hit_x)), " returned=", returned, " enemy_touched=", enemy_touched, " fallen=", fallen, " fx=", int(round(fx)), " in_court=", in_court)
		if not serve_in:
			if fallen and fx > 900.0:
				await _flash("出界，重发。", WARN, 1.3)
			elif fallen and fx <= 0.0:
				await _flash("下网，重发。", WARN, 1.3)
			else:
				await _flash("重发一次。", WARN, 1.3)
			await _sleep(0.3)
			continue
		if not returned:
			await _flash("发完回位：按住 A 后退。", WARN, 1.6)
			await _sleep(0.35)
			continue
		valid += 1
		_task_meta("站3 发球与回位", "成功 %d/%d" % [valid, V4_SERVE_REQUIRED])
		await _flash("✓ 发球回位 %d/%d" % [valid, V4_SERVE_REQUIRED], GOOD, 1.25)
		await _sleep(0.35)
	return _alive()


func _v7_receive_arm_real() -> bool:
	# 0.7.0: 基础操作接发只教“张臂接一”. 玩家控制主攻 MainAtker 在原位
	# 按官方防御键 S 张开双臂; 真实对手 AI 发球, 来球与玩家的 Defend 真实
	# 碰撞被动弹起 -> 第一触成立 (不使用 K/上滑等传球类动作, 不做摘球).
	# 之后才唤醒队友 AI 做第二触二传/后续进攻; 队友不抢第一触.
	var recv: Player = own[2]
	await _sleep(0.35)
	while _alive():
		await _real22_rally_start(recv, false)
		_task_meta("站4 张臂接一", "主攻张臂接一 ｜ 队友自动二传/攻")
		_set_prompt("张臂接一：按 S 张开双臂。")
		var cmark: int = coll_log.size()
		var arm_on := false
		var got := false
		var hit_kind := ""
		var f := 0
		while _alive() and f < 60 * 20:
			f += 1
			if not arm_on:
				if recv.is_defend or recv.defend.on:
					arm_on = true
					_set_prompt("张开双臂，接住来球。")
				else:
					for d in events["defend"]:
						if d["p"] == recv and bool(d["value"]):
							arm_on = true
							_set_prompt("张开双臂，接住来球。")
							break
			for i in range(cmark, coll_log.size()):
				var c = coll_log[i]
				if c is Defend and c.player == recv:
					got = true
					hit_kind = "Defend"
					break
				if c is PlayerColl and c.player == recv and recv.is_defend:
					got = true
					hit_kind = "ArmsBody"
					break
			if got:
				break
			if not fall_history.is_empty() and f > 20:
				break
			if f == 300 and not arm_on:
				_flash("先按 S 张开双臂。", WARN, 1.2)
			await get_tree().process_frame
		if not _alive():
			return false
		print("[BetterTutorial] ARM_RECEIVE arm_on=", arm_on, " got=", got, " hit=", hit_kind, " is_defend=", recv.is_defend, " c_collisions=", coll_log.size() - cmark)
		if not got:
			await _flash("张开双臂，迎住来球。", WARN, 1.25)
			await _sleep(0.2)
			continue
		# 张臂真实碰球后才开队友 AI: 他们只做第二触及以后.
		var d_idx: int = events["dig"].size()
		var a_idx: int = events["atk"].size()
		_real22_set_teammates_ai(true)
		var followed := false
		var f2 := 0
		while _alive() and f2 < 60 * 8:
			f2 += 1
			for i in range(d_idx, events["dig"].size()):
				var d2 = events["dig"][i]
				if d2["p"] != recv and d2["p"] is Player and d2["p"].team == Game.teams[1]:
					followed = true
					break
			for i in range(a_idx, events["atk"].size()):
				var a = events["atk"][i]
				if a["p"] != recv and a["p"] is Player and a["p"].team == Game.teams[1]:
					followed = true
					break
			if followed:
				break
			await get_tree().process_frame
		print("[BetterTutorial] ARM_RECEIVE_TEAM_FOLLOW followed=", followed)
		await _flash("✓ 张臂接一", GOOD, 1.0)
		if followed:
			await _flash("✓ 队友接应", GOOD, 0.8)
		await _sleep(0.25)
		return _alive()
	return false


func _v6_normal_block_real() -> bool:
	var cur: Player = own[1]
	var ea: Player = enemy[2]
	var attempts := 0
	while _alive():
		attempts += 1
		_real22_make_visible_roster(cur, true, true)
		RoundManager.static_team = null
		RoundManager.can_score_change = false
		Game.teams[1].can_add_score = false
		Game.teams[2].can_add_score = false
		_coll_stash_dummy()
		for i in own.size():
			var q: Player = own[i]
			core_place_real22(q, (-70.0 if q == cur else (-420.0 - i * 150.0)), -20.0, q == cur)
		for i in enemy.size():
			var e: Player = enemy[i]
			core_place_real22(e, [230.0, 450.0, 670.0][i], -20.0, false)
			e.action_node.ai_enabled = (e != ea)
		# Standby cover: teammates and other opponents are visible and ready,
		# but hold their positions while the human blocker times the jump.
		for q in own:
			if q != cur:
				q.action_node.ai_enabled = false
				q.state = Player.State.AI
		for e in enemy:
			if e != ea:
				e.action_node.ai_enabled = false
				e.state = Player.State.AI
		# Real opposing attacker at the net preparing a spike; ball is a held
		# high ball. The opponent's native on_player_atk is released only after
		# the human has armed S and begun the block jump (official-style assist).
		core_place_real22(ea, 100.0, -220.0, false)
		ea.action_node.ai_enabled = false
		ea.state = Player.State.Player
		ea.set_physics_process(false)
		_active = cur
		Game.cur_player = cur
		cur.state = Player.State.Player
		cur.action_node.ai_enabled = false
		cur.disabled = false
		cur.set_physics_process(true)
		await _frames(8)
		_clear_events()
		_hold_ball(Vector2(100.0, -270.0), 2, Game.teams[2])
		_release_on_atk = true
		_task_meta("站5 张臂与普通拦网", "角色：拦网手（队友保护）")
		_set_prompt("按 S 张臂。")
		var f := 0
		var armed := false
		while _alive() and f < 600 and not armed:
			f += 1
			for d in events["defend"]:
				if d["p"] == cur and bool(d["value"]):
					armed = true
			if not armed:
				await get_tree().process_frame
		if not _alive():
			return false
		if not armed:
			await _flash("按 S 张臂。", WARN, 1.2)
			continue
		await _flash("✓ 张臂", GOOD, 0.7)
		_clear_events()
		# keep the held attack ball & release hook after _clear_events reset it
		_hold_ball(Vector2(100.0, -270.0), 2, Game.teams[2])
		_release_on_atk = true
		_set_prompt("起跳拦球：按住空格，松手起跳。")
		var jumped := false
		f = 0
		while _alive() and f < 520 and not jumped:
			f += 1
			for j in events["jump"]:
				if j["p"] == cur:
					jumped = true
					if float(j["value"]) < 0.70:
						await _flash("蓄力不够，再试。", WARN, 1.1)
						jumped = false
						break
			if not jumped and not cur.is_defend:
				await _flash("先按 S 张臂。", WARN, 1.1)
				break
			if not jumped:
				await get_tree().process_frame
		if not _alive():
			return false
		if not jumped:
			continue
		# Give the human's jump a 16-frame head start (tuned against 0.72.10:
		# native enemy spike meets the blocker's raised arms at the apex).
		await _frames(16)
		var cmark: int = coll_log.size()
		var amark: int = events["atk"].size()
		var dmark: int = events["dig"].size()
		ea.atk_rpc(Player.AtkType.Normal)
		# The swing is live: wake real AI teammates to protect/cover and the
		# other opponents to follow the rally.
		await _frames(2)
		for q in own:
			if q != cur:
				q.action_node.ai_enabled = true
				q.state = Player.State.AI
		for e in enemy:
			if e != ea:
				e.action_node.ai_enabled = true
				e.state = Player.State.AI
		var blocked := false
		f = 0
		while _alive() and f < 200:
			f += 1
			for i in range(cmark, coll_log.size()):
				var c = coll_log[i]
				if c is PlayerColl and c.player == cur:
					blocked = true
					break
			if cur.is_knocked_back or (is_instance_valid(ball) and ball.last_blocker == cur):
				blocked = true
			if blocked:
				break
			if not fall_history.is_empty():
				break
			await get_tree().process_frame
		if not _alive():
			return false
		print("[BetterTutorial] REAL_BLOCK attempt=", attempts, " blocked=", blocked, " is_block_pose=", cur.is_block_pose, " is_block_rule=", cur.is_block, " c_collisions=", (coll_log.size() - cmark), " events=", events["dig"].size() - dmark)
		if not blocked:
			await _flash("没拦到，再试。", WARN, 1.2)
			await _sleep(0.25)
			continue
		await _flash("✓ 普通拦网", GOOD, 1.0)
		# Teammates AI are live behind the block; let real cover/protection run.
		var covered := false
		var cf := 0
		while _alive() and cf < 60 * 6:
			cf += 1
			for i in range(dmark, events["dig"].size()):
				var d2 = events["dig"][i]
				if d2["p"] != cur and d2["p"] is Player and d2["p"].team == Game.teams[1]:
					covered = true
					break
			if covered:
				break
			await get_tree().process_frame
		print("[BetterTutorial] REAL_BLOCK teammates_covered=", covered)
		return _alive()
	return false


func _coll_stash_dummy() -> void:
	pass


func core_place_real22(p: Player, x: float, y: float, is_cur: bool) -> void:
	_place(p, x, y, true, false)
	p.set_physics_process(true)
	p.disabled = false
	if is_cur:
		p.state = Player.State.Player
		p.action_node.ai_enabled = false
	else:
		p.state = Player.State.AI
		p.action_node.ai_enabled = true


func _v7_three_touch_arm() -> bool:
	# 0.7.0 站6: 张臂接一(被动碰球,不是摘球) -> 真实 AI 队友二传/进攻过网
	# -> 真实 AI 对手防守; 全程玩家不做任何传球类第一触.
	var recv: Player = own[2]
	await _sleep(0.3)
	while _alive():
		await _real22_rally_start(recv, false)
		_task_meta("站6 三拍过网", "张臂接一 → 队友二传/攻 → 对手防守")
		_set_prompt("张臂接一：按 S 张开双臂。")
		var cmark: int = coll_log.size()
		var arm_on := false
		var got := false
		var hit_kind := ""
		var f := 0
		while _alive() and f < 60 * 20:
			f += 1
			if not arm_on:
				if recv.is_defend or recv.defend.on:
					arm_on = true
					_set_prompt("张开双臂，接住来球。")
				else:
					for d in events["defend"]:
						if d["p"] == recv and bool(d["value"]):
							arm_on = true
							_set_prompt("张开双臂，接住来球。")
							break
			for i in range(cmark, coll_log.size()):
				var c = coll_log[i]
				if c is Defend and c.player == recv:
					got = true
					hit_kind = "Defend"
					break
				if c is PlayerColl and c.player == recv and recv.is_defend:
					got = true
					hit_kind = "ArmsBody"
					break
			if got:
				break
			if not fall_history.is_empty() and f > 20:
				break
			if f == 300 and not arm_on:
				_flash("先按 S 张开双臂。", WARN, 1.2)
			await get_tree().process_frame
		if not _alive():
			return false
		if not got:
			await _flash("张开双臂，迎住来球。", WARN, 1.25)
			await _sleep(0.2)
			continue
		# 张臂第一触已真实发生; 唤醒真实 AI 队友完成二传+第三拍进攻.
		var d_idx: int = events["dig"].size()
		var a_idx: int = events["atk"].size()
		_real22_set_teammates_ai(true)
		var follow_touches := 0
		var own_attacked := false
		var enemy_digs_at_attack := 0
		var crossed := false
		var last_by := ""
		var f2 := 0
		while _alive() and f2 < 60 * 14:
			f2 += 1
			for i in range(d_idx, events["dig"].size()):
				var d2 = events["dig"][i]
				if d2["p"] != recv and d2["p"] is Player and d2["p"].team == Game.teams[1]:
					follow_touches += 1
					last_by = d2["p"].player_name + "/dig" + str(int(d2["type"]))
			d_idx = events["dig"].size()
			for i in range(a_idx, events["atk"].size()):
				var a = events["atk"][i]
				if a["p"] != recv and a["p"] is Player and a["p"].team == Game.teams[1]:
					follow_touches += 1
					own_attacked = true
					last_by = a["p"].player_name + "/atk" + str(int(a["type"]))
					var edc := 0
					for de in events["dig"]:
						if de["p"] is Player and de["p"].team == Game.teams[2]:
							edc += 1
					enemy_digs_at_attack = edc
			a_idx = events["atk"].size()
			if own_attacked:
				if is_instance_valid(ball) and ball.global_position.x > 25.0:
					crossed = true
				if not crossed:
					var edc2 := 0
					for d3 in events["dig"]:
						if d3["p"] is Player and d3["p"].team == Game.teams[2]:
							edc2 += 1
					if edc2 > enemy_digs_at_attack:
						crossed = true
				if crossed:
					break
			if not fall_history.is_empty() and f2 > 20 and not own_attacked:
				break
			await get_tree().process_frame
		print("[BetterTutorial] ARM_THREE hit=", hit_kind, " touches_by_team_mates=", follow_touches, " own_attacked=", own_attacked, " crossed=", crossed, " last=", last_by)
		if own_attacked and crossed and follow_touches >= 2:
			await _flash("✓ 三拍过网", GOOD, 1.1)
			var wf := 0
			while _alive() and wf < 90 and fall_history.is_empty():
				wf += 1
				await get_tree().process_frame
			return _alive()
		await _flash("没过网，重来。", WARN, 1.2)
		await _sleep(0.25)
	return false


func _v6_rules_real() -> bool:
	var p: Player = own[0]
	await _real22_wait_serve(p)
	_clear_events()
	var qs: Array = [
		{"q": "一队最多三次触球。", "a": 1, "fix": "一队最多三触。"},
		{"q": "球压边线算出界。", "a": 2, "fix": "压线算界内。"},
		{"q": "同一人连触两次算连击。", "a": 1, "fix": "连触两次算连击。"},
		{"q": "发球后要回位防守。", "a": 1, "fix": "发完球回位防守。"},
	]
	_task_meta("站7 规则四问", "场上队友对手都在")
	if is_instance_valid(_bt_quiz_row):
		_bt_quiz_row.visible = true
	for i in qs.size():
		var qi = qs[i]
		_set_prompt(str(qi["q"]))
		_set_meta("进度 7/7 ｜ 站7 规则四问 ｜ 第 %d/4 题 ｜ 对按 1 · 错按 2" % (i + 1))
		var solved := false
		while _alive() and not solved:
			_v3_quiz_answer = 0
			_v3_quiz_wait = true
			while _alive() and _v3_quiz_answer == 0:
				await get_tree().process_frame
			_v3_quiz_wait = false
			if not _alive():
				return false
			if int(_v3_quiz_answer) == int(qi["a"]):
				solved = true
				await _flash("✓ 答对", GOOD, 0.8)
			else:
				await _flash("✗ " + str(qi["fix"]), WARN, 1.7)
		if not _alive():
			return false
		await _sleep(0.2)
	if is_instance_valid(_bt_quiz_row):
		_bt_quiz_row.visible = false
	return _alive()


# Legacy unused runner helper kept as a thin forwarder for parse compatibility.
func _v3_adv_air_adjust() -> bool:
	return await _v4_adv_air_adjust()


func _v4_run_basic_ops() -> void:
	var start := await _v4_common_start(7, "七站全过，才算通关。", "22 基础操作")
	if not _alive():
		return
	for i in range(start, 7):
		var ok := false
		match i:
			0:
				ok = await _v3_basic_move_dash()
			1:
				ok = await _v3_basic_jump_updash()
			2:
				ok = await _v6_basic_serve_real()
			3:
				ok = await _v7_receive_arm_real()
			4:
				ok = await _v6_normal_block_real()
			5:
				ok = await _v7_three_touch_arm()
			6:
				ok = await _v6_rules_real()
		if not _alive() or not ok:
			return
		await _v4_common_finish(i, "")
	await _v4_common_pass("✓ 基础操作通过")


func _v4_basic_serve_return() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站3 发球与回位", "成功 0/%d" % V4_SERVE_REQUIRED)
	_set_prompt("发球：K 抛球 → 蓄力跳 → D 追球 → J。")
	await _sleep(0.8)
	var valid := 0
	var attempts := 0
	while _alive() and valid < V4_SERVE_REQUIRED:
		attempts += 1
		_clear_events()
		_setup_real_serve(p)
		_set_prompt("发球：K 抛球 → 蓄力跳 → D 追球 → J。")
		_set_meta("进度 3/7 ｜ 站3 发球与回位 ｜ 已成功 %d/%d ｜ 第 %d 次发球" % [valid, V4_SERVE_REQUIRED, attempts])
		var f := 0
		var hit_x := -99999.0
		var returned := false
		var got_fall := false
		var fx := 0.0
		var warned := false
		while _alive() and f < 60 * 20:
			f += 1
			if hit_x < -90000.0 and not events["atk"].is_empty():
				hit_x = p.global_position.x
				_set_prompt("发完回位：按住 A 后退。")
			if hit_x > -90000.0 and p.global_position.x < hit_x - 55.0:
				returned = true
			if not warned and f > 260 and events["jump"].is_empty() and events["atk"].is_empty():
				warned = true
				await _flash("先按 K 抛球。", SOFT, 1.6)
			if not fall_history.is_empty():
				got_fall = true
				fx = float(fall_history[0]["x"])
				break
			await get_tree().process_frame
		if not _alive():
			return false
		print("[BetterTutorial] SERVE_RETURN x=", int(round(fx)), " returned=", returned, " hit_x=", int(round(hit_x)), " p_x=", int(round(p.global_position.x)), " valid=", valid)
		if not got_fall:
			await _flash("重发一次。", WARN, 1.3)
			continue
		if not (fx > 0.0 and fx <= 900.0):
			if fx > 900.0:
				await _flash("出界，重发。", WARN, 1.3)
			else:
				await _flash("下网，重发。", WARN, 1.3)
			await _sleep(0.3)
			continue
		if not returned:
			await _flash("发完回位：按住 A 后退。", WARN, 1.6)
			await _sleep(0.35)
			continue
		valid += 1
		_task_meta("站3 发球与回位", "成功 %d/%d" % [valid, V4_SERVE_REQUIRED])
		await _flash("✓ 发球回位 %d/%d" % [valid, V4_SERVE_REQUIRED], GOOD, 1.25)
		await _sleep(0.35)
	return _alive()


# ------------------------- 23 基础技巧 v4（10 站） -------------------------
func _v4_run_basic_skills() -> void:
	var total := 15
	var start := await _v4_common_start(total, "十五站全过，才算通关。", "23 基础技巧")
	if not _alive():
		return
	for i in range(start, total):
		var ok := false
		match i:
			0:
				ok = await _v3_skill_serve_placement()
			1:
				ok = await _v3_skill_attack_lines()
			2:
				ok = await _v3_skill_probe()
			3:
				ok = await _v3_skill_second_attack()
			4:
				ok = await _v3_skill_high_ball_updash()
			5:
				ok = await _v4_skill_jump_set()
			6:
				ok = await _v4_skill_back_set()
			7:
				ok = await _v4_skill_lob()
			8:
				ok = await _v4_skill_fake_pass()
			9:
				ok = await _v8_skill_dash_spike()
			10:
				ok = await _v8_skill_runup()
			11:
				ok = await _v8_skill_early_jump()
			12:
				ok = await _v8_skill_second_early()
			13:
				ok = await _v8_skill_low_ball()
			14:
				ok = await _v8_skill_multi_protect()
		if not _alive() or not ok:
			return
		await _v4_common_finish(i, "")
	await _v4_common_pass("✓ 基础技巧通过")


func _v4_skill_jump_set() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_task_meta("站6 跳传")
	_set_prompt("跳传：跳起，空中按 K。")
	while _alive():
		_park_enemies()
		_bench_except(p)
		_soft_reset(p)
		_place(p, -300.0, -20.0, true, false)
		_activate(p)
		await _frames(3)
		_clear_events()
		_hold_ball(Vector2(-300.0, -295.0), 1, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 720 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			if e["p"] == p and int(e["type"]) == 0 and float(e.get("py", -20.0)) < -50.0:
				await _flash("✓ 跳传成功", GOOD, 1.1)
				return true
			await _flash("跳起，空中按 K。", WARN, 1.3)
		else:
			await _flash("跳起，空中按 K。", WARN, 1.2)
		await _sleep(0.25)
	return false


func _v4_skill_back_set() -> bool:
	var p: Player = own[0]
	var env := _bt_env()
	_bench_except(p)
	_task_meta("站7 背传")
	_set_prompt("背传：按住 Ctrl，再按 K。")
	while _alive():
		_park_enemies()
		_bench_except(p)
		_soft_reset(p)
		_place(p, -300.0, -20.0, true, false)
		_activate(p)
		await _frames(3)
		_clear_events()
		var bstart := Vector2(-270.0, -130.0)
		_hold_ball(bstart, 1, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 720 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			if env["control"] == "button":
				if e["p"] == p and int(e["type"]) == 1:
					await _flash("✓ 背传成功", GOOD, 1.1)
					return true
				await _flash("点轮盘快传键。", WARN, 1.3)
			elif e["p"] == p and int(e["type"]) == 0 and bool(e["is_cancel"]):
				for k in 36:
					await get_tree().process_frame
				var dx: float = ball.global_position.x - bstart.x
				print("[BetterTutorial] BACK_SET dx=", int(round(dx)), " vx=", int(ball.velocity.x))
				if dx < -8.0:
					await _flash("✓ 背传成功", GOOD, 1.1)
					return true
				await _flash("按住 Ctrl 再按 K。", WARN, 1.3)
			else:
				await _flash("按住 Ctrl，再按 K。", WARN, 1.3)
		else:
			await _flash("按住 Ctrl，再按 K。", WARN, 1.2)
		await _sleep(0.25)
	return false


func _v4_skill_lob() -> bool:
	var p: Player = own[2]
	var env := _bt_env()
	_bench_except(p)
	_task_meta("站8 挑球")
	_set_prompt("挑球：按住 Ctrl，再按 U。")
	while _alive():
		await _wait_attack_ready(p)
		_park_enemies()
		_bench_except(p)
		_soft_reset(p)
		_place(p, -220.0, -20.0, true, false)
		_activate(p)
		await _frames(4)
		_clear_events()
		_hold_ball(Vector2(-220.0, -250.0), 2, Game.teams[1])
		_release_on_atk = true
		var f := 0
		while _alive() and f < 360 and events["atk"].is_empty() and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["atk"].is_empty():
			var a = events["atk"][0]
			if a["p"] == p and int(a["type"]) == 4:
				var sy: float = ball.global_position.y
				var min_y := sy
				for k in 100:
					await get_tree().process_frame
					min_y = minf(min_y, ball.global_position.y)
				var rise: float = sy - min_y
				print("[BetterTutorial] LOB type=", int(a["type"]), " rise=", int(round(rise)), " x=", int(round(ball.global_position.x)))
				if rise > 100.0:
					await _flash("✓ 挑球成功", GOOD, 1.1)
					return true
				await _flash("按住 Ctrl 再按 U。", WARN, 1.3)
			else:
				await _flash("挑球：按住 Ctrl，再按 U。", WARN, 1.4)
		elif not events["dig"].is_empty():
			var dg = events["dig"][0]
			if env["control"] == "button" and env["aim"] == "free" and dg["p"] == p and int(dg["type"]) == 2:
				await _flash("✓ 挑球成功", GOOD, 1.1)
				return true
			await _flash("用 U 挑球，不用慢传键。", WARN, 1.4)
		else:
			await _flash("跳起高点，按住 Ctrl 按 U。", WARN, 1.3)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false


func _v4_skill_fake_pass() -> bool:
	var p: Player = own[2]
	var env := _bt_env()
	_bench_except(p)
	_task_meta("站9 假动作·平快传")
	_set_prompt("假动作：按住 Ctrl，再按 J。")
	while _alive():
		await _wait_attack_ready(p)
		_park_enemies()
		_bench_except(p)
		_soft_reset(p)
		_place(p, -240.0, -20.0, true, false)
		_activate(p)
		await _frames(4)
		_clear_events()
		_hold_ball(Vector2(-240.0, -250.0), 2, Game.teams[1])
		_release_on_atk = true
		var f := 0
		while _alive() and f < 360 and events["atk"].is_empty() and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["atk"].is_empty():
			var a = events["atk"][0]
			if a["p"] == p and int(a["type"]) == 3:
				var sx: float = ball.global_position.x
				var max_vx := 0.0
				for k in 40:
					await get_tree().process_frame
					max_vx = maxf(max_vx, ball.velocity.x)
				var diff: float = ball.global_position.x - sx
				print("[BetterTutorial] FAKE_PASS type=", int(a["type"]), " dx=", int(round(diff)), " vx=", int(round(max_vx)))
				if diff > 20.0 or max_vx > 100.0:
					await _flash("✓ 假动作成功", GOOD, 1.1)
					return true
				await _flash("按住 Ctrl 再按 J。", WARN, 1.3)
			else:
				await _flash("假动作：按住 Ctrl，再按 J。", WARN, 1.4)
		elif not events["dig"].is_empty():
			var dg = events["dig"][0]
			if env["control"] == "button" and env["aim"] == "free" and dg["p"] == p and int(dg["type"]) == 1:
				await _flash("✓ 假动作成功", GOOD, 1.1)
				return true
			await _flash("用 J 平快传，不用慢传键。", WARN, 1.4)
		else:
			await _flash("跳起高点，按住 Ctrl 按 J。", WARN, 1.3)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false



func _v4_run_advanced() -> void:
	var start := await _v4_common_start(8, "八站全过，才算通关。", "24 进阶技巧")
	if not _alive():
		return
	_refresh_perfect_block_hints()
	if _pb_mode == "blocked" and start <= 3:
		# 可先完成前三站；到站4 时再给阻断提示（不提前卡住前面）。
		pass
	for i in range(start, 8):
		var ok := false
		match i:
			0:
				ok = await _v4_adv_putback()
			1:
				ok = await _v4_adv_air_adjust()
			2:
				ok = await _v3_adv_parry()
			3:
				ok = await _v3_adv_perfect_block()
			4:
				ok = await _v8_adv_air_strafe()
			5:
				ok = await _v8_adv_land_rejump()
			6:
				ok = await _v8_adv_down_dash()
			7:
				ok = await _v8_adv_jump_roles()
		if not _alive() or not ok:
			return
		await _v4_common_finish(i, "")
	await _v4_common_pass("✓ 进阶技巧通过")


func _v4_adv_putback() -> bool:
	var p: Player = own[2]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站1 补扣", "第一板：跳起按 J")
	_set_prompt("第一板：蓄力跳，高点按 J。")
	await _sleep(0.6)
	while _alive():
		await _wait_attack_ready(p)
		var r1: Dictionary = await _v3_attack_feed(p, -220.0, Vector2(-220.0, -250.0), 0, 720, false)
		if not _alive():
			return false
		if r1["ok"] and (int(r1["type"]) in [1, 2] or bool(r1.get("is_custom", false))):
			break
		if r1["kind"] == "dig":
			await _flash("按 J 扣出去。", WARN, 1.2)
		else:
			await _flash("蓄力跳，高点按 J。", WARN, 1.2)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	await _flash("被拦回了！（分段喂回）", WARN, 1.0)
	await _sleep(0.25)
	_task_meta("站1 补扣（拦回直接攻）", "分段喂回 → 再跳按 J")
	_set_prompt("补扣：再跳，高点按 J。")
	while _alive():
		await _wait_attack_ready(p)
		var r2: Dictionary = await _v3_attack_feed(p, -220.0, Vector2(-220.0, -250.0), 0, 720, true)
		if not _alive():
			return false
		if r2["ok"] and (int(r2["type"]) in [1, 2] or bool(r2.get("is_custom", false))) and float(r2["x"]) > 0.0 and float(r2["x"]) <= 900.0:
			await _flash("✓ 补扣成功", GOOD, 1.1)
			return true
		if r2["kind"] == "dig":
			await _flash("用 J 或 U 扣。", WARN, 1.2)
		elif r2["ok"]:
			await _flash("出界，再收一点。", WARN, 1.3)
		else:
			await _flash("再跳，高点按 J。", WARN, 1.2)
		await _wait_attack_ready(p)
		await _sleep(0.25)
	return false


func _v4_adv_air_adjust() -> bool:
	# 0.8.0 — 唯一摘球课“摘拦网球（反拦网）”，同一颗真实连续物理球:
	#   队友真实攻球(原生 on_player_atk) -> 真实对手跳起张臂 Defend 碰撞
	#   拦回本方场内(同一 Ball, 未落地) -> 自动轮班到 SecondAtker，人类预蓄力跳起
	#   空中按 K(DefendDig 慢传) 真实 on_player_dig type=0 且 py<-50 = 空摘第一触
	#   -> 自动轮班到 MainAtker，追同一颗高球二触 J 调整攻过网入界。
	# 无第二颗球、无 _hold_ball 重喂/重置。初始 held 只给队友攻球那一下当起点。
	var att: Player = own[1]
	var pick: Player = own[0]
	var fin: Player = own[2]
	var blocker: Player = enemy[2]
	var the_ball: Ball = null
	_task_meta("站2 摘拦网球（反拦网）", "第一下：蓄力等队友攻球被拦回，跳起空中按 K 摘住")
	while _alive():
		_bench_except(pick)
		_park_enemies()
		_ball_stash()
		for q in own:
			q.visible = true
			q.set_physics_process(true)
			q.disabled = false
			_soft_reset(q)
			q.action_node.ai_enabled = false
			q.state = Player.State.AI
		_place(pick, -55.0, -20.0, true, false)
		_place(fin, -190.0, -20.0, true, false)
		_place(att, -120.0, -220.0, true, false)
		att.set_physics_process(false)
		_soft_reset(blocker)
		_place(blocker, 70.0, -20.0, true, false)
		blocker.set_physics_process(true)
		blocker.disabled = false
		blocker.state = Player.State.Player
		blocker.action_node.ai_enabled = false
		blocker.is_defend = true
		RoundManager.static_team = null
		RoundManager.can_score_change = false
		Game.teams[1].can_add_score = false
		Game.teams[2].can_add_score = false
		_activate(pick)
		await _frames(12)
		_clear_events()
		_hold_ball(Vector2(-120.0, -250.0), 0, Game.teams[1])
		_release_on_atk = true
		the_ball = RoundManager.ball
		await _frames(3)
		_task_meta("站2 摘拦网球（反拦网）", "第一下：按住跳跃蓄能，等队友攻球被拦回")
		_set_prompt("摘拦网球：按住跳跃蓄能，等队友攻球被拦回。")
		# 等人类开始按住跳跃蓄能（on_player_jump 只在松手时发，所以看 jump_press/蓄力条）
		var f := 0
		var charging := false
		while _alive() and f < 60 * 8 and not charging:
			f += 1
			if pick.jump_press:
				charging = true
			else:
				await get_tree().process_frame
		if not _alive():
			return false
		if not charging:
			await _flash("按住跳跃蓄能，等队友攻球被拦回。", WARN, 1.3)
			await _sleep(0.2)
			continue
		# 给足蓄力时间（满蓄力后仍可继续按住）；若提前松手就会跳早，由真实结果判定
		var hold := 0
		while _alive() and hold < 30 and pick.jump_press:
			hold += 1
			await get_tree().process_frame
		if not _alive():
			return false
		# 队友 SubAtker 真实跳起攻球（原生 atk_rpc，辅助起手），对手同步真实跳起张臂
		blocker.jump(1.4)
		blocker.velocity = Vector2(0.0, -1000.0)
		await _frames(8)
		att.atk_rpc(Player.AtkType.Normal)
		var blocked := false
		var bf := 0
		while _alive() and bf < 70:
			bf += 1
			if the_ball != null and the_ball.last_blocker == blocker and fall_history.is_empty():
				for c in coll_log:
					if c is PlayerColl and c.player == blocker:
						blocked = true
						break
				if blocked:
					break
			if not fall_history.is_empty():
				break
			await get_tree().process_frame
		if not _alive():
			return false
		if not blocked:
			await _flash("等队友攻球被拦回再跳起。", WARN, 1.3)
			await _sleep(0.15)
			continue
		# The native Defend collision reports the block on the contact frame while
		# hit_times is still 1; the next frame the receiving team's counter resets
		# to 0. Keep the cue immediate (reaction window) and record that 0 baseline
		# while the same ball flies back into our court.
		var h_block: int = the_ball.hit_times
		_set_prompt("跳起！松开跳跃，空中按 K 摘住拦回球。")
		# 等真实第一触：同一颗球，pick 的 on_player_dig type=0 且 py<-50；期间球不得落地/被重置
		var dmark: int = events["dig"].size()
		var picked := false
		var pick_py := 0.0
		var pick_type := -1
		var pick_at := Vector2.ZERO
		var pf := 0
		while _alive() and pf < 180:
			pf += 1
			if the_ball.hit_times < h_block:
				h_block = the_ball.hit_times
			for i in range(dmark, events["dig"].size()):
				var d = events["dig"][i]
				if d["p"] == pick:
					picked = true
					pick_py = float(d.get("py", 0.0))
					pick_type = int(d["type"])
					pick_at = the_ball.global_position
					break
			if picked:
				break
			if not fall_history.is_empty():
				break
			await get_tree().process_frame
		if not _alive():
			return false
		if not picked or pick_type != 0 or pick_py >= -50.0 or the_ball != RoundManager.ball or not fall_history.is_empty():
			await _flash("跳起来，空中按 K 摘住。", WARN, 1.25)
			if not fall_history.is_empty():
				await _sleep(0.15)
			continue
		var h_pick: int = the_ball.hit_times
		var b_after_pick := the_ball.global_position
		var v_after_pick := the_ball.velocity
		print("[BetterTutorial] CONT24_BLOCK same_ball=", the_ball == RoundManager.ball, " blocker=", the_ball.last_blocker.player_name if the_ball.last_blocker else "null", " h_after_block=", h_block, " ball_after_pick=", b_after_pick.round())
		# 第一触成立：真实空摘已发生。立即轮班到另一名攻手 MainAtker 打同一颗球第二触。
		_flash("✓ 摘住拦回球", GOOD, 0.6)
		_activate(fin)
		_task_meta("站2 摘拦网球（反拦网）", "第二下：同一颗球追球起跳，高点按 J 调整攻")
		_set_prompt("调整攻：追球起跳，高点按 J 把球打回去。")
		var amark: int = events["atk"].size()
		var attack_ok := false
		var atk_type := -1
		var atk_h := -1
		var af := 0
		while _alive() and af < 60 * 8:
			af += 1
			for i in range(amark, events["atk"].size()):
				var a = events["atk"][i]
				if a["p"] == fin:
					attack_ok = true
					atk_type = int(a["type"])
					atk_h = the_ball.hit_times
					break
			if attack_ok:
				break
			if not fall_history.is_empty():
				break
			await get_tree().process_frame
		if not _alive():
			return false
		if not attack_ok:
			await _flash("调整攻：追球起跳，高点按 J 把球打回去。", WARN, 1.3)
			await _sleep(0.2)
			continue
		# 等同一颗球落地，判定过网入界
		var wf := 0
		while _alive() and fall_history.is_empty() and wf < 360:
			wf += 1
			await get_tree().process_frame
		if not _alive():
			return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		var fteam: int = int(fall_history[0].get("team", -1)) if not fall_history.is_empty() else -1
		print("[BetterTutorial] CONT24_SUCCESS same_ball=", the_ball == RoundManager.ball, " h_seq=", h_block, "->", h_pick, "->", atk_h, " pick_type=", pick_type, " pick_py=", int(round(pick_py)), " atk_p=", fin.player_name, " atk_type=", atk_type, " fx=", int(round(fx)), " fall_team=", fteam, " same_ball_final=", the_ball == RoundManager.ball)
		if h_pick == 1 and atk_h == 2 and atk_type in [1, 2, 3, 4] and fx > 0.0 and fx <= 900.0 and the_ball == RoundManager.ball:
			await _flash("✓ 摘拦网球调整攻成功", GOOD, 1.2)
			return true
		await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false



# ===========================================================================
# ===========================================================================
# 0.8.0 high-order technique stations (real inputs/events/physics; zero
# first-touch pickup in 23; 24-2 remains the only pickup lesson).
# ===========================================================================
func _v8_skill_dash_spike() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	_v4_slow_station_begin()
	var attempts := 0
	while _alive():
		attempts += 1
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -480.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		# Dash carries the player far forward; the feed hangs near the dash landing zone.
		_hold_ball(Vector2(-75.0, -250.0), 2, Game.teams[1]); _release_on_atk = true
		_task_meta("站10 冲刺扣", "真实冲刺 → 起跳 → 扣球过网")
		_set_prompt(("正常速度考核：" if _v4_slow_validation else "慢动作：") + "冲刺扣：按住 D 再按 Shift 冲刺，接着蓄力跳按 J。")
		var f := 0; var dash := false; var dash_dir := Vector2.ZERO; var jump_x := -9999.0
		var atk_type := -1; var atk_x := 0.0; var dig_bad := false
		while _alive() and f < 60 * 12:
			f += 1
			for d in events["dash"]:
				if d["p"] == p and not dash:
					dash = true; dash_dir = Vector2(d["dir"])
			for k in events["jump"]:
				if k["p"] == p and jump_x < -9000.0: jump_x = p.global_position.x
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_x = p.global_position.x
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("按住 D 再按 Shift 冲刺，接着蓄力跳按 J。", WARN, 1.3)
			await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		print("[BetterTutorial] SKILL_DASH_SPIKE attempt=", attempts, " dash=", dash, " dash_dir=", dash_dir.round(), " jump_x=", int(round(jump_x)), " atk_x=", int(round(atk_x)), " atk_type=", atk_type, " fx=", int(round(fx)))
		if dash and dash_dir.x > 0.25 and atk_type in [1, 2, 3, 4] and fx > 0.0 and fx <= 900.0:
			if _v4_slow_target >= 0.999:
				_v4_slow_station_end()
				await _flash("✓ 冲刺扣（正常速度）", GOOD, 1.1)
				return true
			_v4_slow_to_validation()
			await _flash("✓ 慢动作通过：进入正常速度考核", GOOD, 1.1)
			await _sleep(0.35)
			continue
		if not dash: await _flash("先按住 D 再按 Shift 冲刺。", WARN, 1.3)
		elif dash_dir.x <= 0.25: await _flash("向球的方向冲刺。", WARN, 1.3)
		else: await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_skill_runup() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	var attempts := 0
	while _alive():
		attempts += 1
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -480.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		_hold_ball(Vector2(-250.0, -250.0), 2, Game.teams[1]); _release_on_atk = true
		_task_meta("站11 助跑扣", "先跑近两步，再起跳扣球")
		_set_prompt("助跑扣：按住 D 跑近球，再蓄力跳按 J。")
		var f := 0; var jump_x := -9999.0; var atk_type := -1; var atk_x := 0.0; var dig_bad := false
		while _alive() and f < 60 * 14:
			f += 1
			for k in events["jump"]:
				if k["p"] == p and jump_x < -9000.0: jump_x = p.global_position.x
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_x = p.global_position.x
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("按住 D 跑近球，再蓄力跳按 J。", WARN, 1.3)
			await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		var run_dist := jump_x + 480.0
		print("[BetterTutorial] SKILL_RUNUP attempt=", attempts, " run_dist_before_jump=", int(round(run_dist)), " jump_x=", int(round(jump_x)), " atk_type=", atk_type, " fx=", int(round(fx)))
		if run_dist >= 110.0 and atk_type in [1, 2, 3, 4] and fx > 0.0 and fx <= 900.0:
			await _flash("✓ 助跑扣", GOOD, 1.1); return true
		if run_dist < 110.0: await _flash("先跑近两步再起跳，别原地跳。", WARN, 1.3)
		else: await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_skill_early_jump() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	_v4_slow_station_begin()
	while _alive():
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -230.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		_hold_ball(Vector2(-230.0, -300.0), 2, Game.teams[1]); _release_on_atk = true
		_task_meta("站12 提前起跳", "球还在高点就蓄满力起跳，高点扣")
		_set_prompt(("正常速度考核：" if _v4_slow_validation else "慢动作：") + "提前起跳：蓄满力先跳起，高点按 J 扣球。")
		var f := 0; var jumped := false; var min_y := 0.0; var atk_type := -1; var atk_py := 0.0; var dig_bad := false
		while _alive() and f < 60 * 10:
			f += 1
			for k in events["jump"]:
				if k["p"] == p: jumped = true
			min_y = minf(min_y, p.global_position.y)
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_py = p.global_position.y
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("蓄满力跳起，高点按 J 扣球。", WARN, 1.3); await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		print("[BetterTutorial] SKILL_EARLY_JUMP jumped=", jumped, " min_y=", int(round(min_y)), " atk_py=", int(round(atk_py)), " atk_type=", atk_type, " fx=", int(round(fx)))
		if jumped and min_y <= -142.0 and atk_py <= -142.0 and atk_type in [1, 2, 3, 4] and fx > 0.0 and fx <= 900.0:
			if _v4_slow_target >= 0.999:
				_v4_slow_station_end()
				await _flash("✓ 提前起跳（正常速度）", GOOD, 1.1)
				return true
			_v4_slow_to_validation()
			await _flash("✓ 慢动作通过：进入正常速度考核", GOOD, 1.1)
			await _sleep(0.35)
			continue
		if not jumped: await _flash("先蓄满力起跳，球还在高点就起。", WARN, 1.3)
		elif min_y > -142.0 or atk_py > -142.0: await _flash("再早起一点，蓄到高点再扣。", WARN, 1.3)
		else: await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_skill_second_early() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	_v4_slow_station_begin()
	while _alive():
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -240.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		_hold_ball(Vector2(-240.0, -290.0), 1, Game.teams[1]); _release_on_atk = true
		_task_meta("站13 二触早攻", "第二触直接攻（不等第三触；轮班攻手）")
		_set_prompt(("正常速度考核：" if _v4_slow_validation else "慢动作：") + "二触早攻：提前蓄力跳起，高点按 J 直接打第二触。")
		var f := 0; var jumped := false; var atk_type := -1; var atk_py := 0.0; var atk_h := -1; var dig_bad := false
		while _alive() and f < 60 * 10:
			f += 1
			for k in events["jump"]:
				if k["p"] == p: jumped = true
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_py = p.global_position.y; atk_h = int(RoundManager.ball.hit_times)
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("提前蓄力跳起，高点按 J 打第二触。", WARN, 1.3); await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		print("[BetterTutorial] SKILL_SECOND_EARLY jumped=", jumped, " atk_py=", int(round(atk_py)), " atk_type=", atk_type, " atk_h=", atk_h, " fx=", int(round(fx)))
		if jumped and atk_py <= -135.0 and atk_type in [1, 2, 3, 4] and atk_h == 2 and fx > 0.0 and fx <= 900.0:
			if _v4_slow_target >= 0.999:
				_v4_slow_station_end()
				await _flash("✓ 二触早攻（正常速度）", GOOD, 1.1)
				return true
			_v4_slow_to_validation()
			await _flash("✓ 慢动作通过：进入正常速度考核", GOOD, 1.1)
			await _sleep(0.35)
			continue
		if not jumped: await _flash("提前蓄力跳起，高点按 J。", WARN, 1.3)
		elif atk_py > -135.0: await _flash("起跳早一点，高点直接出手。", WARN, 1.3)
		else: await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_skill_low_ball() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	while _alive():
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -230.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		# Low adjustment ball (below normal high-set contact window); third-touch attack, no pickup.
		_hold_ball(Vector2(-230.0, -150.0), 2, Game.teams[1]); _release_on_atk = true
		_task_meta("站14 低球调整", "球低于常规高点：跳起高点按 J 压过网")
		_set_prompt("低球调整：球很低也别等，蓄力跳高点按 J 压过网。")
		var f := 0; var atk_type := -1; var atk_py := 0.0; var ball_at_hit_y := 0.0; var dig_bad := false
		while _alive() and f < 60 * 10:
			f += 1
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_py = p.global_position.y; ball_at_hit_y = RoundManager.ball.global_position.y
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("球很低也别等，蓄力跳高点按 J 压过网。", WARN, 1.4); await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		print("[BetterTutorial] SKILL_LOW_BALL atk_type=", atk_type, " ball_y_at_hit=", int(round(ball_at_hit_y)), " atk_py=", int(round(atk_py)), " fx=", int(round(fx)))
		if atk_type in [1, 2, 3, 4] and ball_at_hit_y > -190.0 and fx > 0.0 and fx <= 900.0:
			await _flash("✓ 低球调整过网", GOOD, 1.1); return true
		await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_skill_multi_protect() -> bool:
	var p: Player = own[1]
	_park_enemies(); _bench_except(p); _ball_stash(); _soft_reset(p)
	_place(p, -180.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
	_task_meta("站15 完整多轮保护", "第1/3轮：退左后场张臂保护")
	_set_prompt("第1轮保护：按住 A 退到左后场，按 S 张臂。")
	var f := 0
	while _alive() and f < 900 and not (p.global_position.x <= -700.0 and p.is_defend):
		f += 1; await get_tree().process_frame
	if not _alive(): return false
	if not (p.global_position.x <= -700.0): await _flash("按住 A 退到左后场。", WARN, 1.2); return false
	if not p.is_defend: await _flash("按 S 张臂保护。", WARN, 1.2); return false
	await _flash("✓ 左后场保护", GOOD, 0.8)
	_task_meta("站15 完整多轮保护", "第2/3轮：移中路后场，保持张臂")
	_set_prompt("第2轮保护：按住 D 到中路后场，保持张臂。")
	f = 0
	while _alive() and f < 700 and not (p.global_position.x >= -520.0 and p.global_position.x <= -430.0 and p.is_defend):
		f += 1; await get_tree().process_frame
	if not _alive(): return false
	if not (p.global_position.x >= -520.0 and p.global_position.x <= -430.0): await _flash("按住 D 到中路后场。", WARN, 1.2); return false
	if not p.is_defend: await _flash("保持张臂保护。", WARN, 1.2); return false
	await _flash("✓ 中路补位", GOOD, 0.8)
	_task_meta("站15 完整多轮保护", "第3/3轮：移右后场，保持张臂")
	_set_prompt("第3轮保护：按住 D 到右后场，保持张臂。")
	f = 0
	while _alive() and f < 700 and not (p.global_position.x >= -300.0 and p.is_defend):
		f += 1; await get_tree().process_frame
	if not _alive(): return false
	if not (p.global_position.x >= -300.0): await _flash("按住 D 到右后场。", WARN, 1.2); return false
	if not p.is_defend: await _flash("保持张臂保护。", WARN, 1.2); return false
	print("[BetterTutorial] SKILL_MULTI_PROTECT x=", int(round(p.global_position.x)), " defend=", p.is_defend)
	await _flash("✓ 三轮保护到位", GOOD, 1.1)
	return true


func _v8_adv_air_strafe() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	_v4_slow_station_begin()
	while _alive():
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -330.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		_hold_ball(Vector2(-160.0, -260.0), 2, Game.teams[1]); _release_on_atk = true
		_task_meta("站5 空中横移追球", "跳起后在空向右横移，高点扣球")
		_set_prompt(("正常速度考核：" if _v4_slow_validation else "慢动作：") + "空中横移：跳起后按住 D 向右追球，高点按 J。")
		var f := 0; var jump_x := -9999.0; var atk_type := -1; var atk_x := 0.0; var atk_y := 0.0; var dig_bad := false
		while _alive() and f < 60 * 10:
			f += 1
			for k in events["jump"]:
				if k["p"] == p and jump_x < -9000.0: jump_x = p.global_position.x
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_x = p.global_position.x; atk_y = p.global_position.y
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("跳起后按住 D 向右追球，高点按 J。", WARN, 1.3); await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		var air_dx := atk_x - jump_x
		print("[BetterTutorial] SKILL_AIR_STRAFE jump_x=", int(round(jump_x)), " atk_x=", int(round(atk_x)), " air_dx=", int(round(air_dx)), " atk_y=", int(round(atk_y)), " atk_type=", atk_type, " fx=", int(round(fx)))
		if jump_x > -9000.0 and air_dx >= 70.0 and atk_y < -45.0 and atk_type in [1, 2, 3, 4] and fx > 0.0 and fx <= 900.0:
			if _v4_slow_target >= 0.999:
				_v4_slow_station_end()
				await _flash("✓ 空中横移追球（正常速度）", GOOD, 1.1)
				return true
			_v4_slow_to_validation()
			await _flash("✓ 慢动作通过：进入正常速度考核", GOOD, 1.1)
			await _sleep(0.35)
			continue
		if jump_x < -9000.0: await _flash("先起跳。", WARN, 1.2)
		elif air_dx < 70.0: await _flash("跳起后按住 D 在空向右追，别只在地面跑。", WARN, 1.4)
		else: await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_adv_land_rejump() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	while _alive():
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -230.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		_hold_ball(Vector2(-230.0, -250.0), 2, Game.teams[1]); _release_on_atk = true
		_task_meta("站6 落地再起", "第一跳落地即再跳，第二跳高点按 J")
		_set_prompt("落地再起：先跳一次，落地马上再跳，第二跳高点按 J。")
		var f := 0; var jump_frames: Array = []; var land_frames: Array = []; var j_seen := 0
		var was_air := false; var atk_type := -1; var atk_frame := -1; var dig_bad := false
		while _alive() and f < 60 * 12:
			f += 1
			while j_seen < events["jump"].size():
				var k = events["jump"][j_seen]; j_seen += 1
				if k["p"] == p: jump_frames.append(f)
			if not p.is_on_floor():
				was_air = true
			elif was_air:
				was_air = false; land_frames.append(f)
			for a in events["atk"]:
				if a["p"] == p and atk_type < 0:
					atk_type = int(a["type"]); atk_frame = f; break
			for dg in events["dig"]:
				if dg["p"] == p: dig_bad = true
			if atk_type >= 0 or dig_bad: break
			await get_tree().process_frame
		if not _alive(): return false
		if dig_bad or atk_type < 0:
			await _flash("先跳一次，落地马上再跳，第二跳高点按 J。", WARN, 1.4); await _sleep(0.2); continue
		var g := 0
		while _alive() and g < 360 and fall_history.is_empty(): g += 1; await get_tree().process_frame
		if not _alive(): return false
		var fx := float(fall_history[0]["x"]) if not fall_history.is_empty() else -9999.0
		var gap := 9999
		if jump_frames.size() >= 2 and land_frames.size() >= 1:
			gap = int(jump_frames[1]) - int(land_frames[0])
		print("[BetterTutorial] SKILL_LAND_REJUMP jumps=", jump_frames.size(), " lands=", land_frames.size(), " regap_frames=", gap, " atk_after_second=", (jump_frames.size() >= 2 and atk_frame > int(jump_frames[1])), " atk_type=", atk_type, " fx=", int(round(fx)))
		if jump_frames.size() >= 2 and gap >= 0 and gap <= 16 and atk_frame > int(jump_frames[1]) and atk_type in [1, 2, 3, 4] and fx > 0.0 and fx <= 900.0:
			await _flash("✓ 落地再起", GOOD, 1.1); return true
		if jump_frames.size() < 2: await _flash("落地马上再跳一次，再按 J。", WARN, 1.4)
		elif gap > 16: await _flash("落地后立刻再起跳，别停。", WARN, 1.4)
		else: await _flash("出界，再收一点。", WARN, 1.3)
		await _sleep(0.25)
	return false


func _v8_adv_down_dash() -> bool:
	var p: Player = own[2]
	await _sleep(0.4)
	while _alive():
		_park_enemies(); _bench_except(p); _soft_reset(p)
		_place(p, -230.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
		_task_meta("站7 下冲", "先跳起，再按住下方向加冲刺")
		_set_prompt("下冲：跳起后按住 S，再按 Shift 向下冲。")
		var f := 0; var jumped := false; var dash_seen := false; var dy := 0.0; var dx := 0.0
		while _alive() and f < 60 * 8:
			f += 1
			for k in events["jump"]:
				if k["p"] == p: jumped = true
			for d in events["dash"]:
				if d["p"] == p:
					var dv := Vector2(d["dir"]); dy = dv.y; dx = dv.x
					if absf(dv.y) > 0.1: dash_seen = true
			if dash_seen: break
			await get_tree().process_frame
		if not _alive(): return false
		print("[BetterTutorial] SKILL_DOWN_DASH jumped=", jumped, " dash_dir=(", dx, ",", dy, ")")
		if jumped and dy > 0.5:
			await _flash("✓ 下冲", GOOD, 1.1); return true
		if not jumped: await _flash("先跳起来。", WARN, 1.2)
		else: await _flash("空中按住 S 再按 Shift 向下冲。", WARN, 1.4)
		await _sleep(0.25)
	return false


func _v8_adv_jump_roles() -> bool:
	var p: Player = own[1]
	_park_enemies(); _bench_except(p); _ball_stash()
	await _sleep(0.3)
	_soft_reset(p); _place(p, -180.0, -20.0, true, false); _activate(p); await _frames(4); _clear_events()
	_task_meta("站8 跳法分用", "第1步：保护跳——不张臂，蓄力跳")
	_set_prompt("保护跳：不张臂，蓄力起跳。")
	var f := 0; var protect_jump := false
	while _alive() and f < 60 * 8:
		f += 1
		for k in events["jump"]:
			if k["p"] == p and not p.is_defend:
				protect_jump = true
		if protect_jump: break
		await get_tree().process_frame
	if not _alive(): return false
	if not protect_jump:
		await _flash("保护跳：不张臂，蓄力起跳。", WARN, 1.3); return false
	await _flash("✓ 保护跳", GOOD, 0.8)
	var w := 0
	while _alive() and w < 120 and not p.is_on_floor(): w += 1; await get_tree().process_frame
	await _frames(4); _clear_events()
	_task_meta("站8 跳法分用", "第2步：拦网跳——先张臂，再蓄力跳")
	_set_prompt("拦网跳：先按 S 张臂，再蓄力起跳。")
	f = 0; var block_jump := false
	while _alive() and f < 60 * 10:
		f += 1
		for k in events["jump"]:
			if k["p"] == p and p.is_defend:
				block_jump = true
		if block_jump: break
		await get_tree().process_frame
	if not _alive(): return false
	print("[BetterTutorial] SKILL_JUMP_ROLES protect_jump=", protect_jump, " block_jump=", block_jump, " defend=", p.is_defend)
	if not block_jump:
		await _flash("拦网跳：先按 S 张臂，再蓄力起跳。", WARN, 1.4); return false
	await _flash("✓ 拦网跳", GOOD, 1.0)
	return true


# Dual-platform / input-mode adaptation (0.4.0)
# Official runtime sources:
#  - platform: GameCanvs.is_mobile_app() == OS.get_name() in {Android, iOS}
#  - touch control: GameCanvs.mobile_control.IsButtonControl (official setting
#    key "IsButtonControl", UI "按键触控"; false = drag/gesture arrow control)
#  - touch aim: mobile_control.SupportAtk (UI "辅助进攻"; false = free aim)
#  - touch auto up-dash: mobile_control.AutoUpDashOnJumpRelease
#  - PC free ball: Game.map/MouseNode.is_active_mode (F2); FreeAtk = mouse1,
#    FreeDig = mouse2 in project.godot.
#  - gamepad: last input event is joypad.
# Production never sets the optional root meta test hook below.
# ===========================================================================

const BT_TEST_ENV_META := "BTUT_TEST_INPUT_ENV"


func _bt_env() -> Dictionary:
	var root := get_tree().root if is_inside_tree() else null
	if root != null and root.has_meta(BT_TEST_ENV_META):
		var forced := str(root.get_meta(BT_TEST_ENV_META))
		match forced:
			"mobile_button_assist":
				return {"platform": "mobile", "control": "button", "aim": "assist", "auto_up": false, "sig": forced}
			"mobile_button_free":
				return {"platform": "mobile", "control": "button", "aim": "free", "auto_up": false, "sig": forced}
			"mobile_arrow_assist":
				return {"platform": "mobile", "control": "arrow", "aim": "assist", "auto_up": false, "sig": forced}
			"mobile_arrow_free":
				return {"platform": "mobile", "control": "arrow", "aim": "free", "auto_up": false, "sig": forced}
			"mobile_arrow_auto_up":
				return {"platform": "mobile", "control": "arrow", "aim": "assist", "auto_up": true, "sig": forced}
			"mobile_button_auto_up":
				return {"platform": "mobile", "control": "button", "aim": "assist", "auto_up": true, "sig": forced}
			"pc_free":
				return {"platform": "pc", "control": "keys", "aim": "free", "auto_up": false, "sig": forced}
			"pc_assist":
				return {"platform": "pc", "control": "keys", "aim": "assist", "auto_up": false, "sig": forced}
			"gamepad":
				return {"platform": "pc", "control": "gamepad", "aim": "assist", "auto_up": false, "sig": forced}
			_:
				pass
	var mobile := false
	if is_instance_valid(GameCanvs) and GameCanvs.has_method("is_mobile_app"):
		mobile = bool(GameCanvs.is_mobile_app())
	if mobile:
		var mc = GameCanvs.get("mobile_control")
		var button := false
		var assist := true
		var auto_up := false
		if mc != null and is_instance_valid(mc):
			button = bool(mc.get("IsButtonControl")) if mc.get("IsButtonControl") != null else false
			assist = bool(mc.get("SupportAtk")) if mc.get("SupportAtk") != null else true
			auto_up = bool(mc.get("AutoUpDashOnJumpRelease")) if mc.get("AutoUpDashOnJumpRelease") != null else false
		var ctrl := "button" if button else "arrow"
		var aim := "assist" if assist else "free"
		return {"platform": "mobile", "control": ctrl, "aim": aim, "auto_up": auto_up, "sig": "mobile_%s_%s_%s" % [ctrl, aim, str(auto_up)]}
	# PC
	if _bt_last_device == "gamepad":
		return {"platform": "pc", "control": "gamepad", "aim": "assist", "auto_up": false, "sig": "gamepad"}
	var free := false
	if is_instance_valid(Game) and Game.map != null:
		var mn = Game.map.get_node_or_null("MouseNode")
		if mn != null and "is_active_mode" in mn:
			free = bool(mn.get("is_active_mode"))
	return {"platform": "pc", "control": "keys", "aim": "free" if free else "assist", "auto_up": false, "sig": "pc_keys_free" if free else "pc_keys_assist"}


func _bt_mode_badge() -> String:
	var e := _bt_env()
	if e["platform"] == "mobile":
		var c := "按键" if e["control"] == "button" else "箭头滑动"
		var a := "辅助进攻" if e["aim"] == "assist" else "自由进攻"
		return "手机·%s·%s" % [c, a]
	if e["control"] == "gamepad":
		return "手柄"
	if e["aim"] == "free":
		return "电脑·自由出球（左键攻/右键传）"
	return "电脑键鼠·辅助进攻"


func _bt_key(action: String, fallback: String) -> String:
	var s := _action_key_label(action)
	if s.is_empty():
		return fallback
	# friendly long names
	match s:
		"Space":
			return "空格"
		"Left":
			return "←"
		"Right":
			return "→"
		"Up":
			return "↑"
		"Down":
			return "↓"
	return s


func _bt_render_pc(text: String, env: Dictionary) -> String:
	var s := text
	var left := _bt_key("Left1", "A")
	var right := _bt_key("Right1", "D")
	var up := _bt_key("Up1", "W")
	var defend := _bt_key("Defend1", "S")
	var k := _bt_key("DefendDig1", "K")
	var j := _bt_key("SoftAtk1", "J")
	var u := _bt_key("HeavyAtk1", "U")
	var r := _bt_key("Skill1", "R")
	var cancel := _bt_key("Cancel1", "Ctrl")
	var dash := _bt_key("Dash1", "Shift")
	var jump := _bt_key("Jump1", "空格")
	# placeholders avoid re-replacing inserted labels
	s = s.replace("Shift", "\u0001dash\u0001").replace("Ctrl", "\u0001cancel\u0001").replace("空格", "\u0001jump\u0001")
	s = s.replace("A", "\u0001left\u0001").replace("D", "\u0001right\u0001").replace("W", "\u0001up\u0001").replace("S", "\u0001defend\u0001")
	s = s.replace("K", "\u0001k\u0001").replace("J", "\u0001j\u0001").replace("U", "\u0001u\u0001").replace("R", "\u0001r\u0001")
	s = s.replace("\u0001dash\u0001", dash).replace("\u0001cancel\u0001", cancel).replace("\u0001jump\u0001", jump)
	s = s.replace("\u0001left\u0001", left).replace("\u0001right\u0001", right).replace("\u0001up\u0001", up).replace("\u0001defend\u0001", defend)
	s = s.replace("\u0001k\u0001", k).replace("\u0001j\u0001", j).replace("\u0001u\u0001", u).replace("\u0001r\u0001", r)
	return s


func _bt_touch_rules() -> Dictionary:
	# raw PC phrase -> [button mode, arrow/gesture mode, gamepad]
	return {
		"先向左：A。": ["先向左推摇杆。", "先向左推摇杆。", "左摇杆向左。"],
		"再向右：D。": ["再向右推摇杆。", "再向右推摇杆。", "左摇杆向右。"],
		"推住摇杆或按住方向键。": ["推住左侧摇杆。", "推住左侧摇杆。", "推住左摇杆。"],
		"A 向左，D 向右。": ["向左再向右推摇杆。", "向左再向右推摇杆。", "左摇杆先左后右。"],
		"按住 A 或 D 走一步。": ["推左侧摇杆走一步。", "推左侧摇杆走一步。", "推左摇杆走一步。"],
		"按住方向，再按 Shift。": ["推住摇杆，点「冲刺」键。", "推住摇杆，双击摇杆冲刺。", "推住摇杆，按冲刺键。"],
		"先按住方向，再按 Shift。": ["先推住摇杆，再点「冲刺」。", "先推住摇杆，再双击摇杆。", "先推住摇杆，再按冲刺键。"],
		"按住空格蓄力，松手起跳。": ["按住轮盘左键蓄力，松开跳。", "按住右侧屏幕蓄力，松开跳。", "按住跳跃键蓄力，松开跳。"],
		"空格多按一会儿，再松开。": ["跳跃键多按住一会儿。", "右侧屏幕多按住一会儿。", "跳跃键多按住一会儿。"],
		"按住空格，松开起跳。": ["按住轮盘左键，松开跳。", "按住右侧屏幕，松开跳。", "按住跳跃键，松开跳。"],
		"空中按住 W，再按 Shift。": ["摇杆向上推，点「冲刺」。", "空中向上双击左侧摇杆。", "摇杆向上+冲刺键。"],
		"按住 W 再按 Shift。": ["摇杆向上推，再点冲刺。", "空中向上双击摇杆。", "摇杆向上+冲刺键。"],
		"发球：K 抛球 → 蓄力跳 → D 追球 → J。": ["上键抛球→轮盘左键蓄力跳→右推追球→右滑摇杆。", "向上长滑抛球→按住右屏蓄力跳→右滑追球击球。", "抛球键→蓄力跳→右移→轻击。"],
"张臂接一：按 S 张开双臂。": ["张臂接一：点轮盘下键张开双臂。", "张臂接一：右侧向下滑张开双臂。", "张臂接一：按防守键张开双臂。"],
"先按 S 张开双臂。": ["先点轮盘下键张开双臂。", "先右侧向下滑张开双臂。", "先按防守键张开双臂。"],
"摘拦网球：对方拦回来的球，跳起按 K 摘住。": ["摘拦网球：对方拦回来的球，跳起点上方传球键摘住。", "摘拦网球：对方拦回来的球，跳起向上长滑摘住。", "摘拦网球：对方拦回来的球，跳起按慢传键摘住。"],
"跳起来，空中按 K 摘住。": ["跳起来，空中点上方传球键摘住。", "跳起来，空中向上长滑摘住。", "跳起来，空中按慢传键摘住。"],
"跳起，空中按 K 摘住。": ["跳起，空中点上方传球键摘住。", "跳起，空中向上长滑摘住。", "跳起，空中按慢传键摘住。"],
"调整攻：再跳，高点按 J 把球打回去。": ["调整攻：再跳，高点向右滑摇杆把球打回去。", "调整攻：再跳，高点向右滑把球打回去。", "调整攻：再跳，高点按轻击把球打回去。"],
		"发完回位：按住 A 后退。": ["发完回位：摇杆向左后退。", "发完回位：摇杆向左后退。", "发完回位：摇杆向左后退。"],
		"先按 K 抛球。": ["先点轮盘上键抛球。", "先向上长滑抛球。", "先按抛球键。"],
		"按 S 张臂。": ["点轮盘下键张臂。", "右侧向下滑张臂。", "按防守键张臂。"],
		"按 S 张臂让开。": ["点轮盘下键张臂让开。", "右侧向下滑让开。", "按防守键让开。"],
		"起跳拦球：按住空格，松手起跳。": ["起跳拦球：按住轮盘左键，松开跳。", "起跳拦球：按住右侧屏幕，松开跳。", "起跳拦球：按住跳跃键，松开跳。"],
		"第三拍：蓄力跳，高点按 J 过网。": ["第三拍：蓄力跳，高点向右滑摇杆。", "第三拍：蓄力跳，高点右侧向右滑。", "第三拍：蓄力跳，高点按轻击。"],
		"第三拍：J 平扣过网": ["第三拍：轻击过网", "第三拍：右滑过网", "第三拍：轻击过网"],
		"第三拍用 J 平扣。": ["第三拍向右滑摇杆平扣。", "第三拍右侧向右滑。", "第三拍按轻击。"],
		"用 J 平扣过网。": ["向右滑摇杆平扣过网。", "右侧向右滑过网。", "按轻击过网。"],
		"起跳，高点按 J。": ["起跳，高点向右滑。", "起跳，高点向右滑。", "起跳，高点按轻击。"],
		"发球到深区：K → 蓄力跳 → D → J。": ["上键抛球→蓄力跳→右推→右滑摇杆。", "向上长滑→右屏蓄力跳→右滑追球击球。", "抛球键→蓄力跳→右移→轻击。"],
		"J 平扣：蓄力跳，高点按 J。": ["平扣：蓄力跳，高点向右滑摇杆。", "平扣：蓄力跳，高点向右滑。", "平扣：蓄力跳，高点按轻击。"],
		"按 J 平扣。": ["向右滑摇杆平扣。", "右侧向右滑。", "按轻击。"],
		"高点按 J 平扣。": ["高点向右滑摇杆。", "高点右侧向右滑。", "高点按轻击。"],
		"先 J 打深": ["先右滑打深", "先右滑打深", "先轻击打深"],
		"U 压前：蓄力跳，高点按 U。": ["压前：蓄力跳，高点向右下滑摇杆。", "压前：蓄力跳，高点右侧向右下滑。", "压前：蓄力跳，高点按重击。"],
		"按 U 钉地板。": ["向右下滑摇杆钉地板。", "右侧向右下滑钉地板。", "按重击钉地板。"],
		"高点按 U 钉地板。": ["高点向右下滑摇杆。", "高点右侧向右下滑。", "高点按重击。"],
		"再 U 压前": ["再右下滑压前", "再右下滑压前", "再重击压前"],
		"探头：蓄力跳，高点按 J。": ["探头：蓄力跳，高点向右滑摇杆。", "探头：蓄力跳，高点向右滑。", "探头：蓄力跳，高点按轻击。"],
		"用 J 或 U 扣，不用 K。": ["向右或右下滑摇杆扣。", "向右或右下滑扣。", "按轻击或重击，不用慢传。"],
		"高点按 J 扣下去。": ["高点向右滑扣下去。", "高点向右滑扣下去。", "高点按轻击扣下去。"],
		"用 J 或 U 扣。": ["向右或右下斜滑扣。", "向右或右下滑扣。", "按轻击或重击。"],
		"二触攻：跳起按 J 过网。": ["二触攻：跳起向右滑摇杆。", "二触攻：跳起向右滑。", "二触攻：跳起按轻击。"],
		"高球：跳 → W+Shift 上冲 → J。": ["高球：跳→摇杆向上+冲刺→向右滑摇杆。", "高球：跳→上冲→右滑。", "高球：跳→上冲→轻击。"],
		"跳起，W+Shift 上冲够球。": ["摇杆向上+冲刺够球。", "空中向上双击摇杆够球。", "上方向+冲刺键够球。"],
		"跳传：跳起，空中按 K。": ["跳传：轮盘左键跳，空中点传球键。", "跳传：右屏跳，空中向上长滑。", "跳传：跳跃后按慢传键。"],
		"跳起，空中按 K。": ["跳起，空中点上方传球键。", "跳起，空中向上长滑。", "跳起，空中按慢传键。"],
		"跳起来，空中按 K。": ["跳起来，空中点上方传球键。", "跳起来，空中向上长滑。", "跳起来，空中按慢传键。"],
		"第一板：蓄力跳，高点按 J。": ["第一板：蓄力跳，高点向右滑摇杆。", "第一板：蓄力跳，高点向右滑。", "第一板：蓄力跳，高点按轻击。"],
		"按 J 扣出去。": ["向右滑摇杆扣出去。", "右侧向右滑扣出去。", "按轻击扣出去。"],
		"蓄力跳，高点按 J。": ["蓄力跳，高点向右滑。", "蓄力跳，高点向右滑。", "蓄力跳，高点按轻击。"],
		"第一板：跳起按 J": ["第一板：跳起右滑", "第一板：跳起右滑", "第一板：跳起轻击"],
		"补扣：再跳，高点按 J。": ["补扣：再跳，高点向右滑摇杆。", "补扣：再跳，高点向右滑。", "补扣：再跳，高点按轻击。"],
		"再跳，高点按 J。": ["再跳，高点向右滑。", "再跳，高点向右滑。", "再跳，高点按轻击。"],
		"调整攻：再跳，高点按 J。": ["调整攻：再跳，高点向右滑摇杆。", "调整攻：再跳，高点向右滑。", "调整攻：再跳，高点按轻击。"],
		"正常速度考核：蓄力跳，高点按 J。": ["正常速度考核：蓄力跳，高点向右滑。", "正常速度考核：蓄力跳，高点向右滑。", "正常速度考核：蓄力跳，高点按轻击。"],
		"慢动作：看准来球，高点按 J。": ["慢动作：看准来球，高点向右滑。", "慢动作：看准来球，高点向右滑。", "慢动作：看准来球，高点按轻击。"],
		"用 J 顶回去，不用 K。": ["向右滑顶回去，不用传球。", "向右滑顶回去，不用上滑。", "按轻击顶回去，不用慢传。"],
		"高点按 J 顶回去。": ["高点向右滑顶回去。", "高点向右滑顶回去。", "高点按轻击顶回去。"],
		"脚本喂回 → 再跳按 J": ["脚本喂回 → 再跳右滑", "脚本喂回 → 再跳右滑", "脚本喂回 → 再跳轻击"],
		"正常速度考核：蓄力跳，空中按技能键 R。": ["正常速度考核：蓄力跳，空中点技能键。", "正常速度考核：蓄力跳，空中向左下滑。", "正常速度考核：蓄力跳，空中按技能键。"],
		"正常速度考核：蓄力跳，空中按跳跃键或 R。": ["正常速度考核：蓄力跳，空中点技能或再按跳跃。", "正常速度考核：蓄力跳，空中左下滑或再点右屏。", "正常速度考核：蓄力跳，空中技能或跳跃键。"],
		"正常速度考核：蓄力跳，空中再按跳跃键。": ["正常速度考核：蓄力跳，空中再按一次跳跃键。", "正常速度考核：蓄力跳，空中再点一下右侧屏幕。", "正常速度考核：蓄力跳，空中再按跳跃键。"],
		"蓄力跳；空中按技能键 R 开完美拦网（不用改设置）。": ["蓄力跳；空中点「技能」键开完美拦网。", "蓄力跳；空中右侧向左下滑开技能。", "蓄力跳；空中按技能键开完美拦网。"],
		"蓄力跳；空中按跳跃键或技能键 R 开完美拦网。": ["蓄力跳；空中点「技能」或再按跳跃。", "蓄力跳；空中左下滑或再点右屏。", "蓄力跳；空中技能或跳跃键。"],
		"蓄力跳；空中再按跳跃键开完美拦网。": ["蓄力跳；空中再按一次「跳跃」键。", "蓄力跳；空中再点一下右侧屏幕。", "蓄力跳；空中再按跳跃键。"],
		"再按技能键 R 开窗。": ["再点技能键开窗。", "再向左下滑开技能。", "再按技能键开窗。"],
		"空中再按跳跃键开窗。": ["空中再按一次跳跃键开窗。", "空中再点一下右侧屏幕。", "空中再按跳跃键开窗。"],
		"蓄力跳 → 空中技能键 R": ["蓄力跳 → 空中技能键", "蓄力跳 → 空中向左下滑", "蓄力跳 → 空中技能键"],
		"蓄力跳 → 跳跃键或 R": ["蓄力跳 → 跳跃键或技能", "蓄力跳 → 右屏或左下滑", "蓄力跳 → 跳跃或技能"],
		"蓄力跳 → 空中跳跃键": ["蓄力跳 → 空中跳跃键", "蓄力跳 → 空中再点右屏", "蓄力跳 → 空中跳跃键"],
		"保护站位：按住 A 退到后场。": ["保护站位：摇杆向左退到后场。", "保护站位：摇杆向左退到后场。", "保护站位：摇杆向左退到后场。"],
		"按住 A 退到后场。": ["摇杆向左退到后场。", "摇杆向左退到后场。", "摇杆向左退到后场。"],
		"对按 1 · 错按 2": ["点下方「对」或「错」", "点下方「对」或「错」", "选下方「对」或「错」"],
		"背传：按住 Ctrl，再按 K。": ["背传替代：点轮盘快传键前传。", "背传：右侧向左上长滑。", "背传：取消键+慢传键。"],
		"按住 Ctrl 再按 K。": ["点轮盘快传键。", "右侧向左上长滑。", "取消键+慢传键。"],
		"按住 Ctrl，再按 K。": ["按住快传键。", "右侧向左上长滑。", "取消键+慢传键。"],
		"挑球：按住 Ctrl，再按 U。": ["挑球：跳起，右侧摇杆向上直拖。", "挑球：跳起，先右下再拖右上松手。", "挑球：取消键+重击键。"],
		"按住 Ctrl 再按 U。": ["摇杆向上直拖。", "先右下再拖右上松手。", "取消键+重击键。"],
		"用 U 挑球，不用慢传键。": ["摇杆向上直拖挑高。", "先右下再拖右上挑高。", "取消键+重击键挑高。"],
		"跳起高点，按住 Ctrl 按 U。": ["跳起高点，摇杆向上直拖。", "跳起高点，先右下再拖右上。", "跳起高点，取消键+重击键。"],
		"假动作：按住 Ctrl，再按 J。": ["假动作：跳起，摇杆向右上斜拖。", "假动作：跳起，先右下再拖直上松手。", "假动作：取消键+轻击键。"],
		"按住 Ctrl 再按 J。": ["摇杆向右上斜拖。", "先右下再拖直上松手。", "取消键+轻击键。"],
		"用 J 平快传，不用慢传键。": ["摇杆向右上斜拖传平快球。", "先右下再拖直上松手。", "取消键+轻击键。"],
		"跳起高点，按住 Ctrl 按 J。": ["跳起高点，摇杆向右上斜拖。", "跳起高点，先右下再拖直上。", "跳起高点，取消键+轻击键。"],
		"摘拦网球：按住跳跃蓄能，等队友攻球被拦回。": ["摘拦网球：按住跳跃键蓄能，等队友攻球被拦回。", "摘拦网球：按住右侧屏幕蓄能，等队友攻球被拦回。", "摘拦网球：按住跳跃键蓄能，等队友攻球被拦回。"],
		"按住跳跃蓄能，等队友攻球被拦回。": ["按住跳跃键蓄能，等队友攻球被拦回。", "按住右侧屏幕蓄能，等队友攻球被拦回。", "按住跳跃键蓄能，等队友攻球被拦回。"],
		"跳起！松开跳跃，空中按 K 摘住拦回球。": ["跳起！松开跳跃，空中点上方传球键摘住拦回球。", "跳起！松开跳跃，空中向上长滑摘住拦回球。", "跳起！松开跳跃，空中按慢传键摘住拦回球。"],
		"调整攻：追球起跳，高点按 J 把球打回去。": ["调整攻：追球起跳，高点按轻击把球打回去。", "调整攻：追球起跳，高点向右滑把球打回去。", "调整攻：追球起跳，高点按轻击把球打回去。"],
		"冲刺扣：按住 D 再按 Shift 冲刺，接着蓄力跳按 J。": ["冲刺扣：推住右摇杆点「冲刺」，接着按住跳跃键蓄力，高点按轻击。", "冲刺扣：向右推摇杆并双击冲刺，接着按住右屏蓄力，高点向右滑。", "冲刺扣：推右摇杆按冲刺键，接着蓄力跳按轻击。"],
		"按住 D 再按 Shift 冲刺，接着蓄力跳按 J。": ["推住右摇杆点「冲刺」，接着蓄力跳按轻击。", "向右推摇杆并双击冲刺，接着蓄力跳向右滑。", "推右摇杆按冲刺键，接着蓄力跳按轻击。"],
		"先按住 D 再按 Shift 冲刺。": ["先推住右摇杆，再点「冲刺」键。", "先向右推摇杆，再双击冲刺。", "先推右摇杆，再按冲刺键。"],
		"向球的方向冲刺。": ["向球的方向点「冲刺」键。", "向球的方向双击冲刺。", "向球的方向按冲刺键。"],
		"助跑扣：按住 D 跑近球，再蓄力跳按 J。": ["助跑扣：推住右摇杆跑近球，再按住跳跃键蓄力，高点按轻击。", "助跑扣：向右推摇杆跑近球，再按住右屏蓄力，高点向右滑。", "助跑扣：推右摇杆跑近球，再蓄力跳按轻击。"],
		"提前起跳：蓄满力先跳起，高点按 J 扣球。": ["提前起跳：蓄满力先跳起，高点按轻击扣球。", "提前起跳：蓄满力先跳起，高点向右滑扣球。", "提前起跳：蓄满力先跳起，高点按轻击扣球。"],
		"二触早攻：提前蓄力跳起，高点按 J 直接打第二触。": ["二触早攻：提前蓄力跳起，高点按轻击直接打第二触。", "二触早攻：提前蓄力跳起，高点向右滑直接打第二触。", "二触早攻：提前蓄力跳起，高点按轻击直接打第二触。"],
		"提前蓄力跳起，高点按 J 打第二触。": ["提前蓄力跳起，高点按轻击打第二触。", "提前蓄力跳起，高点向右滑打第二触。", "提前蓄力跳起，高点按轻击打第二触。"],
		"提前蓄力跳起，高点按 J。": ["提前蓄力跳起，高点按轻击。", "提前蓄力跳起，高点向右滑。", "提前蓄力跳起，高点按轻击。"],
		"低球调整：球很低也别等，蓄力跳高点按 J 压过网。": ["低球调整：球很低也别等，蓄力跳高点按轻击压过网。", "低球调整：球很低也别等，蓄力跳高点向右滑压过网。", "低球调整：球很低也别等，蓄力跳高点按轻击压过网。"],
		"球很低也别等，蓄力跳高点按 J 压过网。": ["球很低也别等，蓄力跳高点按轻击压过网。", "球很低也别等，蓄力跳高点向右滑压过网。", "球很低也别等，蓄力跳高点按轻击压过网。"],
		"第1轮保护：按住 A 退到左后场，按 S 张臂。": ["第1轮保护：推住左摇杆退到左后场，点轮盘下键张臂。", "第1轮保护：向左推摇杆退到左后场，右侧向下滑张臂。", "第1轮保护：推左摇杆退到左后场，按防守键张臂。"],
		"第2轮保护：按住 D 到中路后场，保持张臂。": ["第2轮保护：推住右摇杆到中路后场，保持张臂。", "第2轮保护：向右推摇杆到中路后场，保持张臂。", "第2轮保护：推右摇杆到中路后场，保持张臂。"],
		"第3轮保护：按住 D 到右后场，保持张臂。": ["第3轮保护：推住右摇杆到右后场，保持张臂。", "第3轮保护：向右推摇杆到右后场，保持张臂。", "第3轮保护：推右摇杆到右后场，保持张臂。"],
		"按住 A 退到左后场。": ["推住左摇杆退到左后场。", "向左推摇杆退到左后场。", "推左摇杆退到左后场。"],
		"按 S 张臂保护。": ["点轮盘下键张臂保护。", "右侧向下滑张臂保护。", "按防守键张臂保护。"],
		"保持张臂保护。": ["保持张臂保护。", "保持张臂保护。", "保持张臂保护。"],
		"按住 D 到中路后场。": ["推住右摇杆到中路后场。", "向右推摇杆到中路后场。", "推右摇杆到中路后场。"],
		"按住 D 到右后场。": ["推住右摇杆到右后场。", "向右推摇杆到右后场。", "推右摇杆到右后场。"],
		"空中横移：跳起后按住 D 向右追球，高点按 J。": ["空中横移：跳起后推住右摇杆向右追球，高点按轻击。", "空中横移：跳起后向右推摇杆追球，高点向右滑。", "空中横移：跳起后推右摇杆追球，高点按轻击。"],
		"落地再起：先跳一次，落地马上再跳，第二跳高点按 J。": ["落地再起：先跳一次，落地马上再跳，第二跳高点按轻击。", "落地再起：先跳一次，落地马上再跳，第二跳高点向右滑。", "落地再起：先跳一次，落地马上再跳，第二跳高点按轻击。"],
		"先跳一次，落地马上再跳，第二跳高点按 J。": ["先跳一次，落地马上再跳，第二跳高点按轻击。", "先跳一次，落地马上再跳，第二跳高点向右滑。", "先跳一次，落地马上再跳，第二跳高点按轻击。"],
		"落地马上再跳一次，再按 J。": ["落地马上再跳一次，再按轻击。", "落地马上再跳一次，再向右滑。", "落地马上再跳一次，再按轻击。"],
		"下冲：跳起后按住 S，再按 Shift 向下冲。": ["下冲：跳起后按住下方向，再点「冲刺」键向下冲。", "下冲：跳起后向下推摇杆，再双击冲刺向下冲。", "下冲：跳起后按下方向，再按冲刺键向下冲。"],
		"空中按住 S 再按 Shift 向下冲。": ["空中按住下方向，再点「冲刺」键向下冲。", "空中推住下方向，再双击冲刺向下冲。", "空中按住下方向，再按冲刺键向下冲。"],
		"拦网跳：先按 S 张臂，再蓄力起跳。": ["拦网跳：先点轮盘下键张臂，再蓄力起跳。", "拦网跳：右侧向下滑张臂，再蓄力起跳。", "拦网跳：先按防守键张臂，再蓄力起跳。"],
		"保护跳：不张臂，蓄力起跳。": ["保护跳：不张臂，按住跳跃键蓄力起跳。", "保护跳：不张臂，按住右屏蓄力起跳。", "保护跳：不张臂，按住跳跃键蓄力起跳。"],
	}


func _bt_render_touch(text: String, env: Dictionary) -> String:
	var s := text
	var btn: bool = str(env["control"]) == "button"
	var pad: bool = str(env["control"]) == "gamepad"
	# Mode-specific alternatives / overrides first.
	if env.get("auto_up", false):
		if s == "空中按住 W，再按 Shift。":
			return "松开跳跃会自动上冲。"
		if s == "按住 W 再按 Shift。":
			return "松开跳跃即可上冲。"
	if btn and env["aim"] == "free":
		match s:
			"挑球：按住 Ctrl，再按 U。":
				return "挑球替代：点轮盘上方垫高键起高球。"
			"按住 Ctrl 再按 U。":
				return "点轮盘上方垫高键起高球。"
			"用 U 挑球，不用慢传键。":
				return "点轮盘上方垫高键起高球。"
			"跳起高点，按住 Ctrl 按 U。":
				return "跳起高点，点轮盘上方垫高键。"
			"✓ 挑球成功": return "✓ 替代高球成功"
			"假动作：按住 Ctrl，再按 J。":
				return "假动作替代：点轮盘快传键。"
			"按住 Ctrl 再按 J。":
				return "点轮盘快传键。"
			"用 J 平快传，不用慢传键。":
				return "点轮盘快传键平快传。"
			"跳起高点，按住 Ctrl 按 J。":
				return "跳起高点，点轮盘快传键。"
			"✓ 假动作成功": return "✓ 替代快传成功"
			_:
				pass
	if btn:
		# button mode has no Cancel button: back set has a labelled substitute
		match s:
			"✓ 背传成功": return "✓ 替代传球成功"
			_:
				pass
	var rules := _bt_touch_rules()
	for raw in rules.keys():
		if s.find(raw) >= 0:
			var arr: Array = rules[raw]
			var repl: String = str(arr[2] if pad else (arr[0] if btn else arr[1]))
			s = s.replace(raw, repl)
	s = s.replace("摇杆向左 退", "摇杆向左退")
	# Safety fallback: no raw PC key names may survive in touch/pad text.
	var fallback := [
		["按住空格蓄力，松手起跳。", "按住跳跃蓄力，松开跳。"],
		["空格", "跳跃"], ["Shift", "冲刺"], ["Ctrl", "取消"],
		["按技能键 R", "按技能键"], ["技能键 R", "技能键"],
		["按 A", "向左推摇杆"], ["按 D", "向右推摇杆"], ["按住 A", "摇杆向左"], ["A", "左"], ["D", "右"], ["W", "上"],
		["按 J", "出球"], ["按 U", "重击"], ["按 K", "传球"], ["按 S", "张臂"],
		["J", "轻击"], ["U", "重击"], ["K", "传球"], ["S", "防守"], ["R", "技能"],
	]
	for pair in fallback:
		s = s.replace(pair[0], pair[1])
	return s


func _bt_render(text: String) -> String:
	if text.is_empty():
		return text
	var e := _bt_env()
	if e["platform"] == "mobile" or e["control"] == "gamepad":
		return _bt_render_touch(text, e)
	return _bt_render_pc(text, e)
