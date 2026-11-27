# scripts/tile_db.gd
class_name TileDB

const G = BoardTile.Group
const T = BoardTile.Type

static func _t(n: String, type: BoardTile.Type, group: BoardTile.Group = BoardTile.Group.NONE, price: int = 0) -> BoardTile:
	var b := BoardTile.new()
	b.tile_name = n
	b.type = type
	b.group = group
	b.price = price
	return b

static func build() -> Array[BoardTile]:
	var s := 200_000  # harga petak spesial
	var tiles: Array[BoardTile] = [
		# sisi 1
		_t("START", T.START),
		_t("Bandar Lampung", T.PROPERTY, G.LIGHT_GREEN, 60_000),
		_t("Kesempatan", T.CHANCE),
		_t("Pekanbaru", T.PROPERTY, G.LIGHT_GREEN, 70_000),
		_t("Gunung Kerinci", T.SPECIAL, G.NONE, s),
		_t("Padang", T.PROPERTY, G.DARK_GREEN, 90_000),
		_t("Medan", T.PROPERTY, G.DARK_GREEN, 100_000),
		_t("Banda Aceh", T.PROPERTY, G.DARK_GREEN, 110_000),
		# sisi 2
		_t("Penjara", T.JAIL),
		_t("Taman Mini", T.PROPERTY, G.LIGHT_BLUE, 120_000),
		_t("Pontianak", T.PROPERTY, G.LIGHT_BLUE, 130_000),
		_t("Samarinda", T.PROPERTY, G.LIGHT_BLUE, 140_000),
		_t("Kesempatan", T.CHANCE),
		_t("Manado", T.PROPERTY, G.DARK_BLUE, 150_000),
		_t("Gunung Bromo", T.SPECIAL, G.NONE, s),
		_t("Makassar", T.PROPERTY, G.DARK_BLUE, 170_000),
		# sisi 3
		_t("Festival", T.FESTIVAL),
		_t("Jayapura", T.PROPERTY, G.PINK, 180_000),
		_t("Gunung Jaya", T.SPECIAL, G.NONE, s),
		_t("Flores", T.PROPERTY, G.PINK, 190_000),
		_t("Kesempatan", T.CHANCE),
		_t("Lombok", T.PROPERTY, G.PURPLE, 200_000),
		_t("Denpasar", T.PROPERTY, G.PURPLE, 210_000),
		_t("Mataram", T.PROPERTY, G.PURPLE, 220_000),
		# sisi 4
		_t("Kereta Api", T.STATION),
		_t("Taman Nasional Komodo", T.SPECIAL, G.NONE, s),
		_t("Yogyakarta", T.PROPERTY, G.ORANGE, 240_000),
		_t("Semarang", T.PROPERTY, G.ORANGE, 250_000),
		_t("Kesempatan", T.CHANCE),
		_t("Bandung", T.PROPERTY, G.RED, 270_000),
		_t("Bayar Pajak", T.TAX),
		_t("Jakarta", T.PROPERTY, G.RED, 300_000),
	]
	return tiles
