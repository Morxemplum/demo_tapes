--[[
    Written by Synth Morxemplum.

    This script patches Pseudogame (yes, we are *really* getting meta) by adding an "instances"
    table to the global PseudoGame table, and overrides the constructor for a "Game" instance to 
    add its result to this table. This is meant to make it much easier to keep track of all created
    game instances from Pseudogame, as some of my modules need a reference to the game instance to 
    properly interface with.
]]
local psg = RequireDependency("library_pseudogame", "pseudogame", "main.lua", true)

psg.PseudoGame.instances = {}

local old_game_constructor = psg.PseudoGame.game.Game.new
function psg.PseudoGame.game.Game:new(options)
    local result = old_game_constructor(self, options)
    psg.PseudoGame.instances[#psg.PseudoGame.instances+1] = result
    return result
end