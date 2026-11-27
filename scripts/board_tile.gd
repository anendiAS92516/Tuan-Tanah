class_name BoardTile extends Resource

enum Type { START, PROPERTY, SPECIAL, CHANCE, JAIL, FESTIVAL, STATION, TAX }
enum Group { NONE, LIGHT_GREEN, DARK_GREEN, LIGHT_BLUE, DARK_BLUE, PINK, PURPLE, ORANGE, RED }

var tile_name: String = ""
var type: Type = Type.PROPERTY
var group: Group = Group.NONE
var price: int = 0

# status saat bermain
var owner_id: int = -1      # -1 = belum ada pemilik
var level: int = 0          # 0 tanah, 1-3 rumah, 4 landmark
var festival_mult: int = 1  # jadi 2 jika kena festival
