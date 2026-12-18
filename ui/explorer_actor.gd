extends Node2D

const Profile = preload("res://core/explorer.gd")
const COLORS = {
	"ivory":Color("#ffebd5"), "tan":Color("#f0bc8f"), "brown":Color("#c18968"), "deep":Color("#97614d"),
	"fern":Color("#83bd9c"), "berry":Color("#cd8294"), "rain":Color("#87aece"),
	"marigold":Color("#ffd183"), "plum":Color("#bd9ad0"), "sky":Color("#a5dcee")
}
const HAIR = {"side_part":preload("res://assets/explorer/side_part.svg"),
	"curls":preload("res://assets/explorer/curls.svg"), "puffs":preload("res://assets/explorer/puffs.svg")}
const PINS = {"leaf":preload("res://assets/explorer/leaf.svg"), "lantern":preload("res://assets/explorer/lantern.svg")}

@onready var pose: Node2D = $Pose
@onready var body: Node2D = $Pose/Body
@onready var face: Sprite2D = $Pose/Body/Face
@onready var hair: Sprite2D = $Pose/Body/Hair
@onready var coat: Sprite2D = $Pose/Body/Coat
@onready var scarf: Sprite2D = $Pose/Body/Scarf
@onready var badge: Sprite2D = $Pose/Body/Badge
@onready var left_arm: Sprite2D = $Pose/Body/LeftArm
@onready var right_arm: Sprite2D = $Pose/Body/RightArm
@onready var left_boot: Sprite2D = $Pose/LeftBoot
@onready var right_boot: Sprite2D = $Pose/RightBoot

func _ready():
	set_outfit(Profile.defaults())

func set_outfit(outfit: Dictionary):
	face.modulate = COLORS[outfit.skin]
	hair.texture = HAIR[outfit.hair]
	coat.modulate = COLORS[outfit.coat]
	left_arm.modulate = coat.modulate
	right_arm.modulate = coat.modulate
	scarf.modulate = COLORS[outfit.scarf]
	badge.texture = PINS.get(outfit.accessory)
	badge.visible = badge.texture != null

func animate(time: float, walking: bool, facing: int, motion: bool):
	pose.transform = Transform2D(Vector2(facing,0), Vector2.DOWN, Vector2.ZERO)
	var step := sin(time*14.0) if walking and motion else 0.0
	body.position.y = -absf(step)*2.5 if walking else sin(time*2.4)*1.3 if motion else 0.0
	left_arm.rotation = 0.14 + step*0.46
	right_arm.rotation = -0.14 - step*0.46
	left_boot.position = Vector2(-14-step*5,-16-maxf(step,0)*8)
	right_boot.position = Vector2(14+step*5,-16-maxf(-step,0)*8)
