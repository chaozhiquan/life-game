extends Control
## 开屏动画：黑场淡入 → 街道亮起、窗灯逐盏亮 → 骑手横穿 → 标题+署名 → 轻点开始
## 总时长约 4.2 秒；0.4 秒后点击任意处可跳过。

signal finished

var _done: bool = false
var _t: float = 0.0
var _can_skip: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# 黑底
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	# 街道图（cover 铺满）
	var street := TextureRect.new()
	street.texture = load("res://assets/scenes_art/street_dusk.webp")
	street.set_anchors_preset(Control.PRESET_FULL_RECT)
	street.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	street.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	street.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	street.modulate = Color(0.16, 0.16, 0.2, 1)
	add_child(street)
	# 光扫（加色混合的一道亮光）
	var sweep := TextureRect.new()
	sweep.texture = load("res://assets/sprites/sweep.png")
	var smat := CanvasItemMaterial.new()
	smat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sweep.material = smat
	sweep.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sweep.stretch_mode = TextureRect.STRETCH_SCALE
	sweep.size = Vector2(700, 648)
	sweep.position = Vector2(-760, 0)
	sweep.modulate = Color(1, 0.9, 0.7, 0.55)
	add_child(sweep)
	# 窗灯（逐盏亮起）
	var glow_tex: Texture2D = load("res://assets/sprites/glow.png")
	var glow_pos := [Vector2(180, 212), Vector2(270, 302), Vector2(470, 193), Vector2(579, 276),
		Vector2(733, 212), Vector2(862, 302), Vector2(996, 232)]
	var glows: Array = []
	for p in glow_pos:
		var g := TextureRect.new()
		g.texture = glow_tex
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_SCALE
		g.size = Vector2(110, 110)
		g.pivot_offset = Vector2(55, 55)
		g.position = p - Vector2(55, 55)
		g.modulate = Color(1.0, 0.78, 0.42, 0.0)
		add_child(g)
		glows.append(g)
	# 骑手组：车身 + 两轮 + 骑手上身
	var rider := Control.new()
	rider.position = Vector2(-320, 468)
	rider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rider)
	var torso := TextureRect.new()
	torso.texture = load("res://assets/sprites/rider_torso.png")
	torso.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	torso.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	torso.size = Vector2(120, 118)
	torso.position = Vector2(52, 0)
	torso.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rider.add_child(torso)
	var body := TextureRect.new()
	body.texture = load("res://assets/sprites/scooter_body.png")
	body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	body.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	body.size = Vector2(190, 108)
	body.position = Vector2(0, 44)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rider.add_child(body)
	var wheel_tex: Texture2D = load("res://assets/sprites/wheel.png")
	var wheels: Array = []
	for wx in [30.0, 138.0]:
		var w := TextureRect.new()
		w.texture = wheel_tex
		w.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		w.stretch_mode = TextureRect.STRETCH_SCALE
		w.size = Vector2(46, 46)
		w.pivot_offset = Vector2(23, 23)
		w.position = Vector2(wx, 106)
		w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rider.add_child(w)
		wheels.append(w)
	# 标题（带柔光层）——透明度只走 modulate，字体颜色保持不透明
	var title_glow := _mk_label("我们的一生", 98, Color(1.0, 0.8, 0.45))
	title_glow.position = Vector2(0, 168)
	title_glow.modulate.a = 0.0
	add_child(title_glow)
	var title := _mk_label("我们的一生", 96, Color(1, 0.98, 0.94))
	title.position = Vector2(0, 170)
	title.modulate.a = 0.0
	add_child(title)
	for lb in [title, title_glow]:
		lb.size = Vector2(1152, 140)
		lb.pivot_offset = Vector2(576, 70)
		lb.scale = Vector2(0.92, 0.92)
	# 署名（标题下方，柔和不抢眼）
	var credit := _mk_label("出品：小Q × Muse", 26, Color(1.0, 0.95, 0.85))
	credit.position = Vector2(0, 322)
	credit.size = Vector2(1152, 40)
	credit.modulate.a = 0.0
	add_child(credit)
	# 提示
	var hint := _mk_label("轻点任意处开始", 24, Color(1, 1, 1))
	hint.position = Vector2(0, 566)
	hint.size = Vector2(1152, 36)
	hint.modulate.a = 0.0
	add_child(hint)
	_play(street, sweep, glows, rider, wheels, torso, title, title_glow, credit, hint)

func _mk_label(text: String, fsize: int, color: Color) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", fsize)
	lb.add_theme_color_override("font_color", color)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lb

func _play(street: TextureRect, sweep: TextureRect, glows: Array, rider: Control, wheels: Array,
		torso: TextureRect, title: Label, title_glow: Label, credit: Label, hint: Label) -> void:
	await get_tree().create_timer(0.25).timeout
	AM.sfx("sleep", -8.0) # 一声轻柔的环境铃音
	var tw := create_tween()
	tw.tween_property(street, "modulate", Color(1, 1, 1, 1), 1.5)
	var tws := create_tween()
	tws.tween_property(sweep, "position:x", 1200.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tws.parallel().tween_property(sweep, "modulate:a", 0.0, 0.5).set_delay(1.1)
	# 窗灯逐盏亮
	for i in glows.size():
		var g: TextureRect = glows[i]
		var tg := create_tween()
		tg.tween_interval(0.65 + i * 0.16)
		tg.tween_property(g, "modulate:a", 0.85, 0.3)
	# 骑手横穿（约 1.5 秒）+ 车轮转 + 身体起伏
	await get_tree().create_timer(0.9).timeout
	if _done:
		return
	var tr := create_tween()
	tr.tween_property(rider, "position:x", 1420.0, 1.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for w in wheels:
		var tw2 := create_tween()
		tw2.tween_property(w, "rotation_degrees", 900.0, 1.55)
	var tb := create_tween()
	tb.set_loops(6)
	tb.tween_property(torso, "position:y", -4.0, 0.13)
	tb.tween_property(torso, "position:y", 0.0, 0.13)
	# 标题与署名
	await get_tree().create_timer(0.85).timeout
	if _done:
		return
	var tt := create_tween()
	tt.set_parallel(true)
	tt.tween_property(title, "modulate:a", 1.0, 0.8)
	tt.tween_property(title, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(title_glow, "modulate:a", 0.35, 0.8)
	tt.tween_property(credit, "modulate:a", 0.78, 0.7).set_delay(0.2)
	# 提示闪烁
	await get_tree().create_timer(0.6).timeout
	if _done:
		return
	_can_skip = true
	var th := create_tween()
	th.set_loops()
	th.tween_property(hint, "modulate:a", 0.9, 0.55)
	th.tween_property(hint, "modulate:a", 0.25, 0.55)
	# 播完自动进入
	await get_tree().create_timer(1.6).timeout
	_finish()

func _process(delta: float) -> void:
	_t += delta
	if _t > 0.4:
		_can_skip = true

func _input(event: InputEvent) -> void:
	if _done or not _can_skip:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	AM.sfx("click")
	emit_signal("finished")
	queue_free()
