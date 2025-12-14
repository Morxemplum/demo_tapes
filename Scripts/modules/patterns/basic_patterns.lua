require("modules.wall_system.presets")
local pm = require("modules.patterns.fundamentals")
require("modules.patches.namespaced_bindings")

--[[
    This file establishes basic patterns that are typically seen in packs like "Cube", alongside some
    other patterns that have been commonly made in user packs.

    Unlike fundamentals, pattern functions here have no prefix and are not global. They will often 
    times be less customizable than the fundamentals, as this is meant to be tailored for my "Demo 
    Tapes" pack. Please feel free to tweak these pattern functions to your liking.

    The convention for a "pattern" file should be defining local functions, and then at EOF, return
    a table that contains your pattern functions. This ensures that pattern lookups can not only be 
    named by the pack developer using them, but also enforces a namespace convention to disambiguate
    patterns with similar names, and identify where a pattern comes from.
]]

-- Also, be sure to also use custom pattern files to add your own defaults to the pattern manager.
pm.defaults.step = 1
pm.defaults.vortex_loops = 1

-- ## PATTERN FUNCTIONS ## --

-- Spawns two barrages. The second barrage will have a gap on the exact opposite side of the first.
local function inverse_barrage(side, reps, spacing, truncate)
    spacing = spacing or pm.adaptive_travel_distance() * pm.half_sides() * Level.get_delay_mult()
    truncate = truncate or pm.defaults.truncate_side

    for i = 1, reps do
        Common_Barrage(side)
        pm.advance_pointer(spacing)
        local opposite = side + pm.half_sides()
        if truncate then
            opposite = math.floor(opposite)
        end
        Common_Barrage(opposite)
        if i < reps then
            pm.advance_pointer(spacing)
        end
    end
    pm.end_pattern()
end

-- Spawns consecutive alt barrages, where the gaps and walls invert each other, alternating.
local function invert_alts(reps, spacing, barrage_length, gap_length)
    barrage_length = barrage_length or pm.defaults.segment_length
    gap_length = gap_length or pm.defaults.gap_size

    local side = pm.random_side()
    spacing = spacing or pm.adaptive_travel_distance() * (barrage_length + gap_length / 2) * Level.get_delay_mult()
    for i = 1, reps do
        Common_Alt_Barrage(side, nil, barrage_length, gap_length)
        pm.advance_pointer(spacing)
        Common_Alt_Barrage(side + barrage_length, nil, gap_length, barrage_length)
        if i < reps then
            pm.advance_pointer(spacing)
        end
    end
    pm.end_pattern()
end

-- Spawns a series of barrages that position themselves in a spiral-like movement.
local function barrage_spiral(side, amount, spacing, step, direction)
    -- Barrage spirals can vary widely on spacing, so it's a required argument here
    step = step or pm.defaults.step
    direction = direction or pm.defaults.direction

    local pos = side
    for i = 1, amount do
        Common_Barrage(pos)
        pos = pos + (step * direction)
        if (i < amount) then
            pm.advance_pointer(spacing)
        end
    end
    pm.end_pattern()
end

-- Spawns vortexes that go in a singular direction the entire time
local function vortex_directional(side, amount, direction)
    -- Amount is a required argument here
    direction = direction or pm.defaults.direction

    local pos = side
    local spacing = pm.adaptive_travel_distance() * Level.get_delay_mult()
    for i = 1, amount do
        Common_Vortex(pos)
        pos = pos + direction
        if (i < amount) then
            pm.advance_pointer(spacing)
        end
    end
    pm.end_pattern()
end

-- Spawns "amount" vortexes before changing direction and spawning "amount" more vortexes
local function vortex_bidirectional(side, amount, reps, direction)
    reps = reps or pm.defaults.vortex_loops
    direction = direction or pm.defaults.direction

    local pos = side
    local spacing = pm.adaptive_travel_distance() * Level.get_delay_mult()
    for i = 1, reps do
        for j = 1, amount do
            Common_Vortex(pos + (j - 1) * direction)
            pm.advance_pointer(spacing)
        end
        for j = 1, amount + 1 do
            Common_Vortex(pos + amount * direction - (j - 1) * direction)
            if (j < amount + 1 or i < reps) then
                pm.advance_pointer(spacing)
            end
        end
    end
    pm.end_pattern()
end

-- A wrapped preset for the spiral function
local function spiral(num_loops, direction)
    num_loops = num_loops or pm.defaults.spiral_loops
    direction = direction or pm.defaults.direction

    Common_Spiral(pm.random_side(), direction, num_loops)
    pm.end_pattern()
end

-- A wrapped preset for the mirror spiral function
local function mirror_spiral(num_loops, direction)
    num_loops = num_loops or math.floor(pm.defaults.spiral_loops / 2)
    direction = direction or pm.defaults.direction

    Common_Mirror_Spiral(pm.random_side(), direction, num_loops)
    pm.end_pattern()
end

-- Spawns a mirror spiral that goes "num_loops" before changing direction and doing "num_loops" again
local function mirror_spiral_bidirectional(num_loops, direction)
    num_loops = num_loops or math.floor(pm.defaults.spiral_loops / 2)
    direction = direction or pm.defaults.direction

    local side = pm.random_side()
    Common_Mirror_Spiral(side, direction, num_loops)
    Common_Mirror_Spiral(side, -direction, num_loops)
    pm.end_pattern()
end

-- Spawns a series of barrages facing the same direction, but a wall occupies the gap between each barrage
local function blocked_barrage_corridor(side, num_barrages)
    local spacing = pm.adaptive_travel_distance() * Level.get_delay_mult()
    for i = 1, num_barrages do
        Common_Barrage(side)
        if i < num_barrages then
            pm.advance_pointer(spacing)
            pm.defaults.wall_func(side, nil, DISTANCE_POINTER, unpack(pm.defaults.wall_args))
            pm.advance_pointer(pm.defaults.thickness + spacing)
        end
    end
    pm.end_pattern()
end

-- A variant of inverse_barrage that uses split barrages instead
local function inverse_split_barrage(side, reps, spacing, truncate)
    spacing = spacing or pm.adaptive_travel_distance() * Level.get_delay_mult() -- The distance between gaps in this pattern are smaller than inverse_barrage
    truncate = truncate or pm.defaults.truncate_side

    for i = 1, reps do
        Common_Split_Barrage(side)
        pm.advance_pointer(spacing)
        local opposite = side + pm.half_sides()
        if truncate then
            opposite = math.floor(opposite)
        end
        Common_Split_Barrage(opposite)
        if i < reps then
            pm.advance_pointer(spacing)
        end
    end
    pm.end_pattern()
end

-- The basic tunnel pattern, where you have to take the long way to get to the gap
local function basic_tunnel(side, reps)
    reps = reps or pm.defaults.tunnel_reps

    Common_Tunnel(side, nil, nil, reps)
    pm.end_pattern()
end

-- A variant of the tunnel pattern where the barrage stops at the opposite of the tunnel segment
local function middle_tunnel(side, reps)
    reps = reps or pm.defaults.tunnel_reps

    Common_Tunnel(side, nil, pm.adaptive_travel_distance() * 2, reps, nil, pm.half_sides() - 1)
    pm.end_pattern()
end

-- A variant of the tunnel pattern where the tunnel segment takes up half of the polygon
local function half_tunnel(side, reps)
    reps = reps or pm.defaults.tunnel_reps

    Common_Tunnel(side, nil, pm.adaptive_travel_distance() * pm.half_sides(), reps, nil, nil, pm.half_sides())
    pm.end_pattern()
end

-- A variant of the tunnel pattern where the tunnel, barrage, and the gap are equally divided among all sides
local function equi_tunnel(side, reps)
    reps = reps or pm.defaults.tunnel_reps

    local equi_sides = Level.get_sides() / 3
    if (pm.defaults.truncate_side) then
        equi_sides = math.floor(equi_sides)
    end
    Common_Tunnel(side, nil, pm.adaptive_travel_distance() * 1.5, reps, nil, equi_sides, equi_sides)
    pm.end_pattern()
end

-- A wrapper of the alt tunnel pattern
local function alt_tunnel(side, reps, num)
    reps = reps or pm.defaults.tunnel_reps
    num = num or pm.defaults.tunnel_alt_amount

    Common_Alt_Tunnel(side, nil, reps, nil, nil, num)
    pm.end_pattern()
end

return {
    inverse_barrage = inverse_barrage,
    invert_alts = invert_alts,
    barrage_spiral = barrage_spiral,
    vortex_directional = vortex_directional,
    vortex_bidirectional = vortex_bidirectional,
    spiral = spiral,
    mirror_spiral = mirror_spiral,
    mirror_spiral_bidirectional = mirror_spiral_bidirectional,
    blocked_barrage_corridor = blocked_barrage_corridor,
    inverse_split_barrage = inverse_split_barrage,
    basic_tunnel = basic_tunnel,
    middle_tunnel = middle_tunnel,
    half_tunnel = half_tunnel,
    equi_tunnel = equi_tunnel,
    alt_tunnel = alt_tunnel
}