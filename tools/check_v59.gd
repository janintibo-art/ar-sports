extends SceneTree
## v59 : ombres sous les objets mobiles des nouveaux jeux, anticrénelage 4x, sauvegarde contrôlée.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var ok := true
	if int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) != 2:
		print("ECHEC : MSAA 4x")
		ok = false
	var cfg := ConfigFile.new()
	var vs = load("res://scripts/visual_style.gd")
	if vs.write_cfg(cfg, "user://v59_test.cfg") != OK or vs.write_cfg(cfg, "/nonexistent_dir/x.cfg") == OK:
		print("ECHEC : write_cfg")
		ok = false
	# Basket
	main.start_game("basket")
	for i in 5:
		await process_frame
	var bk = main.game
	bk._ball.visible = true
	bk._ball.global_position = Vector3(0, 1.5, -2.0)
	bk._physics_process(0.011)
	var s0 = bk._shadows[0]
	if bk._shadows.size() != 1 or not s0.blob.visible or absf(s0.blob.global_position.y - 0.003) > 0.001 or s0.blob.scale.x >= 1.0:
		print("ECHEC : ombre basket ", s0.blob.visible, " ", s0.blob.global_position, " ", s0.blob.scale)
		ok = false
	bk._ball.visible = false
	bk._physics_process(0.011)
	if s0.blob.visible:
		print("ECHEC : ombre basket visible sans ballon")
		ok = false
	# Grenouille
	main.start_game("grenouille")
	for i in 5:
		await process_frame
	var gr = main.game
	gr._puck.visible = true
	gr._puck.global_position = Vector3(0, gr.TOP + 0.2, gr.cz)
	gr._physics_process(0.011)
	var ps = gr._puck_shadow
	if absf(ps.blob.global_position.y - (gr.TOP + 0.007)) > 0.002:
		print("ECHEC : ombre palet sur le meuble ", ps.blob.global_position)
		ok = false
	gr._puck.global_position = Vector3(2.5, 0.3, gr.cz)
	gr._physics_process(0.011)
	if absf(ps.blob.global_position.y - 0.003) > 0.002:
		print("ECHEC : ombre palet au sol ", ps.blob.global_position)
		ok = false
	# Mölkky
	main.start_game("molkky")
	for i in 5:
		await process_frame
	if main.game._shadows.size() != 13:
		print("ECHEC : ombres molkky ", main.game._shadows.size())
		ok = false
	main.queue_free()
	await process_frame
	if ok:
		print("SELFTEST v59=OK")
	quit()
