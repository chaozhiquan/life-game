extends Node2D
## World: 街道 + 4 个室内场景 / 移动 / 互动 / 剧情推进 / 工作循环 / HUD

signal exit_to_menu

const PlayerScene := preload("res://scripts/Player.gd")
const NPCScene := preload("res://scripts/NPC.gd")
const JoystickScene := preload("res://scripts/Joystick.gd")
const DialogueUIScene := preload("res://scripts/DialogueUI.gd")
const PhoneScene := preload("res://scripts/Phone.gd")
const SettingsPanelScene := preload("res://scripts/SettingsPanel.gd")
const AmbienceScene := preload("res://scripts/Ambience.gd")
const WalkerScene := preload("res://scripts/Walker.gd")

const STREET_W := 2352.0
const STREET_GROUND := 868.0
const ROOM_GROUND := 562.0
const ROOM_BACK_Y := 478.0 # 房间里能往后走到的最里侧
const ROOM_FRONT_Y := 602.0 # 房间里能往前走到的最外侧
## 家具前沿：[x 起, x 止, 最里能到的 y]——人在家具前只能走到前沿，不能踩上去
const ROOM_WALLS := {
	"home": [[190.0, 575.0, 520.0], [585.0, 905.0, 505.0]],
	"station": [[250.0, 1080.0, 520.0], [1000.0, 1152.0, 500.0]],
	"restaurant": [[165.0, 450.0, 545.0], [600.0, 925.0, 545.0], [970.0, 1152.0, 520.0]],
	"store": [[0.0, 500.0, 520.0], [360.0, 760.0, 530.0]],
}
const STREET_DOORS := [
	{"area": "store", "x": 330.0, "label": "便利店"},
	{"area": "restaurant", "x": 735.0, "label": "老李餐馆"},
	{"area": "station", "x": 1505.0, "label": "外卖站"},
	{"area": "home", "x": 2060.0, "label": "出租屋"},
]
const DELIVERY_DOORS := [
	{"x": 1150.0, "name": "梧桐巷口的住户家"},
	{"x": 1780.0, "name": "河畔小区的住户家"},
	{"x": 2180.0, "name": "吴奶奶家"},
]
const ROOM_ART := {
	"home": "res://assets/scenes_art/interior_home.webp",
	"station": "res://assets/scenes_art/interior_station.webp",
	"restaurant": "res://assets/scenes_art/interior_restaurant.webp",
	"store": "res://assets/scenes_art/interior_store.webp",
}
const NPC_ART := {
	"wangshu": "res://assets/sprites/char_wangshu.png",
	"liushen": "res://assets/sprites/char_liushen.png",
	"laoli": "res://assets/sprites/char_laoli.png",
	"xiaoyu": "res://assets/sprites/char_xiaoyu.png",
	"chenmo": "res://assets/sprites/char_chenmo.png",
}

var _area_root: Node2D
var _camera: Camera2D
var _player: Node2D
var _dlg: CanvasLayer
var _phone: CanvasLayer
var _hud_layer: CanvasLayer
var _fade: ColorRect
var _stats_lb: Label
var _obj_lb: Label
var _interact_btn: Button
var _phone_btn: Button
var _phone_badge: Label
var _toast_lb: Label
var _online_lb: Label
var _fat_t: float = 0.0
var _drain_t: float = 0.0
var _rec_t: float = 0.0
var _joy: Control
var _menu_panel: PanelContainer
var _settings_panel: PanelContainer
var _interactables: Array = []
var _current: Dictionary = {}
var _npcs: Dictionary = {}
var _scooter_node: Node2D
var _scooter_wheels: Array = []
var _scooter_active: bool = false
var _scooter_wait: float = 5.0
var _deliver_marker: Node2D
var _busy: bool = false
var _toast_t: float = 0.0
var _float_y: float = 0.0

func _ready() -> void:
	_camera = Camera2D.new()
	_camera.position = Vector2(576, 690)
	add_child(_camera)
	_camera.make_current()
	_area_root = Node2D.new()
	add_child(_area_root)
	_player = PlayerScene.new()
	_build_hud()
	_dlg = DialogueUIScene.new()
	add_child(_dlg)
	_dlg.finished.connect(_on_dialogue_finished)
	_dlg.dlg_event.connect(_on_dialogue_event)
	_dlg.fx_applied.connect(_on_fx_applied)
	_phone = PhoneScene.new()
	add_child(_phone)
	GS.stats_changed.connect(_refresh_hud)
	GS.phone_changed.connect(_refresh_phone_badge)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 60
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)

# ---------------- HUD ----------------

func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 122
	top.add_theme_stylebox_override("panel", UITheme.panel(UITheme.INK_FADE, 0, 0.0))
	_hud_layer.add_child(top)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	top.add_child(vb)
	_stats_lb = Label.new()
	_stats_lb.add_theme_font_size_override("font_size", 23)
	vb.add_child(_stats_lb)
	_obj_lb = Label.new()
	_obj_lb.add_theme_font_size_override("font_size", 21)
	_obj_lb.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	vb.add_child(_obj_lb)
	_online_lb = Label.new()
	_online_lb.add_theme_font_size_override("font_size", 20)
	vb.add_child(_online_lb)
	var menu_btn := Button.new()
	menu_btn.text = "菜单"
	menu_btn.add_theme_font_size_override("font_size", 22)
	UITheme.style_button(menu_btn, Color(0.15, 0.19, 0.26, 0.88), 12)
	menu_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_btn.offset_left = -110
	menu_btn.offset_right = -16
	menu_btn.offset_top = 100
	menu_btn.offset_bottom = 148
	menu_btn.pressed.connect(_toggle_menu)
	_hud_layer.add_child(menu_btn)
	_joy = JoystickScene.new()
	_joy.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy.offset_left = 26
	_joy.offset_top = -286
	_joy.offset_right = 306
	_joy.offset_bottom = -26
	_hud_layer.add_child(_joy)
	_interact_btn = Button.new()
	_interact_btn.add_theme_font_size_override("font_size", 26)
	UITheme.style_primary(_interact_btn, 16)
	_interact_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_interact_btn.offset_left = -300
	_interact_btn.offset_right = -26
	_interact_btn.offset_top = -108
	_interact_btn.offset_bottom = -26
	_interact_btn.visible = false
	_interact_btn.pressed.connect(_on_interact_pressed)
	_hud_layer.add_child(_interact_btn)
	_phone_btn = Button.new()
	_phone_btn.text = "手机"
	_phone_btn.add_theme_font_size_override("font_size", 24)
	UITheme.style_button(_phone_btn, Color(0.15, 0.19, 0.26, 0.92), 16)
	_phone_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_phone_btn.offset_left = -160
	_phone_btn.offset_right = -26
	_phone_btn.offset_top = -190
	_phone_btn.offset_bottom = -122
	_phone_btn.pressed.connect(func() -> void:
		if not _input_locked():
			_phone.open_phone())
	_hud_layer.add_child(_phone_btn)
	_phone_badge = Label.new()
	_phone_badge.add_theme_font_size_override("font_size", 18)
	_phone_badge.add_theme_color_override("font_color", Color.WHITE)
	_phone_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.92, 0.22, 0.25)
	bsb.corner_radius_top_left = 12
	bsb.corner_radius_top_right = 12
	bsb.corner_radius_bottom_left = 12
	bsb.corner_radius_bottom_right = 12
	_phone_badge.add_theme_stylebox_override("normal", bsb)
	_phone_badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_phone_badge.offset_left = -52
	_phone_badge.offset_right = -18
	_phone_badge.offset_top = -198
	_phone_badge.offset_bottom = -172
	_phone_badge.visible = false
	_hud_layer.add_child(_phone_badge)
	_toast_lb = Label.new()
	_toast_lb.add_theme_font_size_override("font_size", 25)
	_toast_lb.add_theme_color_override("font_color", Color(1, 1, 1))
	_toast_lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_toast_lb.add_theme_constant_override("shadow_offset_x", 2)
	_toast_lb.add_theme_constant_override("shadow_offset_y", 2)
	_toast_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_lb.offset_top = 108
	_toast_lb.modulate.a = 0.0
	_hud_layer.add_child(_toast_lb)
	_build_menu()

func _build_menu() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.custom_minimum_size = Vector2(360, 0)
	_menu_panel.add_theme_stylebox_override("panel", UITheme.panel())
	_menu_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_menu_panel.position = Vector2((1152 - 360) * 0.5, 190)
	_menu_panel.visible = false
	_hud_layer.add_child(_menu_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_menu_panel.add_child(vb)
	var t := Label.new()
	t.text = "菜单"
	t.add_theme_font_size_override("font_size", 28)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	for item in [["继续游戏", "_menu_resume"], ["设置", "_menu_settings"], ["回主菜单", "_menu_quit"]]:
		var b := Button.new()
		b.text = item[0]
		b.add_theme_font_size_override("font_size", 24)
		b.custom_minimum_size = Vector2(0, 52)
		UITheme.style_button(b)
		b.pressed.connect(Callable(self, item[1]))
		vb.add_child(b)
	_settings_panel = SettingsPanelScene.new()
	_settings_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_settings_panel.position = Vector2((1152 - 430) * 0.5, 150)
	_settings_panel.visible = false
	_hud_layer.add_child(_settings_panel)
	_settings_panel.closed.connect(func() -> void: _settings_panel.visible = false)

func _toggle_menu() -> void:
	if _dlg.is_active() or _phone.is_open():
		return
	AM.sfx("click")
	_menu_panel.visible = not _menu_panel.visible

func _menu_resume() -> void:
	_menu_panel.visible = false

func _menu_settings() -> void:
	_menu_panel.visible = false
	_settings_panel.refresh()
	_settings_panel.visible = true

func _menu_quit() -> void:
	GS.save_game()
	emit_signal("exit_to_menu")

func _refresh_hud() -> void:
	_stats_lb.text = "第 %d 天 · %s · %d 岁    钱 %d 元 · 健康 %d · 心情 %d · 人缘 %d" % [
		GS.day, GS.phase_name(), GS.age(), GS.money, GS.health, GS.mood, GS.renyuan]
	_obj_lb.text = "目标：" + _objective_text()
	if GS.online:
		_online_lb.text = "疾风骑士：上线中" + (" · 疲劳 %d" % GS.fatigue if GS.fatigue >= 40 else "")
		_online_lb.add_theme_color_override("font_color", Color(0.45, 0.9, 0.5) if GS.fatigue < 85 else Color(1.0, 0.55, 0.4))
	else:
		_online_lb.text = "疾风骑士：已下线" + (" · 疲劳 %d（休息中恢复）" % GS.fatigue if GS.fatigue > 0 else "")
		_online_lb.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82))
	_refresh_phone_badge()

func _refresh_phone_badge() -> void:
	if _phone_badge == null:
		return
	var n := GS.total_unread()
	_phone_badge.visible = n > 0
	_phone_badge.text = str(n)

func _objective_text() -> String:
	if not GS.has_flag("f_intro_rent"):
		return "去和房东刘婶谈谈房租"
	if not GS.has_flag("f_intro_station"):
		return "出门左转，去外卖站找王叔报到"
	if not GS.has_flag("f_intro_laoli"):
		return "去老李餐馆，取第一单的餐"
	if not GS.has_flag("f_intro_done"):
		if GS.order_state == 2:
			return "送餐到梧桐巷口的住户家（街道中段，▼标记处）"
		return "回出租屋睡觉，结束第一天"
	if GS.order_state == 1:
		return "去老李餐馆取餐"
	if GS.order_state == 2:
		var s := "送餐到：" + GS.order_addr
		if GS.order_left > 0.0:
			var sec := int(ceil(GS.order_left))
			s += "（剩 %d:%02d）" % [sec / 60, sec % 60]
		return s
	if GS.phase == 0:
		if not GS.online:
			return "打开手机，上线「疾风骑士」开始接单（今日已送 %d/3 单）" % GS.orders_today
		return "已上线：在「疾风骑士」接单赚钱（今日已送 %d/3 单）" % GS.orders_today
	if GS.phase == 1:
		return "傍晚：逛逛街、找人聊聊，或回出租屋睡觉"
	return "夜深了，回出租屋睡觉吧"

func toast(msg: String) -> void:
	_toast_lb.text = msg
	_toast_lb.modulate.a = 1.0
	_toast_t = 2.8

func _on_fx_applied(summary: Array) -> void:
	_float_y = 0.0
	for s in summary:
		_spawn_float(String(s))
	_refresh_hud()

func _spawn_float(text: String) -> void:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", 26)
	lb.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lb.add_theme_constant_override("shadow_offset_x", 2)
	lb.add_theme_constant_override("shadow_offset_y", 2)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lb.offset_top = 170 + _float_y
	_float_y += 34
	_hud_layer.add_child(lb)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "offset_top", lb.offset_top - 56, 1.4)
	tw.tween_property(lb, "modulate:a", 0.0, 1.4)
	tw.chain().tween_callback(lb.queue_free)

# ---------------- 场景构建 ----------------

func start_new_game() -> void:
	GS.new_game()
	_enter_area("home", 520.0)
	_refresh_hud()
	await get_tree().create_timer(0.9).timeout
	if not GS.has_flag("f_intro_rent"):
		_dlg.run_dialogue("intro_narration")

func debug_shot_phone(app: String) -> void:
	debug_shot_street()
	await get_tree().create_timer(0.3).timeout
	_phone.open_phone()
	if app == "jifeng":
		_phone._show_jifeng()
	elif app == "chat":
		_fire_beat("wangshu_welcome")
		_phone._show_chat("wangshu")

func debug_shot_street() -> void:
	# 仅供开发截图：全新状态直接置身街道，不走开场异步链
	GS.new_game()
	for f in ["f_intro_rent", "f_intro_station", "f_intro_laoli", "f_intro_done", "met_wangshu", "met_liushen", "met_laoli"]:
		GS.set_flag(f)
	GS.order_state = 0
	_enter_area("street", 900.0)
	_refresh_hud()

func start_continue() -> void:
	var a := GS.area
	if a != "street" and not ROOM_ART.has(a):
		a = "street"
	_enter_area(a, 400.0 if a == "street" else 220.0)
	_refresh_hud()
	toast("继续游戏 · 第 %d 天" % GS.day)

func _clear_area() -> void:
	for c in _area_root.get_children():
		if c == _player:
			continue # 玩家是常驻节点，只摘下不释放
		c.queue_free()
	_interactables.clear()
	_npcs.clear()
	_deliver_marker = null
	if _player.get_parent():
		_player.get_parent().remove_child(_player)

func _enter_area(area: String, spawn_x: float) -> void:
	_clear_area()
	GS.area = area
	if area == "street":
		_build_street()
	else:
		_build_room(area)
	_area_root.add_child(_player)
	_player.position = Vector2(spawn_x, STREET_GROUND if area == "street" else ROOM_GROUND)
	_player.scale = Vector2.ONE * _depth_scale(_player.position.y)
	_player.set_moving(false)
	_build_ambience(area)
	_current = {}
	_refresh_hud()

## 纵深缩放：越往房间里走人越小，走到跟前越大（街道恒为 1）
func _depth_scale(y: float) -> float:
	if GS.area == "street":
		return 1.0
	return lerpf(0.86, 1.06, clampf((y - ROOM_BACK_Y) / (ROOM_FRONT_Y - ROOM_BACK_Y), 0.0, 1.0))

## 环境动态：尘埃/蒸汽/灯光呼吸——场景图是静的，空气必须是活的
func _build_ambience(area: String) -> void:
	var amb: Node2D = AmbienceScene.new()
	_area_root.add_child(amb)
	match area:
		"home":
			amb.add_motes(Rect2(660, 130, 450, 400), 16, Color(1.0, 0.9, 0.65, 0.5))
			amb.add_glow(Vector2(1052, 235), 360.0, Color(1.0, 0.8, 0.5), 0.10, 0.05, 0.7)
		"street":
			amb.add_motes(Rect2(60, 470, 2230, 340), 22, Color(1.0, 0.95, 0.85, 0.32))
			var speeds := [1.1, 1.7, 0.9, 1.4]
			for i in STREET_DOORS.size():
				amb.add_glow(Vector2(float(STREET_DOORS[i]["x"]), STREET_GROUND - 320), 270.0,
					Color(1.0, 0.8, 0.45), 0.11, 0.06, speeds[i])
		"station":
			amb.add_motes(Rect2(120, 120, 900, 400), 12, Color(0.85, 0.9, 1.0, 0.3))
			amb.add_glow(Vector2(576, 120), 520.0, Color(0.9, 0.95, 1.0), 0.06, 0.03, 7.0)
		"restaurant":
			amb.add_steam(Rect2(490, 290, 240, 140), 7, Color(1, 1, 1, 1))
			amb.add_motes(Rect2(140, 160, 880, 340), 8, Color(1.0, 0.9, 0.7, 0.3))
			amb.add_glow(Vector2(300, 180), 400.0, Color(1.0, 0.75, 0.45), 0.08, 0.04, 0.9)
		"store":
			amb.add_steam(Rect2(533, 330, 56, 90), 3, Color(1, 1, 1, 1))
			amb.add_motes(Rect2(120, 120, 900, 420), 10, Color(0.8, 0.9, 1.0, 0.26))
			amb.add_glow(Vector2(576, 110), 540.0, Color(0.85, 0.92, 1.0), 0.05, 0.02, 1.3)

func _build_street() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/scenes_art/street_dusk.webp")
	bg.centered = false
	bg.position = Vector2.ZERO
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if GS.phase == 2:
		bg.modulate = Color(0.55, 0.6, 0.8)
	elif GS.phase == 1:
		bg.modulate = Color(1.0, 0.92, 0.85)
	_area_root.add_child(bg)
	for d in STREET_DOORS:
		var x := float(d["x"])
		_add_sign(x, STREET_GROUND - 300, String(d["label"]))
		_interactables.append({"x": x, "range": 95.0, "text": "进" + String(d["label"]), "action": "enter_" + String(d["area"])})
	# 送餐标记
	_deliver_marker = Node2D.new()
	var glow := Sprite2D.new()
	glow.texture = load("res://assets/sprites/glow.png")
	glow.scale = Vector2(1.6, 1.6)
	glow.modulate = Color(1, 0.8, 0.3, 0.8)
	_deliver_marker.add_child(glow)
	var mk := Label.new()
	mk.text = "▼"
	mk.add_theme_font_size_override("font_size", 40)
	mk.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
	mk.position = Vector2(-20, -30)
	_deliver_marker.add_child(mk)
	_deliver_marker.visible = false
	_area_root.add_child(_deliver_marker)
	_update_deliver_marker()
	_build_street_life()

## 街道活人：两个行人在对面人行道往返，时不时有骑手骑车穿过
func _build_street_life() -> void:
	_scooter_node = null
	_scooter_wheels = []
	_scooter_active = false
	_scooter_wait = randf_range(4.0, 8.0)
	var ped_specs := [
		["res://assets/sprites/char_ped1.png", 128.0, STREET_GROUND - 122.0, 36.0, 420.0, 1],
		["res://assets/sprites/char_ped2.png", 120.0, STREET_GROUND - 132.0, 48.0, 1850.0, -1],
	]
	for spec in ped_specs:
		if not ResourceLoader.exists(spec[0]):
			continue
		var w: Node2D = WalkerScene.new()
		_area_root.add_child(w)
		w.position = Vector2(float(spec[4]), float(spec[2]))
		w.setup(spec[0], float(spec[1]), 120.0, STREET_W - 120.0, float(spec[3]), int(spec[5]))
	# 骑手（开场动画的同款零件组装）
	var g := Node2D.new()
	g.position = Vector2(-320, STREET_GROUND - 96.0)
	g.visible = false
	var body := _scooter_part("res://assets/sprites/scooter_body.png", 190.0, 108.0, Vector2(0, -108))
	g.add_child(body)
	var torso := _scooter_part("res://assets/sprites/rider_torso.png", 120.0, 118.0, Vector2(52, -152))
	g.add_child(torso)
	_scooter_wheels = []
	for wx in [53.0, 161.0]:
		var wheel := Sprite2D.new()
		var wt: Texture2D = load("res://assets/sprites/wheel.png")
		wheel.texture = wt
		var ws := 46.0 / float(wt.get_width())
		wheel.scale = Vector2(ws, ws)
		wheel.centered = true
		wheel.position = Vector2(wx, -23)
		wheel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.add_child(wheel)
		_scooter_wheels.append(wheel)
	_area_root.add_child(g)
	_scooter_node = g

func _scooter_part(path: String, w: float, h: float, pos: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	var tex: Texture2D = load(path)
	spr.texture = tex
	spr.centered = false
	spr.scale = Vector2(w / float(tex.get_width()), h / float(tex.get_height()))
	spr.position = pos
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return spr

func _update_scooter(delta: float) -> void:
	if not is_instance_valid(_scooter_node) or GS.area != "street":
		return
	if not _scooter_active:
		_scooter_wait -= delta
		if _scooter_wait <= 0.0:
			_scooter_active = true
			_scooter_node.visible = true
			_scooter_node.position.x = -320.0
		return
	_scooter_node.position.x += 430.0 * delta
	for w in _scooter_wheels:
		w.rotation += 430.0 * delta / 23.0
	if _scooter_node.position.x > STREET_W + 320.0:
		_scooter_active = false
		_scooter_node.visible = false
		_scooter_wait = randf_range(9.0, 17.0)

func _add_sign(x: float, y: float, text: String) -> void:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", 23)
	lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lb.add_theme_constant_override("shadow_offset_x", 2)
	lb.add_theme_constant_override("shadow_offset_y", 2)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.position = Vector2(x - 70, y)
	lb.size = Vector2(140, 32)
	_area_root.add_child(lb)

func _build_room(area: String) -> void:
	var tex: Texture2D = load(ROOM_ART[area])
	var bg := Sprite2D.new()
	bg.texture = tex
	var s := maxf(1152.0 / float(tex.get_width()), 648.0 / float(tex.get_height()))
	bg.scale = Vector2(s, s)
	bg.centered = true
	bg.position = Vector2(576, 324)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if GS.phase == 2 and area != "store":
		bg.modulate = Color(0.6, 0.65, 0.85)
	_area_root.add_child(bg)
	_interactables.append({"x": 70.0, "range": 85.0, "text": "出去", "action": "exit"})
	_add_sign(70, ROOM_GROUND - 250, "出门")
	match area:
		"home":
			_spawn_npc("liushen", "刘婶", 720.0, ROOM_GROUND)
			_interactables.append({"x": 300.0, "range": 110.0, "text": "睡觉", "action": "bed"})
			_add_sign(300, ROOM_GROUND - 250, "床")
		"station":
			_spawn_npc("wangshu", "王叔", 700.0, ROOM_GROUND)
		"restaurant":
			_spawn_npc("laoli", "老李", 1010.0, ROOM_GROUND)
			_spawn_npc("xiaoyu", "小雨", 760.0, ROOM_GROUND, true)
		"store":
			_spawn_npc("chenmo", "陈默", 905.0, ROOM_GROUND)
			if not GS.has_flag("f_store_seen"):
				GS.set_flag("f_store_seen")
				GS.unlock_album("store_night")

func _spawn_npc(id: String, disp: String, x: float, ground: float, flip: bool = false) -> void:
	var npc: Node2D = NPCScene.new()
	_area_root.add_child(npc)
	npc.position = Vector2(x, ground)
	npc.setup(id, disp, NPC_ART[id], 172.0, flip)
	npc.scale = Vector2.ONE * _depth_scale(ground)
	_npcs[id] = npc
	_interactables.append({"x": x, "range": 105.0, "text": "和" + disp + "说话", "action": "npc_" + id})
	_update_npc_markers()

func _update_npc_markers() -> void:
	if _npcs.has("wangshu"):
		_npcs["wangshu"].set_marker(not GS.has_flag("f_intro_station"))
	if _npcs.has("laoli"):
		_npcs["laoli"].set_marker(not GS.has_flag("f_intro_laoli") or GS.order_state == 1)
	if _npcs.has("liushen"):
		_npcs["liushen"].set_marker(not GS.has_flag("f_intro_rent"))

func _update_deliver_marker() -> void:
	if _deliver_marker == null:
		return
	if GS.area == "street" and GS.order_state == 2:
		var d: Dictionary = DELIVERY_DOORS[GS.order_door]
		_deliver_marker.position = Vector2(float(d["x"]), STREET_GROUND - 210)
		_deliver_marker.visible = true
	else:
		_deliver_marker.visible = false

# ---------------- 主循环 ----------------

func _input_locked() -> bool:
	return _busy or _dlg.is_active() or _phone.is_open() or _menu_panel.visible or _settings_panel.visible

func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast_lb.modulate.a = 0.0
	# 订单计时
	if GS.order_state > 0 and GS.order_left > 0.0 and not _input_locked():
		GS.order_left -= delta
		if int(GS.order_left) % 20 == 0:
			_refresh_hud()
		if GS.order_left <= 0.0:
			_order_timeout()
	# 疲劳系统：上线累积，下线恢复；过高伤健康心情，100 强制下线
	if GS.online:
		_fat_t += delta
		if _fat_t >= 6.0:
			_fat_t = 0.0
			if GS.fatigue < 100:
				GS.fatigue += 1
				_refresh_hud()
			if GS.fatigue >= 85 and int(GS.flags.get("fatigue_warned_day", -1)) != GS.day:
				GS.flags["fatigue_warned_day"] = GS.day
				toast("你已经很累了，腿像灌了铅。建议下线休息")
			if GS.fatigue >= 100:
				GS.online = false
				GS.apply_fx({"mood": -5})
				GS.emit_signal("phone_changed")
				toast("你累得睁不开眼，已被强制下线")
				_refresh_hud()
		if GS.fatigue >= 60:
			_drain_t += delta
			if _drain_t >= 30.0:
				_drain_t = 0.0
				GS.health = maxi(1, GS.health - 1)
				GS.mood = maxi(0, GS.mood - 1)
				GS.emit_signal("stats_changed")
	else:
		_rec_t += delta
		if _rec_t >= 3.0:
			_rec_t = 0.0
			if GS.fatigue > 0:
				GS.fatigue -= 1
				_refresh_hud()
	# 移动：街道只左右；房间里可前后走（纵深），且被家具前沿挡住
	var locked := _input_locked()
	var mx := 0.0
	var my := 0.0
	if not locked:
		mx = _joy.value.x
		my = _joy.value.y
		var kb := Input.get_axis("ui_left", "ui_right")
		if absf(kb) > 0.01:
			mx = kb
		var kby := Input.get_axis("ui_up", "ui_down")
		if absf(kby) > 0.01:
			my = kby
	var in_room := GS.area != "street"
	if absf(mx) > 0.08 or (in_room and absf(my) > 0.12):
		var running := absf(mx) > 0.82
		var speed := (330.0 if running else 175.0)
		if GS.fatigue >= 85:
			speed *= 0.8 # 累到极限，腿发沉
		if absf(mx) > 0.08:
			_player.position.x += speed * signf(mx) * delta * minf(absf(mx) + 0.25, 1.0)
			_player.set_facing(1 if mx > 0 else -1)
		if in_room and absf(my) > 0.12:
			_player.position.y += 128.0 * my * delta * minf(absf(my) + 0.3, 1.0)
		_player.set_moving(true, maxf(absf(mx), absf(my)))
	else:
		_player.set_moving(false)
	var bounds := Vector2(50, STREET_W - 50) if GS.area == "street" else Vector2(50, 1102)
	_player.position.x = clampf(_player.position.x, bounds.x, bounds.y)
	if in_room:
		_player.position.y = clampf(_player.position.y, ROOM_BACK_Y, ROOM_FRONT_Y)
		for z in ROOM_WALLS.get(GS.area, []):
			if _player.position.x >= float(z[0]) and _player.position.x <= float(z[1]) and _player.position.y < float(z[2]):
				_player.position.y = float(z[2])
	_player.scale = Vector2.ONE * _depth_scale(_player.position.y)
	_update_scooter(delta)
	# 相机
	if GS.area == "street":
		_camera.position.x = clampf(_player.position.x, 576, STREET_W - 576)
		_camera.position.y = 690
	else:
		_camera.position = Vector2(576, 324)
	# 送餐标记浮动
	if _deliver_marker and _deliver_marker.visible:
		_deliver_marker.position.y = STREET_GROUND - 210 + sin(Time.get_ticks_msec() / 280.0) * 8.0
	_update_interact()

func _update_interact() -> void:
	if _input_locked():
		_interact_btn.visible = false
		_current = {}
		return
	var best: Dictionary = {}
	var best_d := 1e9
	for it in _interactables:
		var dx := absf(_player.position.x - float(it["x"]))
		var d := dx
		if GS.area != "street":
			var dy := absf(_player.position.y - ROOM_GROUND)
			d = sqrt(dx * dx + dy * dy * 1.44)
		if d <= float(it["range"]) and d < best_d:
			# 送餐点只在有单待送时出现
			if String(it["action"]) == "deliver" and GS.order_state != 2:
				continue
			best = it
			best_d = d
	# 动态送餐点（街道）
	if GS.area == "street" and GS.order_state == 2:
		var dd: Dictionary = DELIVERY_DOORS[GS.order_door]
		if absf(_player.position.x - float(dd["x"])) <= 100.0:
			best = {"action": "deliver", "text": "送餐 · " + String(dd["name"])}
	_current = best
	if best.is_empty():
		_interact_btn.visible = false
	else:
		_interact_btn.visible = true
		_interact_btn.text = String(best["text"])

func _on_interact_pressed() -> void:
	if _current.is_empty() or _input_locked():
		return
	AM.vibrate(25)
	var action := String(_current["action"])
	if action.begins_with("enter_"):
		_change_area(action.trim_prefix("enter_"), true)
	elif action == "exit":
		_change_area("street", false)
	elif action == "bed":
		_on_bed()
	elif action == "deliver":
		_on_deliver()
	elif action.begins_with("npc_"):
		_on_npc(action.trim_prefix("npc_"))

func _change_area(area: String, _entering: bool) -> void:
	_busy = true
	AM.sfx("door")
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.22)
	await tw.finished
	var spawn := 220.0
	if area == "street":
		# 回到对应建筑门口
		for d in STREET_DOORS:
			if String(d["area"]) == GS.area:
				spawn = float(d["x"])
	else:
		spawn = 200.0
	_enter_area(area, spawn)
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.25)
	await tw2.finished
	_busy = false
	_area_auto_trigger(area)

func _area_auto_trigger(area: String) -> void:
	if area == "station" and not GS.has_flag("f_intro_station"):
		await get_tree().create_timer(0.4).timeout
		if GS.area == "station" and not _dlg.is_active():
			_dlg.run_dialogue("intro_wangshu")
	elif area == "restaurant" and not GS.has_flag("f_intro_laoli"):
		await get_tree().create_timer(0.4).timeout
		if GS.area == "restaurant" and not _dlg.is_active():
			_dlg.run_dialogue("intro_laoli")

# ---------------- 互动逻辑 ----------------

func _on_npc(id: String) -> void:
	GS.set_flag("met_" + id)
	match id:
		"wangshu":
			if not GS.has_flag("f_intro_station"):
				_dlg.run_dialogue("intro_wangshu")
			elif GS.order_state > 0:
				_dlg.run_dialogue("wangshu_busy")
			elif GS.day >= 2 and GS.phase == 0 and GS.orders_today >= 3:
				_dlg.run_dialogue("wangshu_tired")
			elif GS.phase >= 1:
				_dlg.run_dialogue("wangshu_evening")
			else:
				_dlg.run_steps([
					{"k": "line", "who": "王叔", "text": "单都在你手机那个「疾风骑士」里，自己刷自己接。站点是歇脚的地儿，别老站着发呆。"},
					{"k": "line", "who": "王叔", "text": "跑单的时候多留个心眼：取餐先拍照，省得回头说不清。"},
				], "wangshu_tip")
		"liushen":
			if not GS.has_flag("f_intro_rent"):
				_dlg.run_dialogue("intro_liushen")
			elif int(GS.flags.get("chat_liushen_day", -1)) != GS.day:
				GS.flags["chat_liushen_day"] = GS.day
				_dlg.run_dialogue("liushen_chat")
			else:
				_dlg.run_steps([{"k": "line", "who": "刘婶", "text": "饺子在锅里温着呢，自己盛。别跟婶客气。"}], "liushen_short")
		"laoli":
			if not GS.has_flag("f_intro_laoli"):
				_dlg.run_dialogue("intro_laoli")
			elif GS.order_state == 1:
				_dlg.run_dialogue("laoli_pickup")
			elif int(GS.flags.get("chat_laoli_day", -1)) != GS.day:
				GS.flags["chat_laoli_day"] = GS.day
				_dlg.run_dialogue("laoli_chat")
			else:
				_dlg.run_steps([{"k": "line", "who": "老李", "text": "忙着呢。饿了就坐下吃口，骑手价，八折。"}], "laoli_short")
		"xiaoyu":
			if GS.phase == 0:
				_dlg.run_steps([{"k": "line", "who": "小雨", "text": "正忙着呢，晚点再聊——傍晚我得空。"}], "xiaoyu_busy")
			elif not GS.has_flag("f_xiaoyu_talk"):
				GS.set_flag("f_xiaoyu_talk")
				_dlg.run_dialogue("xiaoyu_chat")
			elif int(GS.flags.get("chat_xiaoyu_day", -1)) != GS.day:
				GS.flags["chat_xiaoyu_day"] = GS.day
				_dlg.run_dialogue("xiaoyu_chat2")
			else:
				_dlg.run_steps([{"k": "line", "who": "小雨", "text": "今天的酸菜鱼卖得可好了，你尝过没？"}], "xiaoyu_short")
		"chenmo":
			if not GS.has_flag("f_chenmo_met"):
				GS.set_flag("f_chenmo_met")
				_dlg.run_dialogue("chenmo_first")
			elif int(GS.flags.get("chat_chenmo_day", -1)) != GS.day:
				GS.flags["chat_chenmo_day"] = GS.day
				_dlg.run_dialogue("chenmo_chat")
			else:
				_dlg.run_steps([{"k": "line", "who": "陈默", "text": "（他朝你点点头，继续擦收银台）夜还长，慢慢来。"}], "chenmo_short")
	_update_npc_markers()

func _on_dialogue_event(id: String) -> void:
	match id:
		"intro_rent_done":
			GS.set_flag("f_intro_rent")
			GS.set_flag("met_liushen")
		"intro_station_done":
			GS.set_flag("f_intro_station")
			GS.set_flag("met_wangshu")
			GS.unlock_album("station")
			_fire_beat("wangshu_welcome")
			GS.sms_add("疾风骑士", "欢迎加入疾风骑士！完成新手任务即可开始接单。雨天单价上浮，注意安全。")
			toast("手机装好了「疾风骑士」和「信鸽」")
		"teach_order":
			GS.set_flag("f_intro_laoli")
			GS.set_flag("met_laoli")
			GS.order_state = 2
			GS.order_pay = 12
			GS.order_door = 0
			GS.order_addr = "梧桐巷口 3 号楼 502 室"
			GS.order_left = 0.0
		"picked_up":
			GS.order_state = 2
			AM.sfx("success")
			toast("已取餐，送往：" + GS.order_addr)
		"teach_done":
			GS.set_flag("f_intro_done")
			GS.orders_today = 1
			GS.total_orders += 1
			GS.total_earned += 12
			GS.order_state = 0
			toast("第一天快结束了，回出租屋睡觉吧")
		"go_evening":
			if GS.phase == 0:
				GS.phase = 1
				toast("傍晚了，城里亮起了灯")
	_refresh_hud()
	_update_npc_markers()
	_update_deliver_marker()

func _on_dialogue_finished(ctx: String) -> void:
	if ctx == "intro_narration" and not GS.has_flag("f_intro_rent"):
		_dlg.run_dialogue("intro_liushen")
	_refresh_hud()
	_update_npc_markers()

func _on_deliver() -> void:
	if GS.order_state != 2:
		return
	# 第一天教学单走剧情对话
	if not GS.has_flag("f_intro_done"):
		_dlg.run_dialogue("teach_delivered")
		return
	var pay := GS.order_pay
	var door := GS.order_door
	GS.fatigue = mini(100, GS.fatigue + 8) # 每送一单，疲劳 +8
	GS.apply_fx({"money": pay, "health": -3, "mood": 2, "ledger": "送单收入"})
	GS.total_earned += pay
	GS.total_orders += 1
	GS.orders_today += 1
	GS.order_state = 0
	GS.order_left = 0.0
	AM.sfx("coin")
	_on_fx_applied(["送达成功 +%d 元" % pay])
	if door == 2:
		GS.apply_fx({"rel_wunainai": 3})
		if not GS.has_flag("f_wunainai_met"):
			GS.set_flag("f_wunainai_met")
			GS.set_flag("met_wunainai")
			_fire_beat("wunainai_hello")
			toast("吴奶奶加了你的信鸽")
	if GS.orders_today >= 3 and GS.phase == 0:
		GS.phase = 1
		toast("今天的单跑够了，傍晚时光开始")
	_refresh_hud()
	_update_deliver_marker()

func _order_timeout() -> void:
	GS.order_state = 0
	GS.order_left = 0.0
	GS.apply_fx({"mood": -6})
	GS.sms_add("疾风骑士", "订单已超时，顾客给出差评。别灰心——下一单，稳一点，快一点。")
	toast("订单超时，收到一条差评通知")
	_refresh_hud()
	_update_deliver_marker()

func _on_bed() -> void:
	if not GS.has_flag("f_intro_done"):
		if GS.has_flag("f_intro_laoli") and GS.order_state == 0:
			pass # 教学单已送完（teach_done 会置 f_intro_done），其余情况提示忙
		else:
			_dlg.run_dialogue("bed_busy")
			return
	if GS.day >= 2 and GS.phase == 0 and GS.has_flag("f_intro_done"):
		_dlg.run_dialogue("bed_early")
		return
	_do_sleep()

func _do_sleep() -> void:
	_busy = true
	AM.sfx("sleep")
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.8)
	await tw.finished
	GS.day += 1
	GS.phase = 0
	GS.orders_today = 0
	GS.order_state = 0
	GS.order_left = 0.0
	GS.fatigue = 0 # 睡一觉，疲劳清零
	GS.online = false # 新的一天，上不上线自己决定
	GS.health = mini(100, GS.health + 10)
	GS.mood = mini(100, GS.mood + 6)
	GS.unlock_album("home")
	GS.save_game()
	_phone_day_triggers()
	_refresh_hud()
	await get_tree().create_timer(0.5).timeout
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.6)
	await tw2.finished
	_busy = false
	toast("第 %d 天 · 清晨" % GS.day)

# ---------------- 手机事件 ----------------

func _fire_beat(beat_id: String) -> void:
	var beat: Dictionary = PhoneData.BEATS.get(beat_id, {})
	if beat.is_empty():
		return
	var tid := String(beat["thread"])
	for m in beat.get("msgs", []):
		var from_who := String(m.get("from", "npc"))
		GS.chat_add(tid, from_who, String(m.get("text", "")))
	if beat.has("choice"):
		var th := GS.chat_thread(tid)
		th["pending"] = beat["choice"].get("options", [])
	if not _phone.is_open():
		AM.sfx("pop", -2.0)
		toast("信鸽有新消息")

func _phone_day_triggers() -> void:
	if GS.day == 2:
		_fire_beat("group_day2")
		_fire_beat("zhangge_borrow")
		GS.sms_add("疾风骑士", "今日天气晴好，适合跑单。完成 3 单可解锁「老手」称号。")
	elif GS.day == 3:
		_fire_beat("group_day3")
		var lent := String(GS.flags.get("f_zhangge_lend", ""))
		if lent == "a":
			_fire_beat("zhangge_repay")
			GS.apply_fx({"money": 500, "ledger": "张哥还钱"})
		elif lent == "b":
			_fire_beat("zhangge_repay")
			GS.apply_fx({"money": 200, "ledger": "张哥还钱"})
		GS.sms_add("刘婶", "小伙子，房租月底前补齐就行，不急。饺子常有，记得上来吃。")
	elif GS.day == 4:
		GS.sms_add("疾风骑士", "本周好评率达标，继续加油。雨天单价上浮 30%，注意安全。")
