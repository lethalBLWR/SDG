class_name Kairomancy extends Node
# Holds the player's sand and ephemera, and runs the spells they pay for.
# Weapons earn them by hitting enemies, see "gives_resources" in damage_area.gd


#region / export variables
@export_group("Spells")
@export var bask : SpellData
@export var radiate : SpellData

# How long the button has to be held to cast the Attuned version
@export_range(0.1, 1.0, 0.05, "suffix:s") var hold_time : float = 0.3

@export_group("Sand")
@export var max_sand : float = 60.0

# For each enemy hit, so one swing through three enemies gives three times this
@export var sand_per_hit : float = 8.5

@export_group("Ephemera")
@export var max_ephemera : float = 60.0
@export var ephemera_per_hit : float = 8.5
#endregion


#region / standard variables
# The spell the heal button casts. Bask uses sand, Radiate uses ephemera
var selected_spell : SpellData

# Waiting to see if the button is tapped or held, and for how long so far
var is_holding : bool = false
var held_for : float = 0.0

# The spell that was selected when the button went down, so swapping can't change it
var held_spell : SpellData

# Every spell that is running, and how many seconds each one has left
var active_spells : Dictionary[SpellData, float] = {}

var sand : float = 0.0 :
	set(value):
		sand = clampf(value, 0, max_sand)
		Messages.player_sand_changed.emit(sand, max_sand, sand_locked)

var ephemera : float = 0.0 :
	set(value):
		ephemera = clampf(value, 0, max_ephemera)
		Messages.player_ephemera_changed.emit(ephemera, max_ephemera, ephemera_locked)

# True while a spell is using that resource, so it can't be gained or spent
var sand_locked : bool = false :
	set(value):
		sand_locked = value
		Messages.player_sand_changed.emit(sand, max_sand, sand_locked)

var ephemera_locked : bool = false :
	set(value):
		ephemera_locked = value
		Messages.player_ephemera_changed.emit(ephemera, max_ephemera, ephemera_locked)
#endregion


#region / on-ready variables
@onready var player: Player = get_parent()

# Only the player's sword, so cannon shots and spikes never give anything
@onready var attack_area: AttackArea = $"../AttackArea"
@onready var weapons: PlayerWeapons = %PlayerWeapons
#endregion


func _ready() -> void:
	# A level's extra player gets deleted (see player.gd), so it can't change the HUD
	if(get_tree().get_first_node_in_group("Player") != get_parent()):
		return

	# Setting them tells the HUD, so a new game doesn't show the last one's amounts
	sand = 0
	ephemera = 0

	selected_spell = bask
	Messages.player_spell_swapped.emit(selected_spell)

	attack_area.hit_landed.connect(_on_hit_landed)
	Messages.player_debuff_changed.connect(_on_debuff_changed)


func _physics_process(delta : float) -> void:
	update_hold(delta)

	if(active_spells.is_empty()):
		return

	if(player.hp <= 0):
		stop_spells()
		return

	# keys() is a copy, so spells can be removed during the loop
	for spell in active_spells.keys():
		run_spell(spell, delta)


# Tap = the selected spell, hold = its Attuned version
func press_cast() -> void:
	# Can't pay for the Attuned one, so there is nothing to wait for
	if(!can_cast(selected_spell.attuned)):
		cast(selected_spell)
		return

	is_holding = true
	held_for = 0.0
	held_spell = selected_spell


func update_hold(delta : float) -> void:
	if(!is_holding):
		return

	if(!Input.is_action_pressed("heal")):
		is_holding = false
		cast(held_spell)
		return

	held_for += delta
	if(held_for >= hold_time):
		is_holding = false
		cast(held_spell.attuned)


# A spell that is already running keeps going
func swap_spell() -> void:
	if(selected_spell == bask):
		select_spell(radiate)
	else:
		select_spell(bask)


# Also used when a save is loaded
func select_spell(spell : SpellData) -> void:
	selected_spell = spell
	Messages.player_spell_swapped.emit(selected_spell)


# Returns false if the player can't pay for it, or something it needs is in use
func cast(spell : SpellData) -> bool:
	if(!can_cast(spell)):
		return false

	active_spells[spell] = spell.duration

	if(spell.sand_cost > 0):
		sand_locked = true

	if(spell.ephemera_cost > 0):
		ephemera_locked = true

	return true


func can_cast(spell : SpellData) -> bool:
	if(spell == null || player.hp <= 0):
		return false

	# Crimson: don't let the player waste sand on a heal that does nothing
	if(spell.heal_percent > 0 && !player.debuffs.can_heal()):
		return false

	return can_spend(spell.sand_cost, spell.ephemera_cost)


func run_spell(spell : SpellData, delta : float) -> void:
	# The last step can be shorter, so the spell never costs or heals too much
	var time : float = minf(delta, active_spells[spell])

	# How much of the whole spell happens in this step
	var part : float = time / spell.duration

	if(spell.sand_cost > 0):
		sand -= spell.sand_cost * part

	if(spell.ephemera_cost > 0):
		ephemera -= spell.ephemera_cost * part

	if(spell.heal_percent > 0):
		player.hp += player.max_hp * spell.heal_percent * part

	active_spells[spell] -= time
	if(active_spells[spell] <= 0):
		stop_spell(spell)


func stop_spell(spell : SpellData) -> void:
	active_spells.erase(spell)

	if(spell.sand_cost > 0):
		sand_locked = false

	if(spell.ephemera_cost > 0):
		ephemera_locked = false


func stop_spells() -> void:
	is_holding = false

	for spell in active_spells.keys():
		stop_spell(spell)


# 1 = normal damage. Read at the start of every swing (see player_weapons.gd)
func get_damage_multiplier() -> float:
	var multiplier : float = 1.0
	for spell in active_spells:
		multiplier += spell.extra_damage

	return multiplier


func gain_sand(amount : float) -> void:
	if(sand_locked):
		return

	sand += amount


func gain_ephemera(amount : float) -> void:
	if(ephemera_locked):
		return

	ephemera += amount


# A cost of 0 means the spell doesn't use that resource, so its lock doesn't matter
func can_spend(sand_cost : float, ephemera_cost : float) -> bool:
	if(sand_cost > 0 && (sand_locked || sand < sand_cost)):
		return false

	if(ephemera_cost > 0 && (ephemera_locked || ephemera < ephemera_cost)):
		return false

	return true


# Runs once for every target the swing hits, so more enemies give more
func _on_hit_landed(damage_area : DamageArea) -> void:
	if(!damage_area.gives_resources):
		return

	if(weapons.swing_slot == PlayerWeapons.Slot.SAND):
		gain_sand(sand_per_hit)
	else:
		gain_ephemera(ephemera_per_hit)


# A heal that is already running stops, and the player keeps what it didn't use yet
func _on_debuff_changed(_type : PlayerDebuffs.Type, is_active : bool) -> void:
	if(!is_active || player.debuffs.can_heal()):
		return

	for spell in active_spells.keys():
		if(spell.heal_percent > 0):
			stop_spell(spell)
