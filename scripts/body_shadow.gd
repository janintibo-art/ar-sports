class_name BodyShadow
extends RefCounted
## Ombre au sol (tache floue) qui suit un objet mobile : en réalité augmentée, sans elle
## un objet virtuel paraît flotter. Plus l'objet est haut, plus l'ombre est petite.
## Facultatif : un plateau surélevé (table) sur lequel l'ombre se pose quand l'objet est au-dessus.

var blob: MeshInstance3D
var body: Node3D
var ground_y := 0.0
var table_rect := Rect2()
var table_y := 0.0
var _host: Node3D


static func attach(host: Node3D, target: Node3D, diameter: float, ground: float) -> BodyShadow:
	var s := BodyShadow.new()
	s._host = host
	s.body = target
	s.ground_y = ground
	s.blob = BowlingArt.make_blob(diameter)
	s.blob.visible = false
	host.add_child(s.blob)
	return s


func update() -> void:
	if blob == null or not is_instance_valid(blob):
		return
	if body == null or not is_instance_valid(body) or not body.is_visible_in_tree():
		blob.visible = false
		return
	var p := body.global_position
	var gy := ground_y
	if table_rect.has_area() and is_instance_valid(_host) and _host.is_inside_tree():
		var lp := _host.to_local(p)
		if table_rect.has_point(Vector2(lp.x, lp.z)) and lp.y > table_y - 0.03:
			gy = table_y
	var h := maxf(0.0, p.y - gy)
	blob.visible = true
	blob.global_position = Vector3(p.x, gy + 0.003, p.z)
	blob.scale = Vector3.ONE * clampf(1.0 - h * 0.35, 0.45, 1.0)
