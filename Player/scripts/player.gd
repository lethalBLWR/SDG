class_name Player extends CharacterBody2D
# Player script contains all the states that the character
# will be in. With this, there are some methods that each of
# these states will have:

# handle_input
# process_function
# phyiscs_process_function

#Notable Things to Remeber:
# Character is 15 tiles tall/ 118 pixels
# 70 pixels wide
#Roughly 9 tiles
# Tile per pixel is 9

# Hit box:
# Radius of hit box: 21 pixels
# Height 118 pixels

# Tiles are roughly 28 pixels


#region / constant variables
# The names of the ability variables below. Pickups save themselves under the same names
const ABILITIES : Array[String] = ["dash", "rewind", "weapon_swap", "wall_jump", "double_jump"]
#endregion


#region / signals
signal damage_taken
#endregion


#region / export variables
# @export exposes these as editable fields in the Godot Inspector

# Movement
@export var move_speed : float = 900
@export var jump_velocity : float = 550
@export var max_fall_velocity : float = 450.0
@export_range(1.0, 5.0, 0.1) var fall_ease_power : float = 2.0

# Attack
# How fast every swing is. 1 = the animation's normal speed, 2 = twice as fast.
# Each weapon's own swing_speed is multiplied on top of this
@export_range(0.5, 3.0, 0.05) var attack_speed : float = 1.2

# Health
@export var max_hp : float = 40 :
	set(value):
		max_hp = value

		# Lowering max hp should also lower hp if it's now too high
		if(hp > max_hp):
			hp = max_hp

		Messages.player_health_changed.emit(hp, max_hp)

@export var hp : float = 40 :
	set(value):
		hp = clampf(value, 0, max_hp)
		Messages.player_health_changed.emit(hp, max_hp)

# Abilities
@export var dash : bool = false
@export var rewind : bool = false
@export var weapon_swap : bool = false :
	set(value):
		weapon_swap = value

		# Changes which weapon is in hand. The weapons don't exist yet while the scene loads
		if(is_node_ready()):
			weapons.update_player_look()

@export var wall_jump : bool = false
@export var pocket_anchor : bool = false
@export var double_jump : bool = false
#endregion


#region / standard variables
# This vector starts the direction at 0
var direction : Vector2 = Vector2.ZERO
# The last left/right button pressed: -1 = left, 1 = right
var last_pressed_x : float = 1.0

# This is a constant that describes the gravity that acts on the player,
# this determines how floaty a player is
var gravity : float = 800
# This is a multipler for how heavy the gravity will act on the player
var gravity_multiplier : float = 1.0

var jump_count : int = 0

# The money enemies drop. Kept in the save file
var currency : int = 0 :
	set(value):
		currency = maxi(value, 0)
		Messages.player_currency_changed.emit(currency)

# Was jump held when the game got paused? See _notification()
var jump_held_at_pause : bool = false
var dash_count : int = 0

# Made in _ready(), and only by the real player. A level's extra player gets deleted before it
# could add it, so the node would stay in memory forever
var burn : Burn

# Abilities that were taken away with the test tools, so they can be given back
var removed_abilities : Array[String] = []
#endregion


#region / state machine variables
# Hold each player state in an arrray
var states : Array[PlayerState]

var current_state : PlayerState :
	get : return states.front()

# previous state is the
var previous_state : PlayerState :
	get : return states[ 1 ]
#endregion


#region / on-ready variables
# $Sprite is the relative path of the character's sprite 2D

# Here is a variable named sprite that holds
# the character sprite
@onready var sprite: PlayerSprite = $Sprite2D
@onready var attack_sprite: Sprite2D = %AttackSprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

# This is one of two collision shapes that deal with the
# player. In this case, it acts the collision box
# for when the player is standing/running
@onready var collision_stand: CollisionShape2D = $CollisionStand

# This variable holds a one way shape cast, which scans
# underneath a region of space. Note: it is more
# computationally heavy and should not be used for a lot
# of platforms. Use a ray cast instead because it is a
# straight line versus this is a full body.
@onready var one_way_platform_shape_cast: ShapeCast2D = $OneWayPlatformShapeCast

@onready var attack_area: AttackArea = $AttackArea
@onready var weapons: PlayerWeapons = %PlayerWeapons
@onready var runes: PlayerRunes = %PlayerRunes
@onready var kairomancy: Kairomancy = %Kairomancy
@onready var debuffs: PlayerDebuffs = %PlayerDebuffs
@onready var damage_area: DamageArea = %DamageArea
@onready var da_stand: CollisionShape2D = %DAStand

@onready var drop_timer : Timer = $Timer
@onready var debug_timer: Timer = %DebugTimer

# Remembers safe ground and respawns the player there (see OutOfBounds)
@onready var respawn_tracker: RespawnTracker = %RespawnTracker
#endregion
# Added random comment


func drop_through() -> void:
	# If the timer is still running, we're already mid-drop,
	# so don't start another one
	if(!drop_timer.is_stopped()):
		return

	# Turn off mask layer 2 (One Way Platform)
	# so the player stops colliding with one-way platforms and falls through.
	set_collision_mask_value(2, false)

	# Start the drop timer (length set by Wait Time in the Inspector). When it
	# finishes, _on_timer_timeout() turns mask layer 2 back on."
	drop_timer.start()


func can_drop_through() -> bool:
	if(!is_on_floor()):
		# Returning a false statement whenever
		return false

	one_way_platform_shape_cast.force_shapecast_update()

	# returns a boolean of whether the one way plat is colliding with the
	# player or
	return one_way_platform_shape_cast.is_colliding()


# Chaning the collision layer to the layer that deals with one way platforms
func _on_timer_timeout() -> void:
	set_collision_mask_value(2, true)


func _ready() -> void:
	if(get_tree().get_first_node_in_group("Player") != self):
		# queue_free() only deletes at the end of the frame, so stop this
		# duplicate from processing (its states array is empty) until then
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		self.queue_free()
		return

	# This connects the timer for the one way plat collision and the
	# function that allows for the one way platform to collide with players
	drop_timer.timeout.connect(_on_timer_timeout)
	debug_timer.timeout.connect(_on_debug_timer_timeout)

	hp = max_hp

	# The state name above the player is only for testing
	$Label.visible = PlayerHud.has_test_tools()

	# Creates the player's states
	initialize_states()

	# After a scene change, the new level is added after the player and gets
	# drawn on top of them. A higher z_index keeps the player in front.
	# level_1 already sets this to 1, but the other levels leave it at 0
	z_index = 1

	self.call_deferred("reparent", get_tree().root)

	Messages.player_healed.connect(_on_player_healed)
	Messages.back_to_title_screen.connect(queue_free)
	damage_area.damage_taken.connect(_on_damage_taken)
	burn = Burn.new()
	add_child(burn)
	hp = max_hp
	pass


# Letting go of jump while the game is paused sends no input to the player, so cut the
# jump short here instead, same as jump.gd does
func _notification(what : int) -> void:
	if(what == NOTIFICATION_PAUSED):
		jump_held_at_pause = Input.is_action_pressed("jump")
	elif(what == NOTIFICATION_UNPAUSED):
		if(jump_held_at_pause && !Input.is_action_pressed("jump") && velocity.y < 0):
			velocity.y *= 0.5


# Changes the state based on
func _unhandled_input(event: InputEvent) -> void:
	# No pausing, interacting or healing once the player is dead
	if(current_state is PlayerStateDeath):
		return

	# A held stick or trigger sends an event for every tiny movement, and each one
	# would count as a new press
	if(event is InputEventJoypadMotion && !is_new_press(event)):
		return

	if(event.is_action_pressed("action")):
		Messages.player_interacted.emit(self)
	elif(event.is_action_pressed("pause")):
		get_tree().paused = true

		var pause_menu : PauseMenu = load("res://General/UI/Pause Menu/PauseMenu.tscn").instantiate()
		add_child(pause_menu)
		return

	# Needs the ability
	if(event.is_action_pressed("swap_weapon") && weapon_swap):
		weapons.swap()

	# Spells don't change the state, so the player can keep moving and attacking
	if(event.is_action_pressed("swap_spell")):
		kairomancy.swap_spell()
	elif(event.is_action_pressed("heal")):
		kairomancy.press_cast()

	# Remember which way was pressed last (used by face_attack_direction)
	if(event.is_action_pressed("left")):
		last_pressed_x = -1.0
	elif(event.is_action_pressed("right")):
		last_pressed_x = 1.0

	# Debug code:
	# - and = change the hp by 3, or by 10 while holding Shift. 0 gives the crimson debuff.
	# 9 gives the next rune and the next weapon that the player doesn't have yet
	if(PlayerHud.has_test_tools() && event is InputEventKey && event.pressed):
		var amount : float = 3.0
		if(event.shift_pressed):
			amount = 10.0

		if(event.keycode == KEY_MINUS):
			hp -= amount
		elif(event.keycode == KEY_EQUAL):
			hp += amount
		elif(event.keycode == KEY_0 && !event.is_echo()):
			debuffs.add(PlayerDebuffs.Type.CRIMSON)
		elif(event.keycode == KEY_9 && !event.is_echo()):
			give_next_gear()

	change_state( current_state.handle_input( event ))

	pass


# True if this event pressed or let go of an action, instead of only moving a stick or
# trigger that was already held
func is_new_press(event : InputEvent) -> bool:
	for action in InputMap.get_actions():
		if(Input.is_action_just_pressed_by_event(action, event)
			|| Input.is_action_just_released_by_event(action, event)):
			return true

	return false


func _process(_delta: float) -> void:
	update_direction()
	change_state( current_state.process( _delta ))
	pass


func _physics_process(_delta: float) -> void:
	# Gravity gets weaker as the player nears max fall speed, so the fall
	# curves into terminal velocity instead of stopping at it abruptly
	var fall_ease : float = 1.0

	if(velocity.y > 0):
		# 0 = not falling yet, 1 = at max fall speed
		var ratio : float = clampf(velocity.y / max_fall_velocity, 0.0, 1.0)
		fall_ease = 1.0 - pow(ratio, fall_ease_power)

	velocity.y += gravity * _delta * gravity_multiplier * fall_ease

	# Safety net, so the speed can never go above the cap
	velocity.y = clampf(velocity.y, -10000.0, max_fall_velocity)

	move_and_slide()
	change_state(current_state.physics_process(_delta))
	check_death()
	pass


# Checked every physics frame, so anything that lowers hp to 0 can kill the player
func check_death() -> void:
	if(hp > 0):
		return

	# Let the knockback finish first, take_damage.gd goes to Death on its own
	if(current_state is PlayerStateTakeDamage):
		return

	# change_state() does nothing if the player is already in Death
	change_state(%Death)


# Called after a save is loaded. The player survives scene changes, so without
# this they would still be in the Death state
func revive() -> void:
	burn.stop()
	kairomancy.stop_spells()
	debuffs.remove_all()

	if(current_state is PlayerStateDeath):
		velocity = Vector2.ZERO
		change_state(%Idle)


#
func initialize_states() -> void:
	#Create an empty array to hold the states
	states = []

	#gather all states
	for c in $States.get_children():
		# if the random value c is a playerState, add the
		# current state to the array of states

		if(c is PlayerState):
			states.append( c )
			c.player = self

		pass

	# If there are no states, then exit out of the function
	if(states.size() == 0):
		return

	#initialize all states
	for state in states:
		# Run the state's init function
		state.init()

	#set our first state
	change_state( current_state )

	# Run the current state's enter function
	current_state.enter()

	# Track the current state's name in a label
	$Label.text = current_state.name
	pass


# Pass to a new state, if the new state is null, leave the current state and
# print out a debug log
# state that we just added. If null, exit out of the program
# Returns a PlayerState
func change_state( new_state : PlayerState) -> void:
	if(new_state == null):
		return
	elif(new_state == current_state):
		return

	# The new state can refuse, like an attack that is still on cooldown
	elif(!new_state.can_enter()):
		return

	#
	# This is the one that will be running all of the states
	# If in this state, use the exit function of that state
	# and run it
	if(current_state):
		current_state.exit()

	# Adds the new state to the front of the array
	# array, making it the current state
	states.push_front( new_state )

	# Call the enter function of the current state
	current_state.enter()

	# Change the array size to 3 to limit how many states
	# there can be at any given time
	states.resize( 3 )

	# Keep a label that holds the current state's name.
	# This name is then going to be displayed, above the
	# player
	$Label.text = current_state.name
	pass


func update_direction() -> void:
	# Updates what the previous direction is based on what the current
	# direction is
	var prev_direction : Vector2 = direction

	var x_axis = Input.get_axis("left", "right")
	var y_axis = Input.get_axis("up", "down")
	direction = Vector2(x_axis, y_axis)

	if(prev_direction.x != direction.x):
		face(direction.x)

	pass


# Turns the body, sword and attack area together. 0 keeps the current facing
func face(direction_x : float) -> void:
	attack_area.flip(direction_x)

	# Left Direction
	if(direction_x < 0):
		# Allows for the sprite to be flipped
		sprite.flip_h = true
		attack_sprite.flip_h = true
		attack_sprite.position.x = -24

	#Right Direction
	elif(direction_x > 0):
		sprite.flip_h = false
		attack_sprite.flip_h = false
		attack_sprite.position.x = 24


# Called at the start of every swing, so the attack goes the way the player is pressing
func face_attack_direction() -> void:
	# Read the input now instead of waiting for the next _process()
	update_direction()

	# Left and right held together cancel out to 0, so use whichever was pressed last
	if(Input.is_action_pressed("left") && Input.is_action_pressed("right")):
		face(last_pressed_x)


func _on_debug_timer_timeout() -> void:
	print("Current state: ", current_state.name)


func _on_player_healed(heal_amount : float) -> void:
	if(debuffs.can_heal()):
		hp += heal_amount


func _on_damage_taken(incoming_attack : AttackArea) -> void:
	if(current_state is PlayerStateDeath):
		return
	hp -= incoming_attack.damage
	damage_taken.emit()

	if(incoming_attack.burn_hits > 0):
		burn.start(incoming_attack.burn_damage, incoming_attack.burn_hits)

	if(incoming_attack.crimson):
		debuffs.add(PlayerDebuffs.Type.CRIMSON)


# Only for testing, until there are runes and weapons to find in the levels
func give_next_gear() -> void:
	for rune in runes.all_runes:
		if(!runes.is_owned(rune)):
			runes.unlock(rune)
			break

	for weapon in weapons.all_weapons:
		if(!weapons.is_owned(weapon)):
			weapons.unlock(weapon)
			break

	Audio.ui_success()


# Gives the jumps and dash back when the player lands without leaving their state, like in
# the middle of a swing
func reset_air_moves() -> void:
	if(is_on_floor()):
		jump_count = 0
		dash_count = 0


# Called when the test tools are turned on or off, and after a save is loaded
func update_test_tools() -> void:
	$Label.visible = PlayerHud.has_test_tools()

	if(!PlayerHud.hide_test_abilities):
		for ability in removed_abilities:
			set(ability, true)

		removed_abilities.clear()
		return

	for ability in ABILITIES:
		# Picked up for real, so the player keeps it
		if(SaveManager.persistent_data.get(ability, "") == "acquired"):
			continue

		# Turned on at an AbilityStation, so the player keeps that one too
		if(SaveManager.persistent_data.get("chosen_" + ability, false)):
			continue

		if(get(ability)):
			set(ability, false)
			removed_abilities.append(ability)

	# Without the swap the player would be stuck with the second weapon
	if(!weapon_swap):
		weapons.equip(PlayerWeapons.Slot.SAND)


# Turns an ability on or off (see ability_station.gd). Remembered in the save file
func choose_ability(ability : String, is_on : bool) -> void:
	set(ability, is_on)
	SaveManager.persistent_data["chosen_" + ability] = is_on

	# The test tools would give it back otherwise
	removed_abilities.erase(ability)

	# Without the swap the player would be stuck with the second weapon
	if(!weapon_swap):
		weapons.equip(PlayerWeapons.Slot.SAND)


func _can_dash() -> bool:
	if(dash == false || dash_count > 0):
		return false
	return true
