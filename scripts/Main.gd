extends Control
## 主入口：开屏动画 → 主菜单（署名在底部）→ 身份选择 → 游戏世界

const SplashScene := preload("res://scripts/Splash.gd")
const WorldScene := preload("res://scripts/World.gd")
const BirthCGScene := preload("res://scripts/BirthCG.gd")
const SettingsPanelScene := preload("res://scripts/SettingsPanel.gd")

var _menu: Control
var _cg: CanvasLayer = null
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
	sub.text = "从出生开始，过完一生"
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
		_start_new_life())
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

func _show_menu() -> void:
	_continue_btn.disabled = not GS.has_save()
	_menu.visible = true

func _start_world(new_game: bool) -> void:
	_menu.visible = false
	_world = WorldScene.new()
	add_child(_world)
	_world.exit_to_menu.connect(_on_exit_world)
	if new_game:
		_world.start_new_game()
	else:
		GS.load_game()
		_world.start_continue()

## 一生版：开始新人生 → 抽家庭 → 出生 CG → 童年（不再选身份）
func _start_new_life() -> void:
	_menu.visible = false
	GS.new_game()
	GS.roll_family()
	_cg = BirthCGScene.new()
	add_child(_cg)
	_cg.finished.connect(_on_birth_cg_finished)
	_cg.play_birth()

func _on_birth_cg_finished() -> void:
	if _cg != null and is_instance_valid(_cg):
		_cg.queue_free()
	_cg = null
	_world = WorldScene.new()
	add_child(_world)
	_world.exit_to_menu.connect(_on_exit_world)
	_world.start_life()

func _on_exit_world() -> void:
	if _world:
		_world.queue_free()
		_world = null
	_show_menu()
