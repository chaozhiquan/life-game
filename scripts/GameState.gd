extends Node
## GS autoload: 游戏状态 / 设置 / 存档 / 手机数据（账本·聊天·短信·生活圈·相册）

signal stats_changed
signal phone_changed

const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.json"

var money: int = 800
var health: int = 90
var mood: int = 80
var renyuan: int = 50
var day: int = 1
var phase: int = 0 # 0 白天 1 傍晚 2 夜晚
var rel: Dictionary = {}
var flags: Dictionary = {}
var order_state: int = 0 # 0 无单 1 待取餐 2 待送达
var order_pay: int = 0
var order_door: int = 0
var order_addr: String = ""
var order_left: float = 0.0 # 当前订单剩余秒数（0=不限时）
var online: bool = false # 疾风骑士上线状态（玩家自控工作时间）
var fatigue: int = 0 # 疲劳 0-100：上线跑单累积，下线/睡觉恢复
var orders_today: int = 0
var total_earned: int = 0
var total_orders: int = 0
var area: String = "home"
var settings: Dictionary = {"music": true, "sfx": true, "vibrate": true}

# ---- 一生版：家庭 / 人生阶段 ----
var family: String = "normal" # poor / normal / rich（出生 CG 时抽定）
var stage: String = "youngadult" # childhood / youth / youngadult
var age_years: int = 22 # 童年/少年阶段的年龄显示（青年起由 day 推算）
var birth_year: int = 2002

# ---- 手机数据 ----
var ledger: Array = [] # {day:int, text:String, amount:int}
var chats: Dictionary = {} # thread_id -> {unread:int, msgs:Array[{from:String,text:String}], beat:String}
var sms_list: Array = [] # {day:int, from:String, text:String, read:bool}
var moments_liked: Dictionary = {} # post_id -> bool
var album_unlocked: Array = ["street_dusk"]

func _ready() -> void:
	load_settings()

func age() -> int:
	if stage == "childhood" or stage == "youth":
		return age_years
	return 22 + (day - 1) / 12

func stage_name() -> String:
	match stage:
		"childhood":
			return "童年"
		"youth":
			return "少年"
	return "青年"

## 出生时抽家庭：贫穷 30% / 普通 60% / 富裕 10%
func roll_family() -> String:
	var r := randf()
	if r < 0.30:
		family = "poor"
	elif r < 0.90:
		family = "normal"
	else:
		family = "rich"
	return family

## 青年开局的钱（按家庭）：在离家进城的衔接点调用
func family_start_money() -> int:
	match family:
		"poor":
			return 300
		"rich":
			return 2000
	return 800

func phase_name() -> String:
	return ["白天", "傍晚", "夜晚"][phase]

func new_game() -> void:
	money = 800
	health = 90
	mood = 80
	renyuan = 50
	day = 1
	phase = 0
	rel = {"wangshu": 5, "liushen": 10, "laoli": 0, "xiaoyu": 0, "chenmo": 0,
		"zhangge": 10, "afeng": 10, "wunainai": 0, "xiaozhou": 0, "zhaodaye": 0}
	flags = {}
	order_state = 0
	order_pay = 0
	order_door = 0
	order_addr = ""
	order_left = 0.0
	online = false
	fatigue = 0
	orders_today = 0
	total_earned = 0
	total_orders = 0
	area = "home"
	family = "normal"
	stage = "youngadult"
	age_years = 22
	birth_year = 2002
	ledger = []
	chats = {}
	sms_list = []
	moments_liked = {}
	album_unlocked = ["street_dusk"]
	emit_signal("stats_changed")
	emit_signal("phone_changed")

func _fmt(v: int) -> String:
	return ("+" + str(v)) if v >= 0 else str(v)

## 应用属性变化，返回浮字文案数组；fx 带 "ledger" 时自动记账
func apply_fx(fx: Dictionary) -> Array:
	var out: Array = []
	if fx.has("money"):
		var dm := int(fx["money"])
		money = maxi(money + dm, -20000)
		out.append("钱 " + _fmt(dm))
		if fx.has("ledger"):
			ledger_add(String(fx["ledger"]), dm)
	if fx.has("health"):
		health = clampi(health + int(fx["health"]), 0, 100)
		out.append("健康 " + _fmt(int(fx["health"])))
	if fx.has("mood"):
		mood = clampi(mood + int(fx["mood"]), 0, 100)
		out.append("心情 " + _fmt(int(fx["mood"])))
	if fx.has("renyuan"):
		renyuan = clampi(renyuan + int(fx["renyuan"]), 0, 100)
		out.append("人缘 " + _fmt(int(fx["renyuan"])))
	for k in fx.keys():
		if String(k).begins_with("rel_"):
			var npc := String(k).trim_prefix("rel_")
			rel[npc] = clampi(int(rel.get(npc, 0)) + int(fx[k]), 0, 100)
			out.append("好感 " + _fmt(int(fx[k])))
	emit_signal("stats_changed")
	return out

func set_flag(f: String, v: Variant = true) -> void:
	flags[f] = v

func has_flag(f: String) -> bool:
	return bool(flags.get(f, false))

# ---------------- 手机数据操作 ----------------

func ledger_add(text: String, amount: int) -> void:
	ledger.append({"day": day, "text": text, "amount": amount})
	emit_signal("phone_changed")

func chat_thread(tid: String) -> Dictionary:
	if not chats.has(tid):
		chats[tid] = {"unread": 0, "msgs": [], "beat": ""}
	return chats[tid]

func chat_add(tid: String, from_who: String, text: String, unread: bool = true) -> void:
	var th := chat_thread(tid)
	(th["msgs"] as Array).append({"from": from_who, "text": text})
	if unread and from_who != "me":
		th["unread"] = int(th["unread"]) + 1
	emit_signal("phone_changed")

func chat_read(tid: String) -> void:
	var th := chat_thread(tid)
	th["unread"] = 0
	emit_signal("phone_changed")

func sms_add(from_who: String, text: String) -> void:
	sms_list.append({"day": day, "from": from_who, "text": text, "read": false})
	emit_signal("phone_changed")

func sms_unread() -> int:
	var n := 0
	for s in sms_list:
		if not bool(s.get("read", false)):
			n += 1
	return n

func total_unread() -> int:
	var n := sms_unread()
	for tid in chats.keys():
		n += int(chats[tid].get("unread", 0))
	return n

func unlock_album(id: String) -> void:
	if not album_unlocked.has(id):
		album_unlocked.append(id)
		emit_signal("phone_changed")

# ---------------- 存档 ----------------

func save_game() -> void:
	var data := {
		"money": money, "health": health, "mood": mood, "renyuan": renyuan,
		"day": day, "phase": phase, "rel": rel, "flags": flags,
		"order_state": order_state, "order_pay": order_pay, "order_door": order_door,
		"order_addr": order_addr, "orders_today": orders_today, "online": online, "fatigue": fatigue,
		"total_earned": total_earned, "total_orders": total_orders, "area": area,
		"ledger": ledger, "chats": chats, "sms_list": sms_list,
		"moments_liked": moments_liked, "album_unlocked": album_unlocked, "ver": 3,
		"family": family, "stage": stage, "age_years": age_years, "birth_year": birth_year,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	money = int(d.get("money", 800))
	health = int(d.get("health", 90))
	mood = int(d.get("mood", 80))
	renyuan = int(d.get("renyuan", 50))
	day = int(d.get("day", 1))
	phase = int(d.get("phase", 0))
	rel = d.get("rel", {})
	flags = d.get("flags", {})
	order_state = int(d.get("order_state", 0))
	order_pay = int(d.get("order_pay", 0))
	order_door = int(d.get("order_door", 0))
	order_addr = String(d.get("order_addr", ""))
	order_left = 0.0
	online = bool(d.get("online", false))
	fatigue = int(d.get("fatigue", 0))
	orders_today = int(d.get("orders_today", 0))
	total_earned = int(d.get("total_earned", 0))
	total_orders = int(d.get("total_orders", 0))
	area = String(d.get("area", "street"))
	ledger = d.get("ledger", [])
	chats = d.get("chats", {})
	sms_list = d.get("sms_list", [])
	moments_liked = d.get("moments_liked", {})
	album_unlocked = d.get("album_unlocked", ["street_dusk"])
	# 一生版迁移：旧存档（ver<3，无 stage 字段）一律落在青年小镇，家庭按普通
	family = String(d.get("family", "normal"))
	stage = String(d.get("stage", "youngadult"))
	age_years = int(d.get("age_years", 22))
	birth_year = int(d.get("birth_year", 2002))
	emit_signal("stats_changed")
	emit_signal("phone_changed")
	return true

# ---------------- 设置 ----------------

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in settings.keys():
			if parsed.has(k):
				settings[k] = bool(parsed[k])

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))
		f.close()
