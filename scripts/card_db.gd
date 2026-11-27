class_name CardDB

enum Kind { MONEY, MOVE_TO, MOVE_FORWARD, MOVE_BACK, JAIL, FESTIVAL,
		COLLECT_EACH, PAY_EACH, FREE_UPGRADE }

static func build() -> Array[Dictionary]:
	var cards: Array[Dictionary] = [
		{"text": "Bonus gaji! Terima Rp150.000 dari bank.", "kind": Kind.MONEY, "value": 150_000},
		{"text": "Menang undian kota! Terima Rp100.000.", "kind": Kind.MONEY, "value": 100_000},
		{"text": "Mobilmu mogok. Bayar bengkel Rp80.000.", "kind": Kind.MONEY, "value": -80_000},
		{"text": "Kena tilang. Bayar Rp50.000.", "kind": Kind.MONEY, "value": -50_000},
		{"text": "Hari ulang tahunmu! Tiap pemain memberimu Rp30.000.", "kind": Kind.COLLECT_EACH, "value": 30_000},
		{"text": "Kamu mentraktir teman-teman. Bayar Rp30.000 ke tiap pemain.", "kind": Kind.PAY_EACH, "value": 30_000},
		{"text": "Maju ke START dan terima bonus.", "kind": Kind.MOVE_TO, "value": 0},
		{"text": "Liburan ke Gunung Bromo! Maju ke sana.", "kind": Kind.MOVE_TO, "value": 14},
		{"text": "Naik kereta wisata! Maju ke Stasiun Kereta Api.", "kind": Kind.MOVE_TO, "value": 24},
		{"text": "Maju 3 langkah.", "kind": Kind.MOVE_FORWARD, "value": 3},
		{"text": "Mundur 3 langkah.", "kind": Kind.MOVE_BACK, "value": 3},
		{"text": "Parkir sembarangan! Masuk penjara.", "kind": Kind.JAIL},
		{"text": "Kartu Festival! Pindahkan Festival ke petak milikmu.", "kind": Kind.FESTIVAL},
		{"text": "Renovasi gratis! Naikkan satu petakmu 1 level tanpa biaya.", "kind": Kind.FREE_UPGRADE},
	]
	return cards
