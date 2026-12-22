class_name CosmeticsCatalog
extends RefCounted

## Purely cosmetic frog skins unlocked locally with collected fireflies.
## Strictly zero physics, jump-power, or sink-timer modifiers.
static func get_skins() -> Array:
	return [
		{
			"id": "jade",
			"name": "Ếch Ngọc",
			"desc": "Mặc định của ao mưa",
			"cost": 0,
			"body": Color("#4da97b"),
			"body_dark": Color("#347a57"),
			"belly": Color("#cde8c2"),
			"spot": Color("#2a634c"),
			"cheek": Color("#e8896b", 0.45),
			"accessory": "none",
		},
		{
			"id": "amber",
			"name": "Ếch Đom Đóm",
			"desc": "Sắc vàng ấm ánh đèn rừng",
			"cost": 12,
			"body": Color("#d9a243"),
			"body_dark": Color("#a87526"),
			"belly": Color("#fff0c2"),
			"spot": Color("#855718"),
			"cheek": Color("#e8896b", 0.50),
			"accessory": "none",
		},
		{
			"id": "mist",
			"name": "Ếch Hồ Sương",
			"desc": "Tông lam sương dịu mát",
			"cost": 24,
			"body": Color("#5b9cb8"),
			"body_dark": Color("#3c708a"),
			"belly": Color("#d6edf5"),
			"spot": Color("#2b5266"),
			"cheek": Color("#f0a1b2", 0.48),
			"accessory": "none",
		},
		{
			"id": "lotus",
			"name": "Ếch Hoa Sen",
			"desc": "Đội cánh hoa sen trắng nhỏ",
			"cost": 40,
			"body": Color("#4da374"),
			"body_dark": Color("#2f7d6d"),
			"belly": Color("#f2ead8"),
			"spot": Color("#245e52"),
			"cheek": Color("#e8a8b8", 0.55),
			"accessory": "lotus_petal",
		},
		{
			"id": "crown",
			"name": "Vua Ao Mưa",
			"desc": "Vương miện vàng nhỏ trên đầu",
			"cost": 60,
			"body": Color("#399974"),
			"body_dark": Color("#236b50"),
			"belly": Color("#ffe9a8"),
			"spot": Color("#1b4f3c"),
			"cheek": Color("#f5c451", 0.45),
			"accessory": "leaf_crown",
		},
	]


static func get_skin_by_id(skin_id: String) -> Dictionary:
	var skins: Array = get_skins()
	for s in skins:
		if s["id"] == skin_id:
			return s
	return skins[0]
