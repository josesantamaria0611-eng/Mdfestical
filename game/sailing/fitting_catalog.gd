extends RefCounted

enum Slot { SAIL, HULL, CANNON }

const NAMES := [
	["Vela de partida", "Lona de jade", "Vela tormenta"],
	["Casco de cedro", "Tracas esmaltadas", "Casco acorazado"],
	["Sin cañón", "Emisor de bruma", "Emisor astral"],
]
const COST := [[0, 2, 3], [0, 2, 3], [0, 2, 3]]
const DESCRIPTION := [
	["Empuje estándar", "+19 % de empuje", "+37 % de empuje"],
	["Balanceo estándar", "−19 % de escora de ola", "−36 % de escora de ola"],
	["Montura vacía", "2 impactos por boya", "1 impacto por boya"],
]
const BASIC := [Vector3i.ZERO, Vector3i.ZERO]

static func valid(config: Variant) -> bool:
	if config is not Array or config.size() != 2:
		return false
	if config[0] is not Vector3i or config[1] is not Vector3i:
		return false
	var equipped: Vector3i = config[0]
	var owned: Vector3i = config[1]
	for position in 3:
		if equipped[position] < 0 or owned[position] > 2 or equipped[position] > owned[position]:
			return false
	return true
