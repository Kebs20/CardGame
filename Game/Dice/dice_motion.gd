extends RigidBody3D
# Jolt owns every released transform. No target face or reveal interpolation.
const LAYER := 1 << 19
var touching_surface := false
var impact_energy := 0.0
var curve := 0.0
var flight_age := 0.0
var previous_velocity := Vector3.ZERO
var impact_cooldown := 0.0
var launch_pending := false
var initial_velocity := Vector3.ZERO
var initial_spin := Vector3.ZERO
var initial_transform := Transform3D.IDENTITY

func _init() -> void:
	freeze = true
	collision_layer = 0
	collision_mask = 0
	continuous_cd = true
	max_contacts_reported = 12
	mass = 0.32
	gravity_scale = 18.0 / 9.8
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.22
	angular_damp = 0.32
	var surface := PhysicsMaterial.new()
	surface.friction = 0.58
	surface.bounce = 0.22
	physics_material_override = surface

func launch(velocity: Vector3, spin: Vector3, bend: float) -> void:
	flight_age = 0.0
	impact_cooldown = 0.0
	impact_energy = 0.0
	touching_surface = false
	curve = bend
	previous_velocity = velocity
	collision_layer = LAYER
	collision_mask = LAYER
	initial_velocity=velocity
	initial_spin=spin
	initial_transform=global_transform
	launch_pending=true
	freeze = false
	sleeping = false

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if launch_pending:
		state.transform=initial_transform
		state.linear_velocity=initial_velocity
		state.angular_velocity=initial_spin
		launch_pending=false
	flight_age += state.step
	impact_cooldown = maxf(0.0, impact_cooldown - state.step)
	touching_surface = state.get_contact_count() > 0
	if touching_surface:
		var change := (previous_velocity - state.linear_velocity).length()
		if change > 0.65 and impact_cooldown <= 0.0:
			impact_energy = maxf(impact_energy, clampf(change / 6.0, 0.1, 1.0))
			impact_cooldown = 0.10
	elif flight_age < 0.75:
		# Only a short curve in the air. Jolt resolves contacts and the landing.
		var tangent := Vector3(-state.linear_velocity.z, 0, state.linear_velocity.x).normalized()
		state.apply_central_force(tangent * curve * mass * 1.5)
	previous_velocity = state.linear_velocity
