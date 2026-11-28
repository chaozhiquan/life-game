extends CanvasLayer
## 手机系统：全屏手机 UI —— 疾风骑士接单 / 信鸽聊天 / 钱包账本 / 联系人 /
## 生活圈 / 相册 / 日历 / 短信。数据全部来自 GS（真实状态，非空壳）。

signal phone_closed

const INK := Color(0.09, 0.11, 0.15)
const SUB := Color(0.42, 0.46, 0.52)
const PAPER := Color(0.945, 0.957, 0.973)

var _root: Control
var _content: Control
var _status_lb: Label
var _back_btn: Button
var _screen: String = "" # "" = 主屏
var _open: bool = false
var _offers: Array = []
var _chat_thread: String = ""
var _chat_scroll: ScrollContainer
var _chat_box: VBoxContainer
var _jifeng_timer_lb: Label

func _init() -> void:
	layer = 40
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	# 手机机身
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	frame.custom_minimum_size = Vector2(600, 640)
	frame.position = Vector2((1152 - 600) * 0.5, 4)
	frame.size = Vector2(600, 640)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.11)
	sb.corner_radius_top_left = 26
	sb.corner_radius_top_right = 26
	sb.corner_radius_bottom_left = 26
	sb.corner_radius_bottom_right = 26
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	frame.add_theme_stylebox_override("panel", sb)
	_root.add_child(frame)
	var screen := PanelContainer.new()
	var sb2 := StyleBoxFlat.new()
	sb2.bg_color = PAPER
	sb2.corner_radius_top_left = 18
	sb2.corner_radius_top_right = 18
	sb2.corner_radius_bottom_left = 18
	sb2.corner_radius_bottom_right = 18
	screen.add_theme_stylebox_override("panel", sb2)
	frame.add_child(screen)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	screen.add_child(vb)
	# 状态栏
	var status := HBoxContainer.new()
	status.custom_minimum_size = Vector2(0, 40)
	vb.add_child(status)
	_status_lb = _mk_label("", 19, INK)
	_status_lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_child(_status_lb)
	var batt := _mk_label("电量 86%", 19, SUB)
	batt.autowrap_mode = TextServer.AUTOWRAP_OFF # 状态栏不换行，避免被压成竖排
	status.add_child(batt)
	# 顶栏（返回 + 标题 + 关闭）
	var topbar := HBoxContainer.new()
	topbar.custom_minimum_size = Vector2(0, 52)
	vb.add_child(topbar)
	_back_btn = Button.new()
	_back_btn.text = "‹ 返回"
	_back_btn.add_theme_font_size_override("font_size", 21)
	_back_btn.flat = true
	_back_btn.pressed.connect(_on_back)
	topbar.add_child(_back_btn)
	var close_btn := Button.new()
	close_btn.text = "关闭手机 ✕"
	close_btn.add_theme_font_size_override("font_size", 21)
	close_btn.flat = true
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	close_btn.pressed.connect(close_phone)
	topbar.add_child(close_btn)
	_content = Control.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.clip_contents = true
	vb.add_child(_content)
	GS.phone_changed.connect(_on_phone_changed)

func is_open() -> bool:
	return _open

func open_phone() -> void:
	_open = true
	_root.visible = true
	AM.sfx("pop", -4.0)
	_show_home()

func close_phone() -> void:
	_open = false
	_root.visible = false
	AM.sfx("pop", -4.0)
	emit_signal("phone_closed")

func _on_back() -> void:
	if _screen == "chat":
		_show_app("xinge")
	elif _screen != "":
		_show_home()

func _on_phone_changed() -> void:
	_refresh_status()
	if _open and _screen == "":
		_show_home()

func _refresh_status() -> void:
	_status_lb.text = "第 %d 天 · %s · %d 岁" % [GS.day, GS.phase_name(), GS.age()]

func _clear_content() -> void:
	for c in _content.get_children():
		c.queue_free()
	_jifeng_timer_lb = null
	_chat_scroll = null
	_chat_box = null

func _mk_label(text: String, size: int, color: Color = INK) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", color)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lb

func _scroll_page() -> Array:
	_clear_content()
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return [sc, vb]

func _app_title(vb: VBoxContainer, text: String) -> void:
	var lb := _mk_label(text, 27, INK)
	vb.add_child(lb)

# ---------------- 主屏 ----------------

func _show_home() -> void:
	_screen = ""
	_back_btn.visible = false
	_refresh_status()
	_clear_content()
	var grid := GridContainer.new()
	grid.columns = 4
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 18)
	_content.add_child(grid)
	var apps := [
		["jifeng", "疾风", "疾风骑士", Color(0.98, 0.55, 0.15), 0],
		["xinge", "信鸽", "信鸽", Color(0.16, 0.48, 0.95), _chat_unread()],
		["wallet", "钱包", "钱包账本", Color(0.15, 0.68, 0.38), 0],
		["contacts", "通讯", "联系人", Color(0.55, 0.40, 0.85), 0],
		["moments", "生活", "生活圈", Color(0.95, 0.45, 0.60), 0],
		["album", "相册", "相册", Color(0.15, 0.65, 0.75), 0],
		["calendar", "日历", "日历", Color(0.90, 0.30, 0.30), 0],
		["sms", "短信", "短信", Color(0.35, 0.55, 0.75), GS.sms_unread()],
	]
	for a in apps:
		grid.add_child(_make_icon(a[0], a[1], a[2], a[3], int(a[4])))
	var tip := _mk_label("提示：白天在「疾风骑士」接单赚钱；「信鸽」里大家会找你聊天，红点是未读消息。", 18, SUB)
	tip.position = Vector2(14, 470)
	_content.add_child(tip)

func _chat_unread() -> int:
	var n := 0
	for tid in GS.chats.keys():
		n += int(GS.chats[tid].get("unread", 0))
	return n

func _make_icon(app_id: String, glyph: String, app_name: String, color: Color, badge: int) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(128, 138)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(92, 92)
	btn.position = Vector2(18, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 20
	sb.corner_radius_top_right = 20
	sb.corner_radius_bottom_left = 20
	sb.corner_radius_bottom_right = 20
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = color.lightened(0.12)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sbh)
	btn.text = glyph
	btn.add_theme_font_size_override("font_size", 27)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.pressed.connect(func() -> void:
		AM.sfx("click")
		_show_app(app_id))
	wrap.add_child(btn)
	var lb := _mk_label(app_name, 19, INK)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.position = Vector2(0, 98)
	lb.size = Vector2(128, 26)
	wrap.add_child(lb)
	if badge > 0:
		var bg := Label.new()
		bg.text = str(badge)
		bg.add_theme_font_size_override("font_size", 17)
		bg.add_theme_color_override("font_color", Color.WHITE)
		bg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.92, 0.22, 0.25)
		bsb.corner_radius_top_left = 11
		bsb.corner_radius_top_right = 11
		bsb.corner_radius_bottom_left = 11
		bsb.corner_radius_bottom_right = 11
		bg.add_theme_stylebox_override("normal", bsb)
		bg.custom_minimum_size = Vector2(26, 24)
		bg.position = Vector2(88, -4)
		bg.size = Vector2(30, 24)
		wrap.add_child(bg)
	return wrap

func _show_app(app_id: String) -> void:
	_screen = app_id
	_back_btn.visible = true
	match app_id:
		"jifeng": _show_jifeng()
		"xinge": _show_threads()
		"wallet": _show_wallet()
		"contacts": _show_contacts()
		"moments": _show_moments()
		"album": _show_album()
		"calendar": _show_calendar()
		"sms": _show_sms()

func _process(_delta: float) -> void:
	if _open and _screen == "jifeng" and _jifeng_timer_lb != null and is_instance_valid(_jifeng_timer_lb):
		if GS.order_state > 0 and GS.order_left > 0.0:
			var s := int(ceil(GS.order_left))
			_jifeng_timer_lb.text = "剩余时间 %d:%02d（超时会收到差评）" % [s / 60, s % 60]

# ---------------- 疾风骑士（接单） ----------------

func _gen_offers() -> void:
	_offers.clear()
	var pool := PhoneData.ORDER_POOL.duplicate()
	pool.shuffle()
	for i in mini(3, pool.size()):
		var o: Dictionary = pool[i].duplicate()
		o["pay"] = randi_range(int(o["pay_min"]), int(o["pay_max"]))
		_offers.append(o)

func _show_jifeng() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "疾风骑士 · 骑手端")
	# 状态卡：上线/下线开关 + 疲劳
	var scard := _card()
	var sv := VBoxContainer.new()
	scard.add_child(sv)
	var srow := HBoxContainer.new()
	var st := _mk_label("当前状态：" + ("上线中 · 正在接单" if GS.online else "已下线 · 休息中"), 22,
		Color(0.12, 0.55, 0.25) if GS.online else SUB)
	st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(st)
	var tgl := Button.new()
	tgl.text = "下线休息" if GS.online else "上线接单"
	tgl.add_theme_font_size_override("font_size", 22)
	tgl.custom_minimum_size = Vector2(140, 50)
	UITheme.style_button(tgl, UITheme.INK_SOFT if GS.online else UITheme.GREEN, 12)
	tgl.pressed.connect(func() -> void:
		GS.online = not GS.online
		AM.sfx("success" if GS.online else "click")
		AM.vibrate(30)
		if GS.online and _offers.is_empty():
			_gen_offers()
		GS.emit_signal("phone_changed")
		_show_jifeng())
	srow.add_child(tgl)
	sv.add_child(srow)
	var fbar := ProgressBar.new()
	fbar.min_value = 0
	fbar.max_value = 100
	fbar.value = GS.fatigue
	fbar.custom_minimum_size = Vector2(0, 14)
	fbar.show_percentage = false
	sv.add_child(fbar)
	var fword := "状态不错" if GS.fatigue < 40 else ("有点累了" if GS.fatigue < 60 else ("很疲惫，健康在下降" if GS.fatigue < 85 else "累到极限了，先下线吧"))
	sv.add_child(_mk_label("疲劳 %d / 100 · %s（下线或睡觉恢复）" % [GS.fatigue, fword], 19, SUB))
	vb.add_child(scard)
	if not GS.online and GS.order_state == 0:
		vb.add_child(_mk_label("下线状态不刷单、不派单。这段时间是你的：逛逛街、找人聊聊天，或者回出租屋睡觉。", 20, SUB))
		return
	if not GS.has_flag("f_intro_done"):
		vb.add_child(_mk_label("完成入行报到后，这里会刷出真实订单。先去外卖站找王叔报到吧。", 21, SUB))
		return
	if GS.order_state > 0:
		var card := _card()
		var cv := VBoxContainer.new()
		card.add_child(cv)
		cv.add_child(_mk_label("进行中的订单", 23, INK))
		var step1 := "① 取餐：老李餐馆" + ("（已取餐 ✓）" if GS.order_state == 2 else "（待取餐）")
		cv.add_child(_mk_label(step1, 21, INK))
		cv.add_child(_mk_label("② 送达：" + GS.order_addr, 21, INK))
		cv.add_child(_mk_label("报酬：%d 元" % GS.order_pay, 21, Color(0.85, 0.45, 0.1)))
		_jifeng_timer_lb = _mk_label("", 20, Color(0.85, 0.3, 0.25))
		cv.add_child(_jifeng_timer_lb)
		vb.add_child(card)
		vb.add_child(_mk_label("关掉手机，去餐馆/顾客家，走到跟前点互动键就行。", 19, SUB))
		return
	if GS.phase != 0:
		vb.add_child(_mk_label("现在是%s，接单通道休息中。白天再来刷单吧。" % GS.phase_name(), 21, SUB))
		return
	if _offers.is_empty():
		_gen_offers()
	for o in _offers:
		var offer: Dictionary = o
		var card := _card()
		var cv := VBoxContainer.new()
		card.add_child(cv)
		cv.add_child(_mk_label("取餐：%s" % offer["from"], 22, INK))
		cv.add_child(_mk_label("送达：%s" % offer["addr"], 21, SUB))
		var hb := HBoxContainer.new()
		var info := _mk_label("报酬 %d 元 · 时限 %d 分钟" % [int(offer["pay"]), int(offer["mins"])], 21, Color(0.85, 0.45, 0.1))
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info)
		var btn := Button.new()
		btn.text = "接单"
		btn.add_theme_font_size_override("font_size", 22)
		btn.custom_minimum_size = Vector2(110, 48)
		UITheme.style_primary(btn, 12)
		btn.pressed.connect(_accept_order.bind(offer))
		hb.add_child(btn)
		cv.add_child(hb)
		vb.add_child(card)
	var rb := Button.new()
	rb.text = "刷新订单"
	rb.add_theme_font_size_override("font_size", 21)
	rb.custom_minimum_size = Vector2(0, 48)
	UITheme.style_button(rb, UITheme.INK_SOFT, 12)
	rb.pressed.connect(func() -> void:
		AM.sfx("click")
		_gen_offers()
		_show_jifeng())
	vb.add_child(rb)

func _accept_order(offer: Dictionary) -> void:
	GS.order_state = 1
	GS.order_pay = int(offer["pay"])
	GS.order_door = int(offer["door"])
	GS.order_addr = String(offer["addr"])
	GS.order_left = float(offer["mins"]) * 60.0
	_offers.clear()
	AM.sfx("success")
	AM.vibrate(40)
	_show_jifeng()

func _card() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	return p

# ---------------- 信鸽（聊天） ----------------

func _show_threads() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "信鸽")
	var shown := false
	for tid in PhoneData.THREAD_ORDER:
		var th: Dictionary = GS.chats.get(tid, {})
		var msgs: Array = th.get("msgs", [])
		if msgs.is_empty() and not GS.has_flag("met_" + tid):
			continue
		shown = true
		var meta: Dictionary = PhoneData.CONTACTS[tid]
		var row := Button.new()
		row.custom_minimum_size = Vector2(0, 76)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color.WHITE
		rsb.corner_radius_top_left = 12
		rsb.corner_radius_top_right = 12
		rsb.corner_radius_bottom_left = 12
		rsb.corner_radius_bottom_right = 12
		rsb.content_margin_left = 10
		rsb.content_margin_top = 8
		rsb.content_margin_bottom = 8
		row.add_theme_stylebox_override("normal", rsb)
		var rsb2 := rsb.duplicate() as StyleBoxFlat
		rsb2.bg_color = Color(0.93, 0.93, 0.95)
		row.add_theme_stylebox_override("hover", rsb2)
		row.add_theme_stylebox_override("pressed", rsb2)
		row.add_theme_color_override("font_color", INK)
		row.add_theme_color_override("font_hover_color", INK)
		var last := ""
		if not msgs.is_empty():
			last = String(msgs[msgs.size() - 1].get("text", ""))
		var badge := ""
		if int(th.get("unread", 0)) > 0:
			badge = "（%d 条未读）" % int(th["unread"])
		row.text = "  %s  %s\n  %s" % [String(meta["name"]), badge, last]
		row.add_theme_font_size_override("font_size", 21)
		row.pressed.connect(func() -> void:
			AM.sfx("click")
			_show_chat(tid))
		vb.add_child(row)
	if not shown:
		vb.add_child(_mk_label("还没有消息。认识的人多了，这里就热闹了。", 20, SUB))

func _show_chat(tid: String) -> void:
	_screen = "chat"
	_chat_thread = tid
	GS.chat_read(tid)
	GS.set_flag("met_" + tid)
	_clear_content()
	var meta: Dictionary = PhoneData.CONTACTS[tid]
	var title := _mk_label(String(meta["name"]), 24, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.position = Vector2(6, 0)
	title.size = Vector2(500, 38)
	_content.add_child(title)
	_chat_scroll = ScrollContainer.new()
	_chat_scroll.position = Vector2(0, 40)
	_chat_scroll.size = Vector2(580, 400)
	_content.add_child(_chat_scroll)
	_chat_box = VBoxContainer.new()
	_chat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_box.add_theme_constant_override("separation", 8)
	_chat_scroll.add_child(_chat_box)
	var th := GS.chat_thread(tid)
	for m in th["msgs"]:
		_add_bubble(String(m.get("from", "npc")), String(m.get("text", "")), tid)
	# 底部：剧情选项 或 闲聊发送
	var bottom := VBoxContainer.new()
	bottom.position = Vector2(0, 448)
	bottom.size = Vector2(580, 130)
	bottom.add_theme_constant_override("separation", 6)
	_content.add_child(bottom)
	var pending: Array = th.get("pending", [])
	if not pending.is_empty():
		bottom.add_child(_mk_label("选择回复：", 19, SUB))
		for o in pending:
			var opt: Dictionary = o
			var b := Button.new()
			b.text = String(opt.get("text", ""))
			b.add_theme_font_size_override("font_size", 20)
			b.custom_minimum_size = Vector2(0, 44)
			UITheme.style_button(b, UITheme.ACCENT, 12)
			if opt.has("need_money") and GS.money < int(opt["need_money"]):
				b.disabled = true
				b.text += "（钱不够）"
			b.pressed.connect(_choose_chat_option.bind(tid, opt))
			bottom.add_child(b)
	else:
		var send := Button.new()
		send.text = "说点什么…"
		send.add_theme_font_size_override("font_size", 21)
		send.custom_minimum_size = Vector2(0, 48)
		UITheme.style_button(send, UITheme.INK_SOFT, 12)
		send.pressed.connect(_send_casual.bind(tid))
		bottom.add_child(send)
	_scroll_chat_bottom()

func _add_bubble(from_who: String, text: String, tid: String) -> void:
	if _chat_box == null:
		return
	var row := HBoxContainer.new()
	var bubble := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	var lb := Label.new()
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.custom_minimum_size = Vector2(0, 0)
	lb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lb.add_theme_font_size_override("font_size", 21)
	if from_who == "me":
		sb.bg_color = Color(0.55, 0.85, 0.45)
		lb.add_theme_color_override("font_color", Color(0.05, 0.15, 0.05))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	else:
		sb.bg_color = Color.WHITE
		lb.add_theme_color_override("font_color", INK)
		if tid == "group_riders" and from_who != "npc":
			var sender: Dictionary = PhoneData.CONTACTS.get(from_who, {})
			lb.text = "%s：\n" % String(sender.get("name", ""))
	lb.text += text
	# 气泡宽度：按文本估算（中文约 21px/字），取最长一行，最宽 400
	var est := 0.0
	var best := 0.0
	for ch in lb.text:
		if ch == "\n":
			best = maxf(best, est)
			est = 0.0
			continue
		est += 21.5 if ch.unicode_at(0) > 0x2000 else 11.0
		if est >= 400.0:
			best = 400.0
			break
	best = maxf(best, est)
	lb.custom_minimum_size = Vector2(minf(best + 2.0, 400.0), 0)
	bubble.add_theme_stylebox_override("panel", sb)
	bubble.add_child(lb)
	bubble.custom_minimum_size = Vector2(0, 0)
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if from_who == "me" else Control.SIZE_SHRINK_BEGIN
	row.add_child(bubble)
	_chat_box.add_child(row)

func _scroll_chat_bottom() -> void:
	await get_tree().process_frame
	if _chat_scroll:
		_chat_scroll.scroll_vertical = 100000

func _choose_chat_option(tid: String, opt: Dictionary) -> void:
	AM.sfx("click")
	GS.chat_add(tid, "me", String(opt.get("text", "")), false)
	if opt.has("fx"):
		GS.apply_fx(opt["fx"])
	if opt.has("flag"):
		GS.set_flag(String(opt["flag"]), opt.get("flag_value", true))
	var th := GS.chat_thread(tid)
	th["pending"] = []
	for r in opt.get("reply", []):
		GS.chat_add(tid, String(r.get("from", "npc")), String(r.get("text", "")), false)
	_show_chat(tid)

func _send_casual(tid: String) -> void:
	AM.sfx("pop", -4.0)
	var me_lines: Array = PhoneData.CASUAL_ME
	GS.chat_add(tid, "me", String(me_lines[randi() % me_lines.size()]), false)
	_show_chat(tid)
	await get_tree().create_timer(0.7).timeout
	if not _open or _screen != "chat" or _chat_thread != tid:
		return
	var replies: Array = PhoneData.CASUAL_REPLIES.get(tid, ["嗯。"])
	var idx := int(GS.flags.get("casual_idx_" + tid, 0))
	GS.flags["casual_idx_" + tid] = idx + 1
	var from_who := "npc"
	if tid == "group_riders":
		from_who = ["afeng", "zhangge", "wangshu"][idx % 3]
	GS.chat_add(tid, from_who, String(replies[idx % replies.size()]), false)
	AM.sfx("pop", -2.0)
	_show_chat(tid)

# ---------------- 钱包账本 ----------------

func _show_wallet() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "钱包账本")
	vb.add_child(_mk_label("当前存款：%d 元" % GS.money, 26, Color(0.12, 0.5, 0.25)))
	vb.add_child(_mk_label("累计收入 %d 元 · 累计送单 %d 单" % [GS.total_earned, GS.total_orders], 19, SUB))
	if GS.ledger.is_empty():
		vb.add_child(_mk_label("暂无流水。交房租、送单收入都会记在这里。", 20, SUB))
		return
	var items := GS.ledger.duplicate()
	items.reverse()
	for e in items:
		var amt := int(e.get("amount", 0))
		var row := _mk_label("第 %d 天 · %s · %s%d 元" % [int(e.get("day", 1)), String(e.get("text", "")), ("+" if amt >= 0 else ""), amt],
			20, Color(0.12, 0.5, 0.25) if amt >= 0 else Color(0.8, 0.3, 0.25))
		vb.add_child(row)

# ---------------- 联系人 ----------------

func _show_contacts() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "联系人")
	for tid in PhoneData.THREAD_ORDER:
		if tid == "group_riders":
			continue
		var meta: Dictionary = PhoneData.CONTACTS[tid]
		var card := _card()
		var cv := VBoxContainer.new()
		card.add_child(cv)
		if GS.has_flag("met_" + tid) or GS.chats.has(tid):
			var rv := int(GS.rel.get(tid, 0))
			cv.add_child(_mk_label("%s · %s" % [String(meta["name"]), String(meta["role"])], 22, INK))
			cv.add_child(_mk_label("好感 %d / 100 %s" % [rv, "（很亲近）" if rv >= 60 else ("（渐渐熟了）" if rv >= 30 else "")], 20, SUB))
			var bar := ProgressBar.new()
			bar.min_value = 0
			bar.max_value = 100
			bar.value = rv
			bar.custom_minimum_size = Vector2(0, 14)
			bar.show_percentage = false
			cv.add_child(bar)
		else:
			cv.add_child(_mk_label("？？？ · 尚未相遇", 22, SUB))
		vb.add_child(card)

# ---------------- 生活圈 ----------------

func _show_moments() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "生活圈")
	var any := false
	for p in PhoneData.MOMENTS:
		if GS.day < int(p["day"]):
			continue
		any = true
		var meta: Dictionary = PhoneData.CONTACTS[String(p["npc"])]
		var card := _card()
		var cv := VBoxContainer.new()
		card.add_child(cv)
		cv.add_child(_mk_label("%s · 第 %d 天" % [String(meta["name"]), int(p["day"])], 21, Color(0.16, 0.48, 0.95)))
		cv.add_child(_mk_label(String(p["text"]), 21, INK))
		var liked := bool(GS.moments_liked.get(String(p["id"]), false))
		var hb := HBoxContainer.new()
		var cnt := _mk_label("赞 %d" % (int(p["likes"]) + (1 if liked else 0)), 19, SUB)
		cnt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(cnt)
		var btn := Button.new()
		btn.text = "已赞 ♥" if liked else "点赞 ♡"
		btn.add_theme_font_size_override("font_size", 19)
		btn.pressed.connect(func() -> void:
			GS.moments_liked[String(p["id"])] = not liked
			GS.emit_signal("phone_changed")
			AM.sfx("pop", -4.0)
			_show_moments())
		hb.add_child(btn)
		cv.add_child(hb)
		vb.add_child(card)
	if not any:
		vb.add_child(_mk_label("还没有动态。大家的生活，才刚刚开始。", 20, SUB))

# ---------------- 相册 ----------------

func _show_album() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "相册")
	vb.add_child(_mk_label("走过的地方、经历的事，都会存进这里。（已解锁 %d 张）" % GS.album_unlocked.size(), 19, SUB))
	for id in PhoneData.ALBUM.keys():
		if not GS.album_unlocked.has(id):
			continue
		var info: Dictionary = PhoneData.ALBUM[id]
		var tex: Texture2D = load(String(info["tex"]))
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(540, 240)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		vb.add_child(tr)
		vb.add_child(_mk_label(String(info["title"]), 20, INK))

# ---------------- 日历 ----------------

func _show_calendar() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "日历")
	vb.add_child(_mk_label("第 %d 天" % GS.day, 40, INK))
	var month := (GS.day - 1) % 12 + 1
	vb.add_child(_mk_label("%d 岁 · %s · 人生阶段：青年" % [GS.age(), ["一月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月"][month - 1]], 22, SUB))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var names := ["一月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "十一月", "十二月"]
	for i in 12:
		var cell := Button.new()
		cell.text = names[i]
		cell.disabled = true
		cell.custom_minimum_size = Vector2(120, 52)
		cell.add_theme_font_size_override("font_size", 20)
		if i == month - 1:
			cell.text += "\n· 今天"
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.98, 0.75, 0.35)
			sb.corner_radius_top_left = 8
			sb.corner_radius_top_right = 8
			sb.corner_radius_bottom_left = 8
			sb.corner_radius_bottom_right = 8
			cell.add_theme_stylebox_override("disabled", sb)
			cell.add_theme_color_override("font_disabled_color", INK)
		grid.add_child(cell)
	vb.add_child(grid)
	var goal := ""
	if not GS.has_flag("f_intro_done"):
		goal = "阶段目标：完成入行第一天——去外卖站报到，送出第一单。"
	elif GS.total_orders < 10:
		goal = "阶段目标：站稳脚跟——累计送达 10 单（当前 %d 单），照顾好第一个老顾客。" % GS.total_orders
	else:
		goal = "阶段目标：攒下第一笔存款，把日子过出样子来。"
	vb.add_child(_mk_label(goal, 21, Color(0.85, 0.45, 0.1)))

# ---------------- 短信 ----------------

func _show_sms() -> void:
	var parts := _scroll_page()
	var vb: VBoxContainer = parts[1]
	_app_title(vb, "短信")
	if GS.sms_list.is_empty():
		vb.add_child(_mk_label("暂无短信。", 20, SUB))
	for s in GS.sms_list:
		var card := _card()
		var cv := VBoxContainer.new()
		card.add_child(cv)
		cv.add_child(_mk_label("%s · 第 %d 天" % [String(s.get("from", "")), int(s.get("day", 1))], 20, Color(0.16, 0.48, 0.95)))
		cv.add_child(_mk_label(String(s.get("text", "")), 20, INK))
		vb.add_child(card)
		s["read"] = true
	GS.emit_signal("phone_changed")
