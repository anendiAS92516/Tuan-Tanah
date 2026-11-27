class_name AIBrain

const WIN_VALUE := 1_000_000
const BLOCK_VALUE := 600_000

# simulasi: apakah pid menang bila memiliki petak idx?
static func wins_if_owned(tiles: Array[BoardTile], idx: int, pid: int) -> bool:
	var old := tiles[idx].owner_id
	tiles[idx].owner_id = pid
	var w := Rules.check_win(tiles, pid) != ""
	tiles[idx].owner_id = old
	return w

# seberapa berharga petak ini bagi pid (untuk beli / ambil alih / tujuan kereta)
static func tile_value(tiles: Array[BoardTile], players: Array[Player], idx: int, pid: int) -> int:
	var t := tiles[idx]
	if wins_if_owned(tiles, idx, pid):
		return WIN_VALUE
	var v := 0
	if t.owner_id == -1:
		for o in players:
			if o.id != pid and not o.bankrupt and wins_if_owned(tiles, idx, o.id):
				v += BLOCK_VALUE
	if t.type == BoardTile.Type.SPECIAL:
		v += 100_000 * (Rules.special_count(tiles, pid) + 1)
	elif t.group != BoardTile.Group.NONE:
		var list := Rules.tiles_in_group(tiles, t.group)
		var mine := 0
		var blocked := false
		for x in list:
			if x == t:
				continue
			if x.owner_id == pid:
				mine += 1
			elif x.owner_id != -1:
				blocked = true
		var progress := float(mine + 1) / list.size()
		v += int((50_000 if blocked else 200_000) * progress)
	return v

# nilai upgrade: lebih bernilai bila kelompok warnanya sudah dikuasai
static func build_value(tiles: Array[BoardTile], t: BoardTile) -> int:
	var v := int(t.price * 0.3)
	if Rules.owns_full_group(tiles, t.owner_id, t.group):
		v += 200_000
	return v

# cadangan uang: ikuti sewa terbesar milik lawan
static func reserve(tiles: Array[BoardTile], pid: int) -> int:
	var worst := 0
	for t in tiles:
		if t.owner_id != -1 and t.owner_id != pid:
			worst = maxi(worst, Rules.calc_rent(t, tiles))
	return clampi(worst, 150_000, 500_000)

static func should_spend(money: int, cost: int, value: int, reserve_amt: int) -> bool:
	if money < cost:
		return false
	var left := money - cost
	if value >= BLOCK_VALUE:
		return true                     # menang atau memblokir lawan menang
	if value >= 100_000:
		return left >= reserve_amt / 2  # strategis: cadangan dilonggarkan
	return left >= reserve_amt

# bayar denda penjara hanya kalau masih banyak petak kosong dan uang longgar
static func should_pay_jail(tiles: Array[BoardTile], money: int, fine: int) -> bool:
	var free := 0
	for t in tiles:
		if (t.type == BoardTile.Type.PROPERTY or t.type == BoardTile.Type.SPECIAL) and t.owner_id == -1:
			free += 1
	return free >= 6 and money - fine >= 600_000

# seberapa sayang AI melepas petak ini (makin kecil = makin dulu dijual)
static func keep_value(tiles: Array[BoardTile], t: BoardTile) -> int:
	var v := Rules.total_invested(t)
	if t.type == BoardTile.Type.SPECIAL:
		v += 100_000 * Rules.special_count(tiles, t.owner_id)
	elif Rules.owns_full_group(tiles, t.owner_id, t.group):
		v += 400_000
	else:
		var mine := 0
		for x in Rules.tiles_in_group(tiles, t.group):
			if x.owner_id == t.owner_id:
				mine += 1
		v += 80_000 * mine
	return v
