extends Control
## 开屏动画：黑场淡入 → 生命之树亮起、小镇窗灯逐盏亮、落叶缓缓飘 → 标题+署名 → 停住等玩家轻点开始（不再自动进入）

signal finished

var _done: bool = false
var _t: float = 0.0
var _can_skip: bool = false
var _leaves: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# 黑底
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	# 生命之树主图（cover 铺满）——游戏讲的是一生，首页就该是这棵树
	var bg := TextureRect.new()
	bg.texture = load("res://assets/scenes_art/title_tree.webp")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.modulate = Color(0.16, 0.16, 0.2, 1)
	add_child(bg)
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
	# 小镇窗灯（画面下方小镇区域，逐盏亮起）
	var glow_tex: Texture2D = load("res://assets/sprites/glow.png")
	var glow_pos := [Vector2(110, 566), Vector2(238, 596), Vector2(352, 540), Vector2(620, 614),
		Vector2(742, 596), Vector2(905, 566), Vector2(1036, 592)]
	var glows: Array = []
	for p in glow_pos:
		var g := TextureRect.new()
		g.texture = glow_tex
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_SCALE
		g.size = Vector2(84, 84)
		g.pivot_offset = Vector2(42, 42)
		g.position = p - Vector2(42, 42)
		g.modulate = Color(1.0, 0.78, 0.42, 0.0)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(g)
		glows.append(g)
	# 飘落的叶子：金、绿、粉三色，从树冠缓缓落下
	var leaf_colors := [Color(1.0, 0.75, 0.30), Color(0.55, 0.85, 0.45), Color(1.0, 0.72, 0.80), Color(0.95, 0.60, 0.25)]
	for i in 14:
		var leaf := TextureRect.new()
		leaf.texture = glow_tex
		leaf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		leaf.stretch_mode = TextureRect.STRETCH_SCALE
		var sz := randf_range(9.0, 17.0)
		leaf.size = Vector2(sz, sz)
		var x0 := randf_range(60.0, 1090.0)
		leaf.position = Vector2(x0, randf_range(-20.0, 300.0))
		leaf.modulate = Color(leaf_colors[i % leaf_colors.size()], 0.55)
		leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(leaf)
		_leaves.append({"n": leaf, "sp": randf_range(13.0, 26.0), "ph": randf() * TAU,
			"x0": x0, "sway": randf_range(14.0, 30.0)})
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
	_play(bg, sweep, glows, title, title_glow, credit, hint)

func _mk_label(text: String, fsize: int, color: Color) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", fsize)
	lb.add_theme_color_override("font_color", color)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lb

func _play(bg: TextureRect, sweep: TextureRect, glows: Array,
		title: Label, title_glow: Label, credit: Label, hint: Label) -> void:
	await get_tree().create_timer(0.25).timeout
	AM.sfx("sleep", -8.0) # 一声轻柔的环境铃音
	var tw := create_tween()
	tw.tween_property(bg, "modulate", Color(1, 1, 1, 1), 1.5)
	var tws := create_tween()
	tws.tween_property(sweep, "position:x", 1200.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tws.parallel().tween_property(sweep, "modulate:a", 0.0, 0.5).set_delay(1.1)
	# 小镇窗灯逐盏亮
	for i in glows.size():
		var g: TextureRect = glows[i]
		var tg := create_tween()
		tg.tween_interval(0.65 + i * 0.16)
		tg.tween_property(g, "modulate:a", 0.85, 0.3)
	# 标题与署名
	await get_tree().create_timer(1.75).timeout
	if _done:
		return
	var tt := create_tween()
	tt.set_parallel(true)
	tt.tween_property(title, "modulate:a", 1.0, 0.8)
	tt.tween_property(title, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(title_glow, "modulate:a", 0.35, 0.8)
	tt.tween_property(credit, "modulate:a", 0.78, 0.7).set_delay(0.2)
	# 提示闪烁，然后停住等玩家轻点——不再自动进入
	await get_tree().create_timer(0.6).timeout
	if _done:
		return
	_can_skip = true
	var th := create_tween()
	th.set_loops()
	th.tween_property(hint, "modulate:a", 0.9, 0.55)
	th.tween_property(hint, "modulate:a", 0.25, 0.55)

func _process(delta: float) -> void:
	_t += delta
	if _t > 0.4:
		_can_skip = true
	for lf in _leaves:
		var n: TextureRect = lf["n"]
		n.position.y += float(lf["sp"]) * delta
		n.position.x = float(lf["x0"]) + sin(_t * 0.9 + float(lf["ph"])) * float(lf["sway"])
		if n.position.y > 430.0:
			n.position.y = -20.0
			lf["x0"] = randf_range(60.0, 1090.0)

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
