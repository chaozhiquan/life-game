class_name PhoneData
## 手机系统内容数据：联系人 / 订单池 / 聊天剧情节拍 / 生活圈

const CONTACTS := {
	"wangshu": {"name": "王叔", "role": "外卖站站长", "color": Color(0.85, 0.45, 0.20)},
	"zhangge": {"name": "张哥", "role": "老骑手", "color": Color(0.30, 0.55, 0.85)},
	"afeng": {"name": "阿峰", "role": "骑手", "color": Color(0.35, 0.70, 0.45)},
	"liushen": {"name": "刘婶", "role": "房东", "color": Color(0.85, 0.55, 0.65)},
	"laoli": {"name": "老李", "role": "餐馆老板", "color": Color(0.80, 0.60, 0.25)},
	"xiaoyu": {"name": "小雨", "role": "餐馆服务员", "color": Color(0.55, 0.75, 0.90)},
	"chenmo": {"name": "陈默", "role": "便利店夜班", "color": Color(0.45, 0.45, 0.75)},
	"wunainai": {"name": "吴奶奶", "role": "老顾客", "color": Color(0.70, 0.60, 0.85)},
	"group_riders": {"name": "骑手群", "role": "王叔、张哥、阿峰和你", "color": Color(0.25, 0.65, 0.65)},
}

const THREAD_ORDER := ["group_riders", "zhangge", "wangshu", "wunainai", "liushen", "laoli", "xiaoyu", "chenmo", "afeng"]

const ORDER_POOL := [
	{"from": "老李餐馆", "addr": "梧桐巷口 3 号楼 502 室", "door": 0, "pay_min": 24, "pay_max": 32, "mins": 5},
	{"from": "老李餐馆", "addr": "河畔小区 7 栋 1101 室", "door": 1, "pay_min": 28, "pay_max": 38, "mins": 6},
	{"from": "老李餐馆", "addr": "城中村小巷深处 · 吴奶奶家", "door": 2, "pay_min": 20, "pay_max": 26, "mins": 4},
	{"from": "老李餐馆", "addr": "河畔小区 2 栋 303 室", "door": 1, "pay_min": 22, "pay_max": 30, "mins": 5},
	{"from": "老李餐馆", "addr": "梧桐巷口 5 号楼 201 室", "door": 0, "pay_min": 25, "pay_max": 33, "mins": 5},
]

const DOOR_NAMES := ["梧桐巷口的住户家", "河畔小区的住户家", "吴奶奶家"]

## 聊天剧情节拍：触发后写入消息；choice 的选项带 fx/flag/reply
const BEATS := {
	"wangshu_welcome": {
		"thread": "wangshu",
		"msgs": [
			{"from": "npc", "text": "我是王建国，站里都叫我王叔。单子都在手机里那个「疾风骑士」上刷，自己接自己的。"},
			{"from": "npc", "text": "站点是歇脚的地方，也是你的家。有事，群里或者直接来站里找我。"},
		],
	},
	"zhangge_borrow": {
		"thread": "zhangge",
		"msgs": [
			{"from": "npc", "text": "兄弟，在不？有件事……我都不好意思开口。"},
			{"from": "npc", "text": "我妈住院了，手术费还差 500。你手头宽裕不？发了工资我立马还你。"},
		],
		"choice": {"options": [
			{"text": "借他 500（张哥，咱俩谁跟谁）", "need_money": 500,
				"fx": {"money": -500, "rel_zhangge": 15, "ledger": "借给张哥"},
				"flag": "f_zhangge_lend", "flag_value": "a",
				"reply": [{"from": "npc", "text": "兄弟！啥也不说了，这份情我记着。等我妈手术完，我请你喝酒。"}]},
			{"text": "先借 200 应急", "need_money": 200,
				"fx": {"money": -200, "rel_zhangge": 5, "ledger": "借给张哥"},
				"flag": "f_zhangge_lend", "flag_value": "b",
				"reply": [{"from": "npc", "text": "够了够了，剩下的我再想办法。谢了兄弟。"}]},
			{"text": "不好意思张哥，我最近也紧", "fx": {"rel_zhangge": -10, "mood": -5},
				"flag": "f_zhangge_lend", "flag_value": "c",
				"reply": [{"from": "npc", "text": "没事没事，谁还没个紧的时候。我再问问别人。"}]},
		]},
	},
	"zhangge_repay": {
		"thread": "zhangge",
		"msgs": [
			{"from": "npc", "text": "兄弟，我妈手术顺利！钱还你，一分不少。"},
			{"from": "npc", "text": "还有件事……下次见面说。先忙，改天喝酒！"},
		],
	},
	"wunainai_hello": {
		"thread": "wunainai",
		"msgs": [
			{"from": "npc", "text": "小伙子，我是巷子里的吴奶奶。昨天你送的粥，热乎。"},
			{"from": "npc", "text": "我眼睛花，打字慢，你别嫌弃。以后点单，还找你。"},
		],
		"choice": {"options": [
			{"text": "奶奶您客气了，有事随时喊我", "fx": {"rel_wunainai": 10, "mood": 3},
				"reply": [{"from": "npc", "text": "哎，好孩子。我儿子在外地，要是有你一半贴心就好了。"}]},
			{"text": "好的奶奶，我先忙了", "fx": {"rel_wunainai": 2},
				"reply": [{"from": "npc", "text": "去吧去吧，路上慢点。"}]},
		]},
	},
	"group_day2": {
		"thread": "group_riders",
		"msgs": [
			{"from": "afeng", "text": "今天一个顾客，地址写的是「地球」，备注「到了打电话」。我打过去，他说他在火星。"},
			{"from": "zhangge", "text": "哈哈哈哈，那你给他送火星去，单价高。"},
			{"from": "wangshu", "text": "少贫。下午要下雨，雨具都带齐。"},
		],
	},
	"group_day3": {
		"thread": "group_riders",
		"msgs": [
			{"from": "zhangge", "text": "跟大伙报个平安：我妈手术顺利，谢谢大家惦记。"},
			{"from": "afeng", "text": "张哥需要帮忙言语一声，兄弟们都在。"},
			{"from": "wangshu", "text": "好好养着。站里给你留着单，不急。"},
		],
	},
	"liushen_sms_chat": {
		"thread": "liushen",
		"msgs": [
			{"from": "npc", "text": "小伙子，饺子给你放门口了，趁热吃。房租不急，月底前补齐就行。"},
		],
	},
}

## 普通闲聊：玩家可选发送句 + NPC 轮换回复
const CASUAL_ME := ["今天单多吗？", "刚送完一单，歇口气。", "这座城的夜景，其实挺好看的。", "吃饭了吗？"]
const CASUAL_REPLIES := {
	"wangshu": ["嗯。", "少说话，多跑单。——开玩笑的，注意安全。", "站里有热水，自己倒。"],
	"zhangge": ["刚歇着，腿都不是自己的了。", "兄弟，跑单悠着点，钱是挣不完的。", "改天撸串，我请。"],
	"afeng": ["我又攒了 200！离回老家开店又近一步。", "今天那个顾客给了五星，美滋滋。", "你说，县城的店，卖啥最稳？"],
	"liushen": ["饺子还有，下回自己上来拿。", "天冷了，多穿点。", "你那屋灯泡还闪不闪了？闪我让师傅看看。"],
	"laoli": ["店里正忙，回头聊。", "下回你来，叔给你多加个蛋。", "小雨那丫头，又躲后面看书呢。"],
	"xiaoyu": ["我今天背了 20 个单词！", "你说，我能考上吗？……算了，我先忙了。", "新菜酸菜鱼，我试吃了，绝了。"],
	"chenmo": ["夜里安静，适合想事情。", "刚有个客人买了两桶泡面，一看就是加班的。", "你也注意休息。"],
	"wunainai": ["人老了，觉少。你们年轻人要睡好。", "今天的粥，我自己煮的，放了红枣。", "巷口那棵桂花树，开花了，香得很。"],
	"group_riders": ["（群里暂时没人说话）", "阿峰：+1", "张哥：都早点休息，明天还有硬仗。"],
}

const MOMENTS := [
	{"id": "m1", "npc": "xiaoyu", "day": 1, "likes": 12, "text": "今天店里来了个新骑手，李叔送了他一个卤蛋。跑腿的人啊，都不容易。"},
	{"id": "m2", "npc": "afeng", "day": 2, "likes": 23, "text": "攒钱进度 82%！再干三个月，回老家盘个小店，到时候都来捧场。"},
	{"id": "m3", "npc": "laoli", "day": 2, "likes": 31, "text": "明日新菜：酸菜鱼。老顾客八折，骑手兄弟免费加蛋。"},
	{"id": "m4", "npc": "liushen", "day": 3, "likes": 18, "text": "包了韭菜鸡蛋饺子，包多了，给租户们都分分。一个人吃饭不香。"},
	{"id": "m5", "npc": "chenmo", "day": 3, "likes": 45, "text": "夜里三点的便利店，是一座城的候车室。每个人都在等自己的天亮。"},
	{"id": "m6", "npc": "zhangge", "day": 4, "likes": 8, "text": "医院的走廊睡了一夜。妈，手术一定顺顺利利的。"},
]

const ALBUM := {
	"street_dusk": {"title": "黄昏的街道", "tex": "res://assets/scenes_art/street_dusk.webp"},
	"station": {"title": "入行第一天 · 外卖站", "tex": "res://assets/scenes_art/interior_station.webp"},
	"store_night": {"title": "深夜便利店", "tex": "res://assets/scenes_art/interior_store.webp"},
	"home": {"title": "城中村的出租屋", "tex": "res://assets/scenes_art/interior_home.webp"},
}
