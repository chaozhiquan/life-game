extends Control
## 主入口：开屏动画 → 主菜单（署名在底部）→ 身份选择 → 游戏世界

const SplashScene := preload("res://scripts/Splash.gd")
const WorldScene := preload("res://scripts/World.gd")
const SettingsPanelScene := preload("res://scripts/SettingsPanel.gd")

var _menu: Control
var _identity: Control
var _continue_btn: Button
var _settings_panel: PanelContainer
var _world: Node2D

func _ready() -> void:
	# 全局中文字体兜底
	var font: Font = load("res://assets/fonts/game_font.otf")
	if font:
		ThemeDB.fallback_font = font
	GS.load_settings()
	AM.apply_music()
	_build_menu()
	_build_identity()
	_settings_panel = SettingsPanelScene.new()
	_settings_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_settings_panel.position = Vector2((1152 - 430) * 0.5, 150)
	_settings_panel.visible = false
	add_child(_settings_panel)
	_settings_panel.closed.connect(func() -> void: _settings_panel.visible = false)
	var args := OS.get_cmdline_user_args()
	if "--shot-phone" in args:
		_menu.visible = false
		_world = WorldScene.new()
		add_child(_world)
		_world.exit_to_menu.connect(_on_exit_world)
		_world.debug_shot_phone("jifeng")
		_shot("/tmp/shot_phone.png", 2.4)
		return
	if "--shot-chat" in args:
		_menu.visible = false
		_world = WorldScene.new()
		add_child(_world)
		_world.exit_to_menu.connect(_on_exit_world)
		_world.debug_shot_phone("chat")
		_shot("/tmp/shot_chat.png", 2.4)
		return
	if "--shot-street" in args:
		_menu.visible = false
		_world = WorldScene.new()
		add_child(_world)
		_world.exit_to_menu.connect(_on_exit_world)
		_world.debug_shot_street()
		_shot("/tmp/shot_street.png", 2.2)
		return
	if "--shot-home" in args:
		_start_world(true)
		_shot("/tmp/shot_home.png", 2.2)
		return
	var splash := SplashScene.new()
	splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(splash)
	splash.finished.connect(_show_menu)
	if "--shot-splash" in args:
		_shot("/tmp/shot_splash.png", 3.1)

func _shot(path: String, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT_SAVED ", path)
	get_tree().quit()

func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	add_child(_menu)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/scenes_art/title_tree.webp")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_menu.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.12, 0.38)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(dim)
	var title := Label.new()
	title.text = "我们的一生"
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color(1, 0.98, 0.94))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 84
	_menu.add_child(title)
	var sub := Label.new()
	sub.text = "第一章 · 入行"
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 0.85))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_top = 196
	_menu.add_child(sub)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	vb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	vb.position = Vector2((1152 - 340) * 0.5, 300)
	vb.custom_minimum_size = Vector2(340, 0)
	_menu.add_child(vb)
	var b1 := _menu_button("开始新人生")
	b1.pressed.connect(func() -> void:
		AM.sfx("click")
		_menu.visible = false
		_identity.visible = true)
	vb.add_child(b1)
	_continue_btn = _menu_button("继续")
	_continue_btn.pressed.connect(func() -> void:
		AM.sfx("click")
		_start_world(false))
	vb.add_child(_continue_btn)
	var b3 := _menu_button("设置")
	b3.pressed.connect(func() -> void:
		AM.sfx("click")
		_settings_panel.refresh()
		_settings_panel.visible = true)
	vb.add_child(b3)
	# 主菜单底部署名
	var credit := Label.new()
	credit.text = "出品：小Q × Muse"
	credit.add_theme_font_size_override("font_size", 22)
	credit.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 0.66))
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	credit.offset_top = -52
	_menu.add_child(credit)

func _menu_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 28)
	b.custom_minimum_size = Vector2(340, 64)
	UITheme.style_button(b, UITheme.INK_SOFT, 16)
	return b

func _build_identity() -> void:
	_identity = Control.new()
	_identity.set_anchors_preset(Control.PRESET_FULL_RECT)
	_identity.visible = false
	add_child(_identity)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.11, 0.17)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_identity.add_child(bg)
	var t := Label.new()
	t.text = "选择你的人生"
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", Color(1, 0.97, 0.92))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = 70
	_identity.add_child(t)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 28)
	hb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hb.position = Vector2((1152 - 660) * 0.5, 200)
	_identity.add_child(hb)
	var rider := Button.new()
	rider.text = "外卖员\n\n骑着电动车，穿过这座城\n从 22 岁开始"
	rider.add_theme_font_size_override("font_size", 27)
	rider.custom_minimum_size = Vector2(316, 240)
	UITheme.style_primary(rider, 20)
	rider.pressed.connect(func() -> void:
		AM.sfx("success")
		_start_world(true))
	hb.add_child(rider)
	var clerk := Button.new()
	clerk.text = "便利店员\n\n敬请期待"
	clerk.add_theme_font_size_override("font_size", 27)
	clerk.custom_minimum_size = Vector2(316, 240)
	UITheme.style_button(clerk, UITheme.INK_SOFT, 20)
	clerk.disabled = true
	hb.add_child(clerk)
	var back := Button.new()
	back.text = "返回"
	back.add_theme_font_size_override("font_size", 24)
	back.custom_minimum_size = Vector2(160, 54)
	UITheme.style_button(back)
	back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	back.position = Vector2(30, 648 - 84)
	back.pressed.connect(func() -> void:
		_identity.visible = false
		_menu.visible = true)
	_identity.add_child(back)

func _show_menu() -> void:
	_continue_btn.disabled = not GS.has_save()
	_menu.visible = true

func _start_world(new_game: bool) -> void:
	_menu.visible = false
	_identity.visible = false
	_world = WorldScene.new()
	add_child(_world)
	_world.exit_to_menu.connect(_on_exit_world)
	if new_game:
		_world.start_new_game()
	else:
		GS.load_game()
		_world.start_continue()

func _on_exit_world() -> void:
	if _world:
		_world.queue_free()
		_world = null
	_show_menu()
