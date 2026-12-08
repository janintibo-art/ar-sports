extends SceneTree
## v61 : les figurines et barres du baby-foot sont fusionnées avec les couleurs portées par les sommets.

func _init() -> void:
	_run.call_deferred()


func _surf(n: Node) -> int:
	var t := 0
	for c in n.get_children():
		if c is MeshInstance3D and c.mesh != null:
			t += c.mesh.get_surface_count()
	return t


func _run() -> void:
	var ok := true
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	main.start_game("babyfoot")
	for i in 60:
		await process_frame
	var g = main.game
	var total := 0
	for r in g._rods:
		var s: int = _surf(r.pivot) + _surf(r.node)
		total += s
		if s > 14:
			ok = false
			print("v61 barre trop de surfaces: ", s)
		var before: float = r.pivot.rotation.x
		r.pivot.rotation.x = 0.5
		if absf(r.pivot.rotation.x - 0.5) > 0.001:
			ok = false
		r.pivot.rotation.x = before
	print("v61 surfaces barres: ", total)
	if total > 8 * 14:
		ok = false
	print("SELFTEST v61=", "OK" if ok else "FAIL")
	quit()
