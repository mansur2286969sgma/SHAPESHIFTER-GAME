class_name BodyPart
extends Resource

## One animal body part the Human can wear (partial transformation).
## This is only data: BodyParts (scripts/body/body_parts.gd) reads it.
## Full animal forms are a separate system, see scripts/forms/.

@export var id: String = ""
## "arms", "back", "head" or "legs": one part per slot, parts of different animals mix freely
@export var slot: String = "arms"
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color.WHITE
## Overlay sheets in assets/sprites/body_parts/<id>/<layer>/<animation>.png
@export var layers: Array[String] = ["front"]

@export_group("Attacks (arms / head)")
## Light attack: {name, dmg, reach, cd, fx, col, sfx, anims: [right hand, left hand]}. Empty = no attack.
@export var light: Dictionary = {}
## Heavy attack, same keys as Player.HEAVY_MOVES plus "anim"
@export var heavy: Dictionary = {}

@export_group("Glide (back)")
@export var can_glide: bool = false
@export var glide_fall_speed: float = 70.0
@export var glide_speed: float = 215.0
## Stamina per second while the wings are open
@export var glide_drain: float = 18.0
## Stamina needed to open the wings
@export var glide_min_stamina: float = 8.0
