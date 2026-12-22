extends Node
## BetterTutorial 0.3.0 shared tutorial runtime.
## Three appended offline Stage cards: BasicOps_v3 / BasicSkills_v3 / Advanced_v3 (new IDs, old stars inert).

const TITLES := {
	"Tutor01_BasicOps_v3": {"no": "22", "name": "基础操作", "hint": "移动 / 发球 / 接传扣 / 普通拦网 / 规则"},
	"Tutor02_BasicSkills_v3": {"no": "23", "name": "基础技巧", "hint": "落点 / 探头 / 二触攻 / 高球上冲 / 配合"},
	"Tutor03_Advanced_v3": {"no": "24", "name": "进阶技巧", "hint": "补扣 / 空摘调整攻 / 弹反 / 完美拦网"},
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
var _fb_token := 0

var events := {"dig": [], "atk": [], "jump": [], "dash": [], "window": [], "result": [], "defend": []}
var fall_history: Array = []
var _release_on_dig := false
var _release_on_atk := false

var _active: Player = null
var _flags_saved := false
var _flags_restored := false
var _prev_skip := false
var _prev_score_change := true
var _prev_can_add_1 := true
var _prev_can_add_2 := true
var _done := false
var _entered := false
var _task_done := 0
var _task_total := 0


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
	_set_meta("本地离线教学关（BetterTutorial 0.3.0）")
	await _sleep(0.25)
	await _prepare_session()
	if not is_instance_valid(self) or _done:
		return
	_entered = true
	print("[BetterTutorial] ENTER level=", level_id, " version=", Game.version, " own=", own.size())
	match level_id:
		"Tutor01_BasicOps_v3":
			await _v3_run_basic_ops()
		"Tutor02_BasicSkills_v3":
			await _v3_run_basic_skills()
		"Tutor03_Advanced_v3":
			await _v3_run_advanced()
		_:
			await _finish(true)


func _exit_tree() -> void:
	_restore_flags()
	_ui_layer_free()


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


func _set_title() -> void:
	if is_instance_valid(title_label):
		title_label.text = "三关教学营 ｜ %s %s ｜ 本地离线中文教学" % [info.get("no", "?"), info.get("name", "")]


func _set_prompt(text: String) -> void:
	if is_instance_valid(main_label):
		main_label.text = text


func _set_meta(text: String) -> void:
	if is_instance_valid(meta_label):
		meta_label.text = text


func _flash(msg: String, color: Color = GOOD, dur: float = 1.8) -> void:
	if not is_instance_valid(feedback_label):
		return
	_fb_token += 1
	var token := _fb_token
	feedback_label.add_theme_color_override("font_color", color)
	feedback_label.text = msg
	await _sleep(dur)
	if token == _fb_token and is_instance_valid(feedback_label):
		feedback_label.text = ""


func _clear_feedback() -> void:
	_fb_token += 1
	if is_instance_valid(feedback_label):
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
	if is_instance_valid(Game):
		Game.skip_fall_delay = _prev_skip
		Game.time_scale = 1.0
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
	_release_on_dig = false
	_release_on_atk = false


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
	print("[BetterTutorial] EV pb_window=", active, " p=", p.player_name)
	events["window"].append({"p": p, "active": active})


func _on_pb_result(success: bool, p: Player) -> void:
	print("[BetterTutorial] EV pb_result=", success, " p=", p.player_name)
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
	var res := {"ok": false, "kind": "idle", "type": -1, "x": 0.0, "value": 0}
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
	_set_prompt("现在换你弹反：这是一颗定点高速训练球（速度已超过 1500）。别用 K 垫——按住空格蓄力，松手起跳，在空中高点按 J 攻球动作把它弹起来！")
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
		# keep the native speed >1500 property (needed by the parry branch) while
		# the player practices the real jump + J contact; ball drag would otherwise
		# drop a travelling ball below 1500 before it reaches the novice's strike zone.
		_hold_ball(Vector2(-360.0, -250.0), 1, Game.teams[2], shooter)
		ball.velocity = Vector2(-1700.0, -260.0)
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
	_set_prompt("站4 高速弹反：这是一颗定点高速训练球（速度已超过 1500）。别用 K 垫——按住空格蓄力，松手起跳，在空中高点按 J 攻球动作把它弹起来！")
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
		ball.velocity = Vector2(-1700.0, -260.0)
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
	if not _v3_quiz_wait:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = int(event.physical_keycode)
		if kc == 0:
			kc = int(event.keycode)
		if kc == KEY_1:
			_v3_quiz_answer = 1
			_v3_quiz_wait = false
		elif kc == KEY_2:
			_v3_quiz_answer = 2
			_v3_quiz_wait = false


# ---- shared v3 helpers ----
func _v3_attack_feed(p: Player, x: float, ball_pos: Vector2, hit_times: int, max_wait: int = 720, check_land: bool = true) -> Dictionary:
	var res := {"ok": false, "kind": "idle", "type": -1, "x": 0.0, "value": 0}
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
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_place(p, -430.0, -20.0, true, false)
	_activate(p)
	_clear_events()
	_task_meta("站1 移动与冲刺")
	_set_prompt("A 向左，D 向右。")
	var start_x: float = p.global_position.x
	var left := false
	var right := false
	var f := 0
	var hinted := false
	while _alive() and not (left and right):
		var dx: float = p.global_position.x - start_x
		if dx < -40.0:
			left = true
		if dx > 40.0:
			right = true
		f += 1
		if not hinted and f > 360:
			hinted = true
			await _flash("按住 A 或 D 走一步。", SOFT, 1.8)
		await get_tree().process_frame
	if not _alive():
		return false
	await _flash("✓ 移动通过", GOOD, 0.9)
	_clear_events()
	_set_prompt("按住方向，再按 Shift。")
	f = 0
	hinted = false
	while _alive() and events["dash"].is_empty():
		f += 1
		if not hinted and f > 320:
			hinted = true
			await _flash("先按住方向，再按 Shift。", SOFT, 1.8)
		await get_tree().process_frame
	await _flash("✓ 冲刺通过", GOOD, 1.0)
	return _alive()


func _v3_basic_jump_updash() -> bool:
	var p: Player = own[0]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站2 蓄力跳与空中上冲")
	while _alive():
		_place(p, -430.0, -20.0, true, false)
		_activate(p)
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
		await _flash("✓ 蓄力跳", GOOD, 0.7)
		_clear_events()
		_set_prompt("空中按住 W，再按 Shift。")
		f = 0
		var up_dashed := false
		hinted = false
		while _alive() and f < 260:
			for e in events["dash"]:
				if e["p"] == p and (e["dir"] as Vector2).y < -0.1:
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
	_task_meta("站4 接发与二传", "先垫高")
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
				await _flash("✓ 垫起", GOOD, 0.9)
			else:
				await _flash("用 K 垫高。", WARN, 1.2)
		else:
			await _flash("按 K 垫高。", WARN, 1.2)
		if not got:
			await _sleep(0.25)
	if not _alive():
		return false
	await _sleep(0.25)
	_task_meta("站4 接发与二传", "再传高")
	_set_prompt("二传：按 K 把球传高。")
	got = false
	while _alive() and not got:
		var r: Dictionary = await _second_touch_attempt(p)
		if not _alive():
			return false
		if r["ok"] and int(r["type"]) == 0:
			got = true
			await _flash("✓ 传高", GOOD, 0.9)
		else:
			await _flash("用 K 把球传高。", WARN, 1.2)
			await _sleep(0.25)
	return _alive()


func _v3_basic_normal_block() -> bool:
	var p: Player = own[1]
	_bench_except(p)
	_park_enemies()
	_ball_stash()
	_task_meta("站5 张臂与普通拦网")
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
	_task_meta("站6 三拍过网", "第一拍：K 垫高")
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
	_task_meta("站6 三拍过网", "第二拍：K 传高")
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
	_task_meta("站6 三拍过网", "第三拍：J 平扣过网")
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
			if a["p"] == p2 and int(a["type"]) == 1:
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
		if r["ok"] and int(r["type"]) == 1 and float(r["x"]) >= 450.0 and float(r["x"]) <= 900.0:
			done = true
			await _flash("✓ 落点深区", GOOD, 1.0)
		elif r["kind"] == "dig":
			await _flash("按 J 平扣。", WARN, 1.2)
		elif r["ok"] and int(r["type"]) == 1 and float(r["x"]) > 0.0 and float(r["x"]) < 450.0:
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
		if r["ok"] and int(r["type"]) == 2 and float(r["x"]) > 0.0 and float(r["x"]) < 600.0:
			done = true
			await _flash("✓ 压前成功", GOOD, 1.0)
		elif r["kind"] == "dig":
			await _flash("按 U 钉地板。", WARN, 1.2)
		elif r["ok"] and int(r["type"]) == 2 and float(r["x"]) > 0.0 and float(r["x"]) >= 600.0:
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
		if r["ok"] and int(r["type"]) in [1, 2] and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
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
	_task_meta("站4 二触攻")
	_set_prompt("二触攻：跳起按 J 过网。")
	await _sleep(0.6)
	while _alive():
		var r: Dictionary = await _v3_attack_feed(p, -260.0, Vector2(-260.0, -250.0), 1, 720, true)
		if not _alive():
			return false
		if r["ok"] and int(r["type"]) in [1, 2] and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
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
		if r["ok"] and int(r["type"]) in [1, 2] and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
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
	_task_meta("站1 补扣", "第一板：跳起按 J")
	_set_prompt("第一板：蓄力跳，高点按 J。")
	await _sleep(0.6)
	while _alive():
		await _wait_attack_ready(p)
		var r1: Dictionary = await _v3_attack_feed(p, -220.0, Vector2(-220.0, -250.0), 0, 720, false)
		if not _alive():
			return false
		if r1["ok"] and int(r1["type"]) in [1, 2]:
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
		if r2["ok"] and int(r2["type"]) in [1, 2] and float(r2["x"]) > 0.0 and float(r2["x"]) <= 900.0:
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


func _v3_adv_air_adjust() -> bool:
	var setter: Player = own[0]
	var attacker: Player = own[2]
	_bench_except(setter)
	_park_enemies()
	_ball_stash()
	_task_meta("站2 空摘调整攻", "先空摘")
	_set_prompt("空摘：跳起，空中按 K。")
	await _sleep(0.6)
	var picked := false
	while _alive() and not picked:
		_park_enemies()
		_bench_except(setter)
		_soft_reset(setter)
		_place(setter, -300.0, -20.0, true, false)
		_activate(setter)
		await _frames(3)
		_clear_events()
		_hold_ball(Vector2(-300.0, -330.0), 1, Game.teams[1])
		_release_on_dig = true
		var f := 0
		while _alive() and f < 260 and events["dig"].is_empty():
			f += 1
			await get_tree().process_frame
		if not _alive():
			return false
		if not events["dig"].is_empty():
			var e = events["dig"][0]
			print("[BetterTutorial] AIR_PICK py=", int(float(e.get("py", setter.global_position.y))))
			if e["p"] == setter and int(e["type"]) == 0 and float(e.get("py", setter.global_position.y)) < -50.0:
				picked = true
				await _flash("✓ 空摘", GOOD, 0.9)
			else:
				await _flash("跳起来，空中按 K。", WARN, 1.3)
		else:
			await _flash("跳起，空中按 K。", WARN, 1.2)
		if not picked:
			await _sleep(0.25)
	if not _alive():
		return false
	await _sleep(0.25)
	_task_meta("站2 空摘调整攻", "再打：调整攻")
	_set_prompt("调整攻：再跳，高点按 J。")
	while _alive():
		await _wait_attack_ready(attacker)
		var r: Dictionary = await _v3_attack_feed(attacker, -200.0, Vector2(-200.0, -260.0), 2, 720, true)
		if not _alive():
			return false
		if r["ok"] and int(r["type"]) in [1, 2] and float(r["x"]) > 0.0 and float(r["x"]) <= 900.0:
			await _flash("✓ 空摘调整攻成功", GOOD, 1.1)
			return true
		if r["kind"] == "dig":
			await _flash("用 J 或 U 扣。", WARN, 1.2)
		elif r["ok"]:
			await _flash("出界，再收一点。", WARN, 1.3)
		else:
			await _flash("再跳，高点按 J。", WARN, 1.2)
		await _wait_attack_ready(attacker)
		await _sleep(0.25)
	return false


func _v3_adv_parry() -> bool:
	var attacker: Player = own[2]
	var shooter: Player = enemy[0]
	_bench_except(attacker)
	_park_enemies()
	_task_meta("站3 高速弹反")
	_set_prompt("高速球：蓄力跳，高点按 J。")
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
		ball.velocity = Vector2(-1700.0, -260.0)
		ball.stop = false
		ball.set_physics_process(false)
		ball.update_target_pos()
		_release_on_atk = true
		print("[BetterTutorial] PARRY_BALL speed=", int(ball.speed), " frozen=", not ball.is_physics_processing())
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
			await _flash("✓ 弹反成功", GOOD, 1.2)
			return true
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


func _v3_adv_perfect_block() -> bool:
	var blocker: Player = own[1]
	_bench_except(blocker)
	_park_enemies()
	_ball_stash()
	_task_meta("站4 完美拦网", _v3_pb_meta())
	_set_prompt(_v3_pb_prompt())
	if _pb_mode == "blocked":
		return false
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
			await _flash("✓ 完美拦网", GOOD, 1.3)
			return true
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
