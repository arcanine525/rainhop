class_name BiomeCatalog
extends RefCounted

## Visual biomes unlocked smoothly by distance within a run.
## Strictly atmospheric (palette, firefly density, rain softness) — zero physics changes.
static func get_biomes() -> Array:
	return [
		{
			"id": "rain_pond",
			"name": "Ao vườn mưa",
			"min_distance_m": 0.0,
			"sky_top": Color("#071e21"),
			"sky_mid": Color("#0c3034"),
			"sky_bot": Color("#124546"),
			"water_top": Color("#155048"),
			"water_mid": Color("#0e3a3c"),
			"water_bot": Color("#071e21"),
			"reed_color": Color("#09282b"),
			"moon_color": Color("#cfeee2"),
			"water_rim": Color("#9adbc8"),
			"ambient_fireflies": 8,
			"rain_opacity": 0.18,
		},
		{
			"id": "firefly_forest",
			"name": "Rừng đom đóm",
			"min_distance_m": 25.0,
			"sky_top": Color("#082219"),
			"sky_mid": Color("#0e3628"),
			"sky_bot": Color("#174d38"),
			"water_top": Color("#185740"),
			"water_mid": Color("#0f3d2e"),
			"water_bot": Color("#071f17"),
			"reed_color": Color("#08291e"),
			"moon_color": Color("#e4f2d8"),
			"water_rim": Color("#a9dfc1"),
			"ambient_fireflies": 22,
			"rain_opacity": 0.12,
		},
		{
			"id": "mist_lake",
			"name": "Hồ sương",
			"min_distance_m": 55.0,
			"sky_top": Color("#0e1a2b"),
			"sky_mid": Color("#172940"),
			"sky_bot": Color("#233c54"),
			"water_top": Color("#214357"),
			"water_mid": Color("#163042"),
			"water_bot": Color("#0b1826"),
			"reed_color": Color("#0d1e30"),
			"moon_color": Color("#e3eef8"),
			"water_rim": Color("#b4d4ea"),
			"ambient_fireflies": 12,
			"rain_opacity": 0.09,
		},
	]


static func get_biome_for_distance(distance_m: float) -> Dictionary:
	var biomes: Array = get_biomes()
	var selected: Dictionary = biomes[0]
	for b in biomes:
		if distance_m >= float(b["min_distance_m"]):
			selected = b
	return selected
