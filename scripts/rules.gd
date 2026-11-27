class_name Rules

const G = BoardTile.Group
const T = BoardTile.Type

# pengali terhadap harga beli, indeks = level (0 tanah ... 4 landmark)
const RENT_MULT := [0.15, 0.4, 0.8, 1.4, 2.5]
const BUILD_MULT := [0.0, 0.5, 0.5, 0.5, 1.0]  # biaya naik KE level tsb
const TAKEOVER_MULT := 1.5
const SPECIAL_RENT_RATE := 0.25
const PLAYER_COLORS := [Color("e53935"), Color("1e88e5"), Color("43a047"), Color("fdd835")]
const SELL_RATE := 0.8

# dua kelompok yang berada di sisi papan yang sama
const SIDE_GROUPS := [
	[G.LIGHT_GREEN, G.DARK_GREEN],
	[G.LIGHT_BLUE, G.DARK_BLUE],
	[G.PINK, G.PURPLE],
	[G.ORANGE, G.RED],
]

static func tiles_in_group(tiles: Array[BoardTile], g: int) -> Array[BoardTile]:
	var result: Array[BoardTile] = []
	for t in tiles:
		if t.group == g:
			result.append(t)
	return result

static func owns_full_group(tiles: Array[BoardTile], pid: int, g: int) -> bool:
	var list := tiles_in_group(tiles, g)
	return not list.is_empty() and list.all(func(t): return t.owner_id == pid)

static func special_count(tiles: Array[BoardTile], pid: int) -> int:
	return tiles.filter(func(t): return t.type == T.SPECIAL and t.owner_id == pid).size()

static func calc_rent(tile: BoardTile, tiles: Array[BoardTile]) -> int:
	if tile.type == T.SPECIAL:
		return int(tile.price * SPECIAL_RENT_RATE) * special_count(tiles, tile.owner_id) * tile.festival_mult
	var rent: float = tile.price * RENT_MULT[tile.level]
	if owns_full_group(tiles, tile.owner_id, tile.group):
		rent *= 2.0
	rent *= tile.festival_mult
	return int(rent)

static func build_cost(tile: BoardTile) -> int:
	return int(tile.price * BUILD_MULT[tile.level + 1])  # level+1 = target

# kembalikan alasan level "target" belum boleh dibangun, atau "" bila boleh
static func build_block_reason(start_level: int, target: int, laps: int) -> String:
	if target <= 2:
		return ""
	if laps < 1:
		return "Mulai putaran 2"
	if target == 4 and start_level < 3:
		return "Butuh Rumah 3 dulu"
	return ""

# biaya membangun dari from_level naik sampai to_level
static func levels_cost(tile: BoardTile, from_level: int, to_level: int) -> int:
	var sum := 0
	for l in range(from_level + 1, to_level + 1):
		sum += int(tile.price * BUILD_MULT[l])
	return sum

static func can_build(tile: BoardTile) -> bool:
	return tile.type == T.PROPERTY and tile.level < 4

static func total_invested(tile: BoardTile) -> int:
	var sum := tile.price
	for l in range(1, tile.level + 1):
		sum += int(tile.price * BUILD_MULT[l])
	return sum

static func can_takeover(tile: BoardTile) -> bool:
	return tile.type == T.PROPERTY and tile.level <= 3  # landmark & spesial kebal

static func takeover_price(tile: BoardTile) -> int:
	return int(total_invested(tile) * TAKEOVER_MULT)

static func sell_price(tile: BoardTile) -> int:
	return int(total_invested(tile) * SELL_RATE)

# kembalikan alasan menang, atau "" jika belum menang
static func check_win(tiles: Array[BoardTile], pid: int) -> String:
	var full := 0
	for g in range(1, 9):
		if owns_full_group(tiles, pid, g):
			full += 1
	if full >= 3:
		return "3 kelompok warna"
	for pair in SIDE_GROUPS:
		if owns_full_group(tiles, pid, pair[0]) and owns_full_group(tiles, pid, pair[1]):
			return "2 kelompok warna sebaris"
	if special_count(tiles, pid) >= 4:
		return "4 tempat spesial"
	return ""
static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if n < 0 else "") + "Rp" + out
