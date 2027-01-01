extends Node

#Ignoring errors so console doesn't give too many warnings
@warning_ignore("unused_signal")
signal player_interacted(player : Player)
@warning_ignore("unused_signal")
signal player_healed(healing_amount : float)

@warning_ignore("unused_signal")
signal input_hint_changed(hint : String)

@warning_ignore("unused_signal")
signal tutorial_prompt_entered(prompt : TutorialPrompt)
@warning_ignore("unused_signal")
signal tutorial_prompt_exited(prompt : TutorialPrompt)

@warning_ignore("unused_signal")
signal player_health_changed(hp : float, max_hp : float)

@warning_ignore("unused_signal")
signal back_to_title_screen()

# locked = a spell is using it, so it can't be gained right now
@warning_ignore("unused_signal")
signal player_sand_changed(sand : float, max_sand : float, locked : bool)
@warning_ignore("unused_signal")
signal player_ephemera_changed(ephemera : float, max_ephemera : float, locked : bool)

@warning_ignore("unused_signal")
signal player_weapon_swapped(slot : PlayerWeapons.Slot)

# The spell the heal button will cast
@warning_ignore("unused_signal")
signal player_spell_swapped(spell : SpellData)

@warning_ignore("unused_signal")
signal player_debuff_changed(type : PlayerDebuffs.Type, is_active : bool)

# A red coin was collected, or a save with other coins was loaded
@warning_ignore("unused_signal")
signal red_coins_changed()

# The money dropped by enemies, not the red coins
@warning_ignore("unused_signal")
signal player_currency_changed(amount : int)

# best_time is -1 when there is no record yet. is_full_run = started from a new game
@warning_ignore("unused_signal")
signal tutorial_finished(best_time : float, is_record : bool, is_full_run : bool)

# "reflect", "dash" or "jump", see three_way_door.gd
@warning_ignore("unused_signal")
signal challenge_finished(challenge : String)
