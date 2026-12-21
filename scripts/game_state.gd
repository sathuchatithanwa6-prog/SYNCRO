extends Node

signal language_changed(code: String)
signal farm_status_changed(message: String)

var language_code := "th"
var coins := 100
var planted := false

const TRANSLATIONS := {
    "th": {"plant": "ปลูกเมล็ด", "harvest": "เก็บเกี่ยว", "empty": "แปลงว่าง", "grown": "พืชพร้อมเก็บเกี่ยว"},
    "en": {"plant": "Plant seed", "harvest": "Harvest", "empty": "Empty plot", "grown": "Crop ready to harvest"},
    "ja": {"plant": "種を植える", "harvest": "収穫", "empty": "空の畑", "grown": "収穫できます"}
}

func set_language(code: String) -> void:
    if TRANSLATIONS.has(code):
        language_code = code
        language_changed.emit(code)

func tr_game(key: String) -> String:
    return TRANSLATIONS.get(language_code, TRANSLATIONS["en"]).get(key, key)
