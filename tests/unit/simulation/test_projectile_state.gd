extends GutTest


func test_projectile_state_defaults_and_sanitize() -> void:
	var proj: ProjectileState = ProjectileState.new()
	assert_eq(proj.projectile_id, ProjectileState.DEFAULT_PROJECTILE_ID)
	assert_almost_eq(proj.damage_percent, 15.0, 0.001)
	assert_almost_eq(proj.remaining_lifetime, ProjectileState.DEFAULT_LIFETIME, 0.001)
	assert_true(proj.is_active)

	proj.projectile_id = &""
	proj.damage_percent = 200.0
	proj.remaining_lifetime = -2.0
	proj.sanitize()
	assert_eq(proj.projectile_id, ProjectileState.DEFAULT_PROJECTILE_ID)
	assert_almost_eq(proj.damage_percent, 100.0, 0.001)
	assert_almost_eq(proj.remaining_lifetime, 0.0, 0.001)
	assert_false(proj.is_active)


func test_projectile_state_deactivate() -> void:
	var proj: ProjectileState = ProjectileState.new()
	proj.deactivate()
	assert_false(proj.is_active)
	assert_almost_eq(proj.remaining_lifetime, 0.0, 0.001)
