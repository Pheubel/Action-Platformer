class_name CharacterController
extends CharacterBody2D


@export_subgroup("Horizontal Movement")
## The horizontal top speed in pixels the player can move in 1 second.
@export var max_speed: float = 32: set = set_max_speed
## The time it takes for the player to reach maximum horizontal velocity from standstill.
@export var acceleration_time: float: set = set_acceleration_time
## The time it takes for the player to reach a standstil from their maximum velocity.
@export var deceleration_time: float: set = set_deceleration_time

@export_subgroup("Vertical Movement")
## The amount of jumps the player can perform before having to land again. Currently locked to 1 jump.
@export_range(1,1,1,"hide_slider") var maximum_jumps: int = 1
## The upwards power applied to the player when they jump
@export var jump_power: float = 20.0: set = set_power_jump
## Determines how strong the player's jump will be after they released the jump button while still traveling up after a jump.
@export_range(0.0, 1.0, 0.001) var jump_cutoff_factor: float = 0.5
## The time before the player landed where pressing the jump button will cause the player to jump as soon as they landed.
@export var jump_buffer: float = 0.2
## The time in where the player can still jump, despite no longer being on the ground.
@export var coyote_time: float = 0.2
## The downwards force applied to the player at all times.
@export var gravity: float = 20.0: set = set_gravity
## The modified gravity applied to the player when they are moving downwards.
@export var descending_gravity_modifier: float = 1.3
## The maximum downwards velocity that can be applied to a player.
@export var max_falling_velocity: float = 600.0


var processed_time: float = 0.0

var horizontal_direction: float = 0.0
var acceleration_factor: float
var deceleration_factor: float
var instant_stop: bool
var instant_acceleration: bool

var available_jumps: int
var jump_magnitude: float
var falling_time: float
var jump_buffered_timestamp: float = -INF


func _physics_process(delta: float) -> void:
	handle_vertical_movement(delta)
	handle_horizontal_movement(delta)
	
	processed_time += delta
	move_and_slide()


func handle_vertical_movement(delta: float) -> void:
	var jump_pressed: bool = Input.is_action_just_pressed(&"jump")
	var jump_released: bool = Input.is_action_just_released(&"jump")
	
	var applied_gravity: float = 0.0
	if velocity.y > 0:
		applied_gravity = gravity * descending_gravity_modifier
	else:
		applied_gravity = gravity
	
	velocity.y = minf(velocity.y + (applied_gravity * delta), max_falling_velocity)	
	
	if jump_released and velocity.y < 0.0:
		velocity.y *= jump_cutoff_factor
	
	# TODO: handle multipe jumps in the air
	if is_on_floor():
		available_jumps = maximum_jumps
		falling_time = 0
		
		if jump_pressed:
			_jump()
		elif (processed_time - jump_buffered_timestamp) < jump_buffer:
			jump_buffered_timestamp = -INF
			_jump()
	else:
		falling_time += delta
		
		if jump_pressed:
			if falling_time < coyote_time:
				_jump()
			else:
				jump_buffered_timestamp = processed_time


func handle_horizontal_movement(delta: float) -> void:
	var left_held: bool = Input.is_action_pressed(&"move_left")
	var right_held: bool = Input.is_action_pressed(&"move_right")
	
	# Horizontal movement
	if left_held == right_held:
		if instant_stop:
			velocity.x = 0.0
		else:
			_decelerate(delta)
	
	elif left_held:
		if (velocity.x < -max_speed) or instant_acceleration:
			velocity.x = -max_speed
		else:
			velocity.x = maxf(velocity.x - (acceleration_factor * delta), -max_speed)
		
		if velocity.x > 0.0:
			if instant_stop:
				velocity.x = 0.0
			else:
				_decelerate(delta)
	
	elif right_held:
		if (velocity.x > max_speed) or instant_acceleration:
			velocity.x = max_speed
		else:
			velocity.x = minf(velocity.x + (acceleration_factor * delta), max_speed)
		
		if velocity.x < 0.0:
			if instant_stop:
				velocity.x = 0.0
			else:
				_decelerate(delta)


func _jump():
	if available_jumps > 0:
		#print("jump!")
		velocity.y = -jump_magnitude
		available_jumps -= 1


func _update_jump_magnitude() -> void:
	jump_magnitude = jump_power * gravity
	print("jump magnitude:\t %d" % jump_magnitude)


func _decelerate(delta: float) -> void:
	var absolute_velocity: float = absf(velocity.x)
	var velocity_delta: float = deceleration_factor * delta
	
	if absolute_velocity < velocity_delta:
		velocity.x = 0.0
	else:
		velocity.x -= velocity_delta * signf(velocity.x)


func _update_acceleration_factor() -> void:
	if acceleration_time == 0.0:
		acceleration_factor = INF
		instant_acceleration = true
	else:
		acceleration_factor = max_speed / acceleration_time
		instant_acceleration = false
	print("acceleration time: \t%d\tacceleration factor: \t%d" % [acceleration_time, acceleration_factor])


func _update_deceleration_factor() -> void:
	if deceleration_time == 0.0:
		deceleration_factor = INF
		instant_stop = true
	else:
		deceleration_factor = max_speed / deceleration_time
		instant_stop = false
	print("deceleration time: \t%d\tdeceleration factor: \t%d" % [deceleration_time, deceleration_factor])


func set_power_jump(power: float) -> void:
	jump_power = maxf(power, 0.0)
	_update_jump_magnitude()


func set_gravity(grav: float) -> void:
	gravity = grav
	_update_jump_magnitude()


func set_max_speed(speed: float) -> void:
	max_speed = maxf(speed, 0.0)
	_update_acceleration_factor()
	_update_deceleration_factor()


func set_acceleration_time(time: float) -> void:
	acceleration_time = maxf(time, 0.0)
	_update_acceleration_factor()


func set_deceleration_time(time: float) -> void:
	deceleration_time = maxf(time, 0.0)
	_update_deceleration_factor()
