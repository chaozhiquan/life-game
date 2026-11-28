extends CanvasLayer
## CG 播放器：定稿静图 + 引擎动效（慢推近/交叉淡入/光影呼吸/尘埃漂移/心跳与哭声）
## 小Q 拍板不用 AI 视频——画面一像素不走样，靠镜头与光让它活过来。

signal finished

var _root: Control
var _stage: Control
var _img_front: TextureRect
var _img_back: TextureRect
var _glow: TextureRect
var _motes: Array = []
var _sub_panel: PanelContainer
var _sub_lb: Label
var _skip_btn: Button
var _black: ColorRect
var _heart: AudioStreamPlayer

var _shots: Array = []
var _shot_idx: int = -1
var _line_idx: int = -1
var _t: float = 0.0
var _active: bool = false
var _done: bool = false
var _fading: bool = false

func _init() -> void:
	layer = 45
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var catcher := ColorRect.new()
	catcher.color = Color(0, 0, 0, 1)
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(_on_tap)
	_root.add_child(catcher)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.pivot_offset = Vector2(576, 324)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_img_back = _mk_img()
	_stage.add_child(_img_back)
	_img_front = _mk_img()
	_stage.add_child(_img_front)
	# 红灯光晕（出生第 1 镜用）
	_glow = TextureRect.new()
	_glow.texture = load("res://assets/sprites/glow.png")
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.size = Vector2(300, 300)
	_glow.position = Vector2(830, 30)
	_glow.modulate = Color(1.0, 0.25, 0.2, 0.0)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gm := CanvasItemMaterial.new()
	gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = gm
	_root.add_child(_glow)
	# 尘埃微粒（第 3/4 镜的光里浮尘）
	var glow_tex: Texture2D = load("res://assets/sprites/glow.png")
	for i in 12:
		var m := TextureRect.new()
		m.texture = glow_tex
		m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m.stretch_mode = TextureRect.STRETCH_SCALE
		var sz := randf_range(5.0, 11.0)
		m.size = Vector2(sz, sz)
		m.position = Vector2(randf_range(80.0, 1070.0), randf_range(60.0, 480.0))
		m.modulate = Color(1.0, 0.9, 0.7, 0.0)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(m)
		_motes.append({"n": m, "sp": randf_range(4.0, 10.0), "ph": randf() * TAU, "x0": m.position.x})
	# 字幕
	_sub_panel = PanelContainer.new()
	_sub_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub_panel.offset_left = 126
	_sub_panel.offset_right = -126
	_sub_panel.offset_top = -128
	_sub_panel.offset_bottom = -44
	_sub_panel.add_theme_stylebox_override("panel", UITheme.panel(Color(0.04, 0.05, 0.09, 0.55), 14, 0.0))
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sub_panel)
	_sub_lb = Label.new()
	_sub_lb.add_theme_font_size_override("font_size", 30)
	_sub_lb.add_theme_color_override("font_color", Color(1, 0.98, 0.94))
	_sub_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_panel.add_child(_sub_lb)
	# 跳过按钮
	_skip_btn = Button.new()
	_skip_btn.text = "跳过 ››"
	_skip_btn.add_theme_font_size_override("font_size", 22)
	UITheme.style_button(_skip_btn, Color(0.15, 0.19, 0.26, 0.75), 12)
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.offset_left = -140
	_skip_btn.offset_right = -24
	_skip_btn.offset_top = 20
	_skip_btn.offset_bottom = 66
	_skip_btn.modulate.a = 0.0
	_skip_btn.pressed.connect(_finish)
	_root.add_child(_skip_btn)
	# 黑场罩（淡入淡出用）
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)
	# 心跳声（自带播放器，循环）
	_heart = AudioStreamPlayer.new()
	add_child(_heart)
	var hs: AudioStreamWAV = load("res://assets/audio/heartbeat.wav")
	if hs:
		hs.loop_mode = AudioStreamWAV.LOOP_FORWARD
		hs.loop_begin = 0
		hs.loop_end = int(hs.get_length() * hs.mix_rate)
		_heart.stream = hs
		_heart.volume_db = -7.0

func _mk_img() -> TextureRect:
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.modulate.a = 0.0
	return tr

func is_playing() -> bool:
	return _active and not _done

## 出生 CG：4 镜，父母台词按家庭三版
func play_birth() -> void:
	var fam := GS.family
	var dad_line := ""
	var mom_line := ""
	match fam:
		"poor":
			dad_line = "爸爸（搓着手，眼泪先掉了下来）：「生了……生了就好。砸锅卖铁，我也供他念书。」"
			mom_line = "妈妈（虚弱地笑笑）：「没事，妈不累。咱家是穷点，可饿不着他。」"
		"rich":
			dad_line = "爸爸（整了整衣领，掩不住得意）：「好，好。这孩子，将来是要成大事的。」"
			mom_line = "妈妈：「名字早就起好了。往后请最好的老师，读最好的学校。」"
		_:
			dad_line = "爸爸（手足无措地伸着手）：「你看他……小拳头攥得多紧。这孩子，有福气。」"
			mom_line = "妈妈：「他眼睛像你。往后啊，一家人平平安安的，就够了。」"
	play([
		{"tex": "res://assets/cg/birth_1.webp", "dur": 5.5, "fx": "glow", "heart": true,
			"lines": ["那一夜，雨下得很大。", "产房门上的红灯，亮了整整一夜。"]},
		{"tex": "res://assets/cg/birth_2.webp", "dur": 5.5, "fx": "", "cry": true,
			"lines": ["门开了。护士抱着一个小小的襁褓，走了出来。", dad_line]},
		{"tex": "res://assets/cg/birth_3.webp", "dur": 5.5, "fx": "motes",
			"lines": ["天蒙蒙亮的时候，你睡在妈妈怀里，小得像只猫。", mom_line]},
		{"tex": "res://assets/cg/birth_4.webp", "dur": 6.5, "fx": "motes",
			"lines": ["很多年以后，你才会明白这一晚的重量。", "%d 年，你出生了。" % GS.birth_year]},
	])

## 通用 CG（车站送别等）：shots = [{tex, dur, fx, lines}]
func play(shots: Array) -> void:
	_shots = shots
	_shot_idx = -1
	_done = false
	_fading = false
	_active = true
	_root.visible = true
	_black.color.a = 1.0
	_skip_btn.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 0.0, 0.9)
	_next_shot()

func _next_shot() -> void:
	_shot_idx += 1
	if _shot_idx >= _shots.size():
		_finish()
		return
	var shot: Dictionary = _shots[_shot_idx]
	_t = 0.0
	_line_idx = -1
	_sub_lb.text = ""
	# 交叉淡入：把新图放进背面层，淡入后交换
	_img_back.texture = load(String(shot["tex"]))
	_img_back.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_img_back, "modulate:a", 1.0, 0.55)
	tw.tween_callback(_swap_imgs)
	# 心跳与哭声
	if bool(shot.get("heart", false)):
		if bool(GS.settings.get("sfx", true)) and not _heart.playing:
			_heart.play()
	else:
		_heart.stop()
	if bool(shot.get("cry", false)):
		AM.sfx("cry", -3.0)

func _swap_imgs() -> void:
	var t := _img_front.texture
	_img_front.texture = _img_back.texture
	_img_back.texture = t
	_img_front.modulate.a = 1.0
	_img_back.modulate.a = 0.0

func _shot_dur() -> float:
	if _shot_idx < 0 or _shot_idx >= _shots.size():
		return 5.0
	return float(_shots[_shot_idx].get("dur", 5.0))

func _process(delta: float) -> void:
	if not _active or _done:
		return
	_t += delta
	var dur := _shot_dur()
	var p := clampf(_t / dur, 0.0, 1.0)
	# 慢推近：偶数镜推近、奇数镜拉远，带一点点横移
	if _shot_idx % 2 == 0:
		_stage.scale = Vector2.ONE * lerpf(1.0, 1.07, p)
		_stage.position = Vector2(lerpf(6.0, -6.0, p), 0)
	else:
		_stage.scale = Vector2.ONE * lerpf(1.07, 1.0, p)
		_stage.position = Vector2(lerpf(-6.0, 6.0, p), 0)
	var shot: Dictionary = _shots[_shot_idx] if _shot_idx >= 0 and _shot_idx < _shots.size() else {}
	var fx := String(shot.get("fx", ""))
	# 红灯呼吸
	_glow.modulate.a = (0.20 + 0.13 * sin(_t * 2.3)) if fx == "glow" else 0.0
	# 光影呼吸 + 尘埃（第 3/4 镜）
	var bright := 1.0
	if fx == "motes":
		bright = 1.0 + 0.03 * sin(_t * 0.7)
	_img_front.modulate = Color(bright, bright, bright, _img_front.modulate.a)
	for m in _motes:
		var n: TextureRect = m["n"]
		if fx == "motes":
			n.modulate.a = 0.28
			n.position.y += float(m["sp"]) * delta
			n.position.x = float(m["x0"]) + sin(_t * 0.5 + float(m["ph"])) * 12.0
			if n.position.y > 500.0:
				n.position.y = 50.0
		else:
			n.modulate.a = 0.0
	# 字幕逐行
	var lines: Array = shot.get("lines", [])
	if not lines.is_empty():
		var line_dur := (dur - 0.9) / float(lines.size())
		var li := int((_t - 0.45) / line_dur)
		li = clampi(li, 0, lines.size() - 1)
		if _t >= 0.45 and li != _line_idx:
			_line_idx = li
			_sub_lb.text = String(lines[li])
			_sub_lb.modulate.a = 0.0
			var tw := create_tween()
			tw.tween_property(_sub_lb, "modulate:a", 1.0, 0.4)
	# 跳过按钮 1 秒后出现
	if _t > 1.0 or _shot_idx > 0:
		_skip_btn.modulate.a = minf(1.0, _skip_btn.modulate.a + delta * 2.0)
	if _t >= dur:
		_next_shot()

func _on_tap(event: InputEvent) -> void:
	if not _active or _done:
		return
	var pressed := false
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		pressed = true
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		pressed = true
	if pressed and _t > 1.0:
		_next_shot()

func skip_all() -> void:
	_finish()

func _finish() -> void:
	if _done or not _active:
		return
	_done = true
	_heart.stop()
	_fading = true
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 1.0, 0.55)
	tw.tween_callback(func() -> void:
		_active = false
		_root.visible = false
		emit_signal("finished"))
