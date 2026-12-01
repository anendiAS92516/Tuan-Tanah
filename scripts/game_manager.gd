# scripts/game_manager.gd
class_name GameManager extends Node

signal state_changed
signal log_message(text: String)
signal dice_rolled(dice: Vector2i)
signal game_over(winner: Player, reason: String)

enum State { WAIT_ROLL, BUSY, GAME_OVER }

# ---- ekonomi ----
const START_MONEY := 2_000_000
const START_BONUS := 200_000
const TAX_AMOUNT := 100_000
const JAIL_FINE := 150_000
const MAX_JAIL_TURNS := 2
const MAX_DOUBLES := 3
const STATION_FEE := 50_000
const JAIL_INDEX := 8
const AI_RESERVE := 200_000

# ---- waktu (detik) ----
const GAME_DURATION := 1800.0
const ROLL_TIME := 20.0
const DECISION_TIME := 20.0
const CARD_TIME := 6.0

var board: Board
var popup: DecisionPopup
var build_panel: BuildPanel
var tiles: Array[BoardTile] = []
var players: Array[Player] = []
var current_idx := 0
var state := State.WAIT_ROLL
var festival_index := -1
var doubles_count := 0
var extra_turn := false
var debug_dice := Vector2i.ZERO
var paused := false
var started := false
var time_left := GAME_DURATION
var roll_time_left := 0.0
var time_up := false
var warned_5 := false
var warned_1 := false

var deck: Array[Dictionary] = []
var deck_pos := 0

var current: Player:
	get: return players[current_idx]

# ---------- setup ----------
func setup(b: Board, p: DecisionPopup, configs: Array) -> void:
	board = b
	popup = p
	tiles = b.tiles
	for i in configs.size():
		var pl := Player.new()
		pl.id = i
		pl.player_name = configs[i]["name"]
		pl.is_ai = configs[i]["is_ai"]
		pl.color = Rules.PLAYER_COLORS[i]
		pl.money = START_MONEY
		board.add_child(pl)
		board.place_player(pl, 0)
		players.append(pl)
	deck = CardDB.build()
	deck.shuffle()
	deck_pos = 0
	time_left = GAME_DURATION
	started = true
	current_idx = 0
	_begin_turn()

# ---------- waktu ----------
func _process(delta: float) -> void:
	if not started or state == State.GAME_OVER or paused:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 300.0 and not warned_5:
		warned_5 = true
		log_message.emit("Sisa waktu 5 menit!")
	if time_left <= 60.0 and not warned_1:
		warned_1 = true
		log_message.emit("Sisa waktu 1 menit!")
	if time_left <= 0.0 and not time_up:
		time_up = true
		log_message.emit("Waktu permainan habis!")
		if state == State.WAIT_ROLL:
			_finish_by_wealth()
			return
	if state == State.WAIT_ROLL and not current.is_ai:
		roll_time_left -= delta
		if roll_time_left <= 0.0:
			log_message.emit("Waktu habis, dadu dilempar otomatis")
			play_turn()

func net_worth(p: Player) -> int:
	var total := p.money
	for t in tiles:
		if t.owner_id == p.id:
			total += Rules.total_invested(t)
	return total

func _begin_turn() -> void:
	state = State.WAIT_ROLL
	roll_time_left = ROLL_TIME
	state_changed.emit()
	log_message.emit("Giliran %s" % current.player_name)
	if current.is_ai:
		await get_tree().create_timer(0.8).timeout
		play_turn()

# ---------- satu giliran ----------
func play_turn() -> void:
	if state != State.WAIT_ROLL:
		return
	state = State.BUSY
	state_changed.emit()
	extra_turn = false
	var p := current
	var can_move := true
	var dice := Vector2i.ZERO
	var jail_escape := false   # keluar penjara lewat dadu kembar: tanpa giliran tambahan

	if p.in_jail:
		if p.jail_turns >= MAX_JAIL_TURNS:
			p.in_jail = false
			p.jail_turns = 0
			log_message.emit("%s sudah %d giliran di penjara, bebas tanpa denda" %
					[p.player_name, MAX_JAIL_TURNS])
		else:
			var options: Array[String] = ["Coba dadu kembar"]
			var can_pay := p.money >= JAIL_FINE
			if can_pay:
				options.append("Bayar denda %s" % Rules.fmt(JAIL_FINE))
			var want_pay := can_pay and AIBrain.should_pay_jail(tiles, p.money, JAIL_FINE)
			var c := await _decide(p, "Kamu di penjara (percobaan %d dari %d)." %
					[p.jail_turns + 1, MAX_JAIL_TURNS], options, 1 if want_pay else 0, 0)
			if c == 1:
				await _pay(p, null, JAIL_FINE)
				p.in_jail = false
				p.jail_turns = 0
			else:
				dice = await _roll()
				if dice.x == dice.y:
					p.in_jail = false
					p.jail_turns = 0
					jail_escape = true
					log_message.emit("%s dadu kembar, bebas dari penjara" % p.player_name)
				else:
					p.jail_turns += 1
					can_move = false
					log_message.emit("%s gagal keluar penjara" % p.player_name)

	if can_move and not p.bankrupt:
		if dice == Vector2i.ZERO:
			dice = await _roll()
		var is_double := dice.x == dice.y
		if jail_escape or not is_double:
			doubles_count = 0
		else:
			doubles_count += 1
		if doubles_count >= MAX_DOUBLES:
			log_message.emit("%s dadu kembar %d kali berturut-turut, masuk penjara!" %
					[p.player_name, MAX_DOUBLES])
			await send_to_jail(p)
		else:
			extra_turn = is_double and not jail_escape
			await move_steps(p, dice.x + dice.y)
			await resolve_tile(p)
	_end_turn()

func _end_turn() -> void:
	var p := current
	if not p.bankrupt:
		var reason := Rules.check_win(tiles, p.id)
		if reason != "":
			_finish(p, reason)
			return
	var alive: Array[Player] = []
	for x in players:
		if not x.bankrupt:
			alive.append(x)
	if alive.size() == 1:
		_finish(alive[0], "semua lawan bangkrut")
		return
	if time_up:
		_finish_by_wealth()
		return
	if extra_turn and not p.in_jail and not p.bankrupt:
		extra_turn = false
		log_message.emit("%s dapat giliran tambahan karena dadu kembar" % p.player_name)
		_begin_turn()
		return
	extra_turn = false
	doubles_count = 0
	current_idx = (current_idx + 1) % players.size()
	while players[current_idx].bankrupt:
		current_idx = (current_idx + 1) % players.size()
	_begin_turn()

func _finish_by_wealth() -> void:
	var best: Player = null
	var best_val := -1
	for p in players:
		if p.bankrupt:
			continue
		var v := net_worth(p)
		if v > best_val:
			best_val = v
			best = p
	_finish(best, "waktu habis, kekayaan terbesar %s" % Rules.fmt(best_val))

func _finish(p: Player, reason: String) -> void:
	state = State.GAME_OVER
	state_changed.emit()
	log_message.emit("%s MENANG! (%s)" % [p.player_name, reason])
	game_over.emit(p, reason)

# ---------- dadu & gerak ----------
func _roll() -> Vector2i:
	var d := debug_dice
	if d == Vector2i.ZERO:
		d = Vector2i(randi_range(1, 6), randi_range(1, 6))
	log_message.emit("%s: dadu %d + %d" % [current.player_name, d.x, d.y])
	dice_rolled.emit(d)
	await get_tree().create_timer(0.9).timeout   # tunggu animasi dadu
	return d

func move_steps(p: Player, steps: int, hop_time := 0.25) -> void:
	for i in steps:
		var next := (p.index + 1) % tiles.size()
		await board.hop_to(p, next, hop_time)
		if next == 0:
			p.money += START_BONUS
			p.laps += 1
			log_message.emit("%s melewati START +%s (putaran %d)" %
					[p.player_name, Rules.fmt(START_BONUS), p.laps + 1])

func move_back(p: Player, steps: int) -> void:
	for i in steps:
		var prev := (p.index - 1 + tiles.size()) % tiles.size()
		await board.hop_to(p, prev, 0.2)

func send_to_jail(p: Player) -> void:
	await board.hop_to(p, JAIL_INDEX, 0.2)
	p.in_jail = true
	p.jail_turns = 0
	log_message.emit("%s masuk penjara" % p.player_name)

# ---------- aksi petak ----------
func resolve_tile(p: Player) -> void:
	if p.bankrupt:
		return
	var tile := tiles[p.index]
	match tile.type:
		BoardTile.Type.PROPERTY, BoardTile.Type.SPECIAL:
			await _resolve_property(p, tile)
		BoardTile.Type.CHANCE:
			await _resolve_chance(p)
		BoardTile.Type.JAIL:
			await send_to_jail(p)
		BoardTile.Type.FESTIVAL:
			await _resolve_festival(p)
		BoardTile.Type.STATION:
			await _resolve_station(p)
		BoardTile.Type.TAX:
			_pay(p, null, TAX_AMOUNT)
		BoardTile.Type.START:
			await _resolve_start(p)

func _resolve_property(p: Player, tile: BoardTile) -> void:
	if tile.owner_id == -1:
		await _offer_buy(p, tile)
	elif tile.owner_id == p.id:
		await _offer_build(p, tile)
	else:
		await _rent_and_takeover(p, tile)

func _offer_buy(p: Player, tile: BoardTile) -> void:
	if p.money < tile.price:
		log_message.emit("%s tidak cukup uang untuk %s" % [p.player_name, tile.tile_name])
		return
	var target := await _ask_build(p, tile, "buy", tile.price, 0)
	if target < 0:
		return
	p.money -= tile.price + Rules.levels_cost(tile, 0, target)
	tile.owner_id = p.id
	tile.level = target
	board.refresh_tile(p.index)
	if target > 0:
		log_message.emit("%s membeli %s dan membangun sampai %s" %
				[p.player_name, tile.tile_name, Board.LEVEL_NAMES[target]])
	else:
		log_message.emit("%s membeli %s" % [p.player_name, tile.tile_name])

func _offer_build(p: Player, tile: BoardTile) -> void:
	if not Rules.can_build(tile):
		return
	var why := Rules.build_block_reason(tile.level, tile.level + 1, p.laps)
	if why != "":
		log_message.emit("%s di %s: %s belum bisa dibangun (%s)" %
				[p.player_name, tile.tile_name, Board.LEVEL_NAMES[tile.level + 1], why])
		return
	if p.money < Rules.build_cost(tile):
		return
	var target := await _ask_build(p, tile, "build", 0, tile.level)
	if target < 0:
		return
	p.money -= Rules.levels_cost(tile, tile.level, target)
	tile.level = target
	board.refresh_tile(p.index)
	log_message.emit("%s membangun %s sampai %s" %
			[p.player_name, tile.tile_name, Board.LEVEL_NAMES[target]])

func _rent_and_takeover(p: Player, tile: BoardTile) -> void:
	var landlord := players[tile.owner_id]
	var rent := Rules.calc_rent(tile, tiles)
	await _pay(p, landlord, rent)
	if p.bankrupt or not Rules.can_takeover(tile):
		return
	var price := Rules.takeover_price(tile)
	if p.money < price:
		return
	var target := await _ask_build(p, tile, "takeover", price, tile.level)
	if target < 0:
		return
	p.money -= price + Rules.levels_cost(tile, tile.level, target)
	landlord.money += price
	tile.owner_id = p.id
	tile.level = target
	board.refresh_tile(p.index)
	log_message.emit("%s mengambil alih %s dari %s (level %s)" %
			[p.player_name, tile.tile_name, landlord.player_name, Board.LEVEL_NAMES[target]])

func _ask_build(p: Player, tile: BoardTile, mode: String, mandatory: int, start_level: int) -> int:
	var target := start_level
	if p.is_ai:
		await get_tree().create_timer(0.7).timeout
		target = _ai_build_choice(p, tile, mode, mandatory, start_level)
	else:
		target = await build_panel.ask(p, tile, mode, mandatory, start_level, DECISION_TIME)
	if target < 0:
		return -1
	while target > start_level and mandatory + Rules.levels_cost(tile, start_level, target) > p.money:
		target -= 1
	if mode == "build" and target <= start_level:
		return -1
	return target

func _ai_build_choice(p: Player, tile: BoardTile, mode: String, mandatory: int, start_level: int) -> int:
	var res := AIBrain.reserve(tiles, p.id)
	var value := 0
	if mode == "build":
		value = AIBrain.build_value(tiles, tile)
	else:
		value = AIBrain.tile_value(tiles, players, p.index, p.id)
		if not AIBrain.should_spend(p.money, mandatory, value, res):
			return -1
	if tile.type != BoardTile.Type.PROPERTY:
		return start_level
	var level := start_level
	var spent := mandatory
	for l in range(start_level + 1, 5):
		if Rules.build_block_reason(start_level, l, p.laps) != "":
			break
		var c := int(tile.price * Rules.BUILD_MULT[l])
		if mode == "build" and l == start_level + 1:
			if not AIBrain.should_spend(p.money, c, value, res):
				break
		elif p.money - spent - c < res:
			break
		spent += c
		level = l
	if mode == "build" and level == start_level:
		return -1
	return level

func _resolve_festival(p: Player) -> void:
	var idxs: Array[int] = []
	var best := 0
	var best_rent := -1
	for i in tiles.size():
		if tiles[i].owner_id == p.id:
			idxs.append(i)
			var r := Rules.calc_rent(tiles[i], tiles)
			if r > best_rent:
				best_rent = r
				best = idxs.size() - 1
	if idxs.is_empty():
		log_message.emit("%s belum punya petak untuk Festival" % p.player_name)
		return
	var c := await _pick(p, "FESTIVAL! Klik salah satu petakmu (sewa x2)", idxs, best)
	set_festival(idxs[c])

func set_festival(idx: int) -> void:
	if festival_index != -1:
		tiles[festival_index].festival_mult = 1
		board.refresh_tile(festival_index)
	festival_index = idx
	tiles[idx].festival_mult = 2
	board.refresh_tile(idx)
	log_message.emit("Festival di %s" % tiles[idx].tile_name)

# ---------- Kereta Api ----------
func _station_score(p: Player, idx: int) -> int:
	var t := tiles[idx]
	var score := 0
	if idx < p.index:
		score += START_BONUS          # melewati START
	match t.type:
		BoardTile.Type.PROPERTY, BoardTile.Type.SPECIAL:
			if t.owner_id == -1:
				if p.money >= t.price:
					score += AIBrain.tile_value(tiles, players, idx, p.id)
			elif t.owner_id == p.id:
				if Rules.can_build(t) and p.money >= Rules.build_cost(t):
					score += AIBrain.build_value(tiles, t)
			else:
				score -= Rules.calc_rent(t, tiles)
				if Rules.can_takeover(t) and p.money >= Rules.takeover_price(t) + Rules.calc_rent(t, tiles):
					score += AIBrain.tile_value(tiles, players, idx, p.id) / 2
		BoardTile.Type.FESTIVAL:
			for x in tiles:
				if x.owner_id == p.id:
					score += 80_000
					break
		BoardTile.Type.JAIL:
			score -= 300_000
		BoardTile.Type.TAX:
			score -= TAX_AMOUNT
	return score

func _resolve_station(p: Player) -> void:
	if p.money < STATION_FEE:
		log_message.emit("%s tidak punya %s untuk naik Kereta Api" %
				[p.player_name, Rules.fmt(STATION_FEE)])
		return
	var n := tiles.size()
	var targets: Array[int] = []
	var best := 0
	var best_score := -999_999_999
	for step in range(1, n):
		var idx := (p.index + step) % n
		targets.append(idx)
		var s := _station_score(p, idx)
		if s > best_score:
			best_score = s
			best = targets.size() - 1
	var ai_go := 0 if best_score > STATION_FEE else 1
	var c := await _decide(p, "KERETA API! Naik ke petak mana saja (hanya maju) dengan biaya %s?" %
			Rules.fmt(STATION_FEE), ["Naik kereta", "Tidak"], ai_go, 1)
	if c != 0:
		log_message.emit("%s tidak naik kereta" % p.player_name)
		return
	var chosen := await _pick(p, "KERETA API! Klik petak tujuan (klik kanan = batal)", targets, best, true)
	if chosen < 0:
		log_message.emit("%s batal naik kereta" % p.player_name)
		return
	await _pay(p, null, STATION_FEE)
	await move_steps(p, (targets[chosen] - p.index + n) % n, 0.07)
	extra_turn = false   # sudah naik kereta: giliran langsung pindah
	await resolve_tile(p)

# berhenti tepat di START: bangun satu petak milik sendiri
func _resolve_start(p: Player) -> void:
	var idxs: Array[int] = []
	var best := 0
	var best_val := -1
	for i in tiles.size():
		var t := tiles[i]
		if t.owner_id != p.id or not Rules.can_build(t):
			continue
		if Rules.build_block_reason(t.level, t.level + 1, p.laps) != "":
			continue
		if p.money < Rules.build_cost(t):
			continue
		idxs.append(i)
		var v := AIBrain.build_value(tiles, t)
		if v > best_val:
			best_val = v
			best = idxs.size() - 1
	if idxs.is_empty():
		log_message.emit("%s berhenti di START, tidak ada petak yang bisa dibangun" % p.player_name)
		return
	var c := await _pick(p, "START! Klik petakmu untuk dibangun (klik kanan = lewati)", idxs, best, true)
	if c < 0:
		return
	var tile := tiles[idxs[c]]
	var target := await _ask_build(p, tile, "build", 0, tile.level)
	if target < 0:
		return
	p.money -= Rules.levels_cost(tile, tile.level, target)
	tile.level = target
	board.refresh_tile(idxs[c])
	log_message.emit("%s membangun %s sampai %s" %
			[p.player_name, tile.tile_name, Board.LEVEL_NAMES[target]])

# ---------- Kesempatan ----------
func _draw_card() -> Dictionary:
	if deck_pos >= deck.size():
		deck = CardDB.build()
		deck.shuffle()
		deck_pos = 0
	var c := deck[deck_pos]
	deck_pos += 1
	return c

func _resolve_chance(p: Player) -> void:
	var card := _draw_card()
	await _decide(p, "KESEMPATAN!\n%s" % card["text"], ["OK"], 0, 0, CARD_TIME)
	log_message.emit("Kesempatan: %s" % card["text"])
	var v: int = card.get("value", 0)
	match card["kind"]:
		CardDB.Kind.MONEY:
			if v >= 0:
				p.money += v
			else:
				_pay(p, null, -v)
		CardDB.Kind.MOVE_TO:
			await move_steps(p, (v - p.index + tiles.size()) % tiles.size())
			await resolve_tile(p)
		CardDB.Kind.MOVE_FORWARD:
			await move_steps(p, v)
			await resolve_tile(p)
		CardDB.Kind.MOVE_BACK:
			await move_back(p, v)
			await resolve_tile(p)
		CardDB.Kind.JAIL:
			await send_to_jail(p)
		CardDB.Kind.FESTIVAL:
			await _resolve_festival(p)
		CardDB.Kind.COLLECT_EACH:
			for other in players:
				if other != p and not other.bankrupt:
					_pay(other, p, v)
		CardDB.Kind.PAY_EACH:
			for other in players:
				if other != p and not other.bankrupt:
					_pay(p, other, v)
					if p.bankrupt:
						break
		CardDB.Kind.FREE_UPGRADE:
			await _free_upgrade(p)

func _free_upgrade(p: Player) -> void:
	var idxs: Array[int] = []
	var best := 0
	var best_price := -1
	for i in tiles.size():
		var r := tiles[i]
		if r.owner_id == p.id and Rules.can_build(r) \
				and Rules.build_block_reason(r.level, r.level + 1, p.laps) == "":
			idxs.append(i)
			if r.price > best_price:
				best_price = r.price
				best = idxs.size() - 1
	if idxs.is_empty():
		log_message.emit("%s tidak punya petak yang bisa direnovasi" % p.player_name)
		return
	var c := await _pick(p, "RENOVASI GRATIS! Klik petakmu", idxs, best)
	var t := tiles[idxs[c]]
	t.level += 1
	board.refresh_tile(idxs[c])
	log_message.emit("%s renovasi %s ke %s" % [p.player_name, t.tile_name, Board.LEVEL_NAMES[t.level]])

# ---------- uang ----------
# to == null berarti bank
# to == null berarti bank
func _pay(from: Player, to: Player, amount: int) -> void:
	if from.money < amount:
		await _raise_money(from, amount)
	var paid := mini(amount, from.money)
	from.money -= paid
	if to != null:
		to.money += paid
	log_message.emit("%s membayar %s ke %s" % [from.player_name, Rules.fmt(paid),
			to.player_name if to != null else "bank"])
	if paid < amount:
		_bankrupt(from)

func _owned_indices(p: Player) -> Array[int]:
	var r: Array[int] = []
	for i in tiles.size():
		if tiles[i].owner_id == p.id:
			r.append(i)
	return r

# jual petak sampai uang pemain cukup untuk membayar "needed"
func _raise_money(p: Player, needed: int) -> void:
	var owned := _owned_indices(p)
	var total := p.money
	for i in owned:
		total += Rules.sell_price(tiles[i])
	if total < needed:
		if not owned.is_empty():
			log_message.emit("%s menjual semua asetnya, tapi tetap kurang" % p.player_name)
		for i in owned:
			_sell_tile(p, i)
		return
	while p.money < needed:
		owned = _owned_indices(p)
		var options: Array[String] = []
		var best := 0
		var best_keep := 999_999_999
		for k in owned.size():
			var t := tiles[owned[k]]
			options.append("%s (%s)  +%s" % [t.tile_name, Board.LEVEL_NAMES[t.level],
					Rules.fmt(Rules.sell_price(t))])
			var keep := AIBrain.keep_value(tiles, t)
			if keep < best_keep:
				best_keep = keep
				best = k
		var c := await _decide(p, "Uang kurang %s! Jual aset untuk membayar:" %
				Rules.fmt(needed - p.money), options, best, best)
		_sell_tile(p, owned[c])

func _sell_tile(p: Player, idx: int) -> void:
	var t := tiles[idx]
	var price := Rules.sell_price(t)
	p.money += price
	log_message.emit("%s menjual %s seharga %s" % [p.player_name, t.tile_name, Rules.fmt(price)])
	t.owner_id = -1
	t.level = 0
	t.festival_mult = 1
	if festival_index == idx:
		festival_index = -1
	board.refresh_tile(idx)

func _bankrupt(p: Player) -> void:
	p.bankrupt = true
	for i in tiles.size():
		if tiles[i].owner_id == p.id:
			tiles[i].owner_id = -1
			tiles[i].level = 0
			tiles[i].festival_mult = 1
			board.refresh_tile(i)
	if festival_index != -1 and tiles[festival_index].owner_id == -1:
		festival_index = -1
	p.hide()
	log_message.emit("%s BANGKRUT" % p.player_name)

# ---------- keputusan ----------
# ai_choice      : pilihan AI
# timeout_choice : pilihan otomatis untuk manusia jika waktu habis (-1 = sama dengan ai_choice)
func _decide(p: Player, text: String, options: Array, ai_choice: int,
		timeout_choice := -1, seconds := DECISION_TIME) -> int:
	if p.is_ai:
		await get_tree().create_timer(0.7).timeout
		return ai_choice
	if timeout_choice < 0:
		timeout_choice = ai_choice
	return await popup.ask("%s\n%s" % [p.player_name, text], options, seconds, timeout_choice,
			p.color)

func _pick(p: Player, text: String, candidates: Array[int], ai_choice: int,
		optional := false) -> int:
	if p.is_ai:
		await get_tree().create_timer(0.7).timeout
		return ai_choice
	var def := -1 if optional else candidates[ai_choice]
	var tile_idx: int = await board.pick_tile(candidates,
			"%s: %s" % [p.player_name, text], DECISION_TIME, def, optional)
	return candidates.find(tile_idx)
