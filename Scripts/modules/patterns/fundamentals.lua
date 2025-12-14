require("modules.patches.namespaced_bindings")
local ws = require("modules.wall_system.core")
require("modules.wall_system.presets")

--[[
    This establishes fundamental building blocks to constructing patterns, similar to how vanilla
    does it. In addition, the most basic patterns or constructs are present in this module, giving
    you plenty to start from.

    As walls from my system react to changes in the speed multiplier by default, a traditional 
    temporal pattern system (i.e. patterns are constructed based on delays) will not properly adapt 
    to fluctuating speeds. This pattern system is a spatial pattern system (i.e. based on distance)
    and is the basis for spawning patterns using my wall system.

    In my pattern system, there is no such thing as a "perfect delay" or a "perfect thickness". This
    is done as a simplification of the pattern construction process. Plus, these concepts depend on
    the speed multiplier; doing so would regress one of the main advantages of the spatial pattern 
    system. To adjust distance/delay, either change the "delay" defaults directly, supply your own 
    delay value in a pattern call, or change the level's delay multiplier.
]]

-- The distance pointer is the reference pointer to use to gauge the distance from the center.
-- This is the fundamental value used to help space walls in a pattern correctly
DISTANCE_POINTER = Level.walls.get_spawn_distance()
-- This constance is the offset from the distance pointer where the despawn zone will be at.
-- This removes the worry about accidentally making patterns that are too lengthy and would be cut off
WALL_DESPAWN_OFFSET = 100
-- If the distance pointer is passively moving backwards, what should be the maximum distance?
-- This is meant to help clear out walls that are moving too far back and out of view.
-- A value of 0 means there is no maximum distance.
MAX_POINTER_DISTANCE = 0

-- Defaults are configurable values. If you don't specify them in pattern arguments, it'll fallback to these values.
-- These can be changed by pack developers to their liking, if they don't want to repeatedly provide arguments in pattern calls.
-- (Credit to Baum for the idea)
local defaults = {
    pattern_spacing = 360,

    gap_size = 1,
    thickness = 40,
    wall_func = Common_Polygonal_Wall,
    wall_args = {},
    truncate_side = true, -- My default wall_func has a quirk of accepting decimal side values. I think it's a feature, but it can look out of place; this value can correct it for you.
    segment_length = 1,
    spiral_loops = 2,
    side_travel_distance = 100, -- How much space is needed to accommodate the player being able to travel one side
    tunnel_reps = 2,
    tunnel_alt_amount = 2
}

-- This metatable will handle special values in our defaults. These are values we want to be randomized.
setmetatable(defaults, {
    __index = function(_, key)
        if key == "direction" then
            return math.random(0, 1) * 2 - 1
        end
    end
})

-- ## START POINTER RELATED FUNCTIONS ## --

local function set_pointer(radius)
    if (DISTANCE_POINTER - radius >= WALL_DESPAWN_OFFSET) then
        error("Attempted to move distance pointer forward enough to where walls despawn ("..DISTANCE_POINTER.." - "..radius.." >= "..WALL_DESPAWN_OFFSET..")")
    end
    ws.set_despawn_distance(radius + WALL_DESPAWN_OFFSET)
    DISTANCE_POINTER = radius
end

-- Advances the pointer by a certain amount. The recommended way to construct patterns
local function advance_pointer(amount)
    if (amount < 0 and -amount >= WALL_DESPAWN_OFFSET) then
        error("The distance pointer was pushed forward enough to where walls would despawn ("..DISTANCE_POINTER.." - "..amount.." >= "..WALL_DESPAWN_OFFSET..")")
    end
    DISTANCE_POINTER = DISTANCE_POINTER + amount
    ws.set_despawn_distance(DISTANCE_POINTER + WALL_DESPAWN_OFFSET)
end

local function reset_pointer()
    DISTANCE_POINTER = Level.walls.get_spawn_distance()
    ws.set_despawn_distance(DISTANCE_POINTER + WALL_DESPAWN_OFFSET)
end

-- The pointer will gravitate like how all walls gravitate
local function update_pointer(delta_time)
    DISTANCE_POINTER = DISTANCE_POINTER - Level.get_speed() * 5 * delta_time
    -- Clamp the distance pointer
    if (MAX_POINTER_DISTANCE ~= 0 and Level.get_adjusted_speed() < 0) then
        DISTANCE_POINTER = math.min(DISTANCE_POINTER, MAX_POINTER_DISTANCE)
    end
    DISTANCE_POINTER = math.max(DISTANCE_POINTER, 0)

    ws.set_despawn_distance(DISTANCE_POINTER + WALL_DESPAWN_OFFSET)
end

-- Useful to determine if the distance pointer is at a point where we can spawn a pattern
local function can_spawn()
    return DISTANCE_POINTER <= Level.walls.get_spawn_distance()
end

-- ## ADDITIONAL HELPER FUNCTIONS ## --

local function random_side()
    return math.random(0, Level.get_sides() - 1)
end

local function half_sides()
    local hs = Level.get_sides() / 2
    if (defaults.truncate_side) then
        return math.floor(hs)
    end
    return hs
end

local function side_distance_mult(sides)
    sides = sides or Level.get_sides()
    return (6 / sides)
end

-- A special helper function that advances the pointer by defaults.pattern_spacing, adjusted by the delay multiplier
local function end_pattern()
    advance_pointer(defaults.pattern_spacing * math.sqrt(Level.get_delay_mult()))
end

-- "side_travel_distance" is built for a hexagon shape by default. This function adjusts the value depending on how many sides the level currently has.
-- This is the closest you're going to get to a "perfect delay" function.
local function adaptive_travel_distance(travel_distance)
    travel_distance = travel_distance or defaults.side_travel_distance

    local sides = Level.get_sides()
    if (sides == 6) then
        return travel_distance
    end

    return travel_distance * side_distance_mult()
end

-- ## START ACTUAL PATTERNS ## --

-- A ring of walls, with an open gap the player must get to for survival
function Common_Barrage(side, thickness, gap_size)
    thickness = thickness or defaults.thickness
    gap_size = gap_size or defaults.gap_size

    for i = gap_size, Level.get_sides() - 1 do
        defaults.wall_func(side + i, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
    end
    advance_pointer(thickness)
end

-- A barrage, while going around all sides, alternates between spawning walls and leaving gaps
function Common_Alt_Barrage(side, thickness, barrage_length, gap_length)
    barrage_length = barrage_length or defaults.segment_length
    gap_length = gap_length or barrage_length
    thickness = thickness or defaults.thickness

    local i = 0
    local sides = Level.get_sides()
    while i < sides do
        for _ = 1, barrage_length do
            if i >= sides then
                break
            end
            defaults.wall_func(side + i, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
            i = i + 1
        end
        if i >= sides then
            break
        end
        i = i + gap_length
    end
    advance_pointer(thickness)
end

-- A barrage, but there's two gaps that are in the same half, making the gaps look split
function Common_Split_Barrage(side, thickness, gap_size)
    thickness = thickness or defaults.thickness
    gap_size = gap_size or defaults.gap_size

    local sides = Level.get_sides()
    for i = gap_size, gap_size * 2 - 1 do
        defaults.wall_func(side + i, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
    end
    for i = gap_size * 3, sides - 1 do
        defaults.wall_func(side + i, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
    end
    advance_pointer(thickness)
end

-- A special type of barrage with an additional gap on the opposing side
function Common_Vortex(side, thickness, gap_size)
    gap_size = gap_size or defaults.gap_size
    thickness = thickness or defaults.thickness

    local start_pos = gap_size
    local sides = Level.get_sides()
    local hs = half_sides()
    for i = 0, 1 do
        local seg_length = hs - gap_size
        -- This method has issues with odd sided shapes. Use i to fill in the extra missing side
        if (sides % 2 == 1) then
            seg_length = seg_length - i
        else
            seg_length = seg_length - 1
        end

        for j = 0, seg_length do
            defaults.wall_func(start_pos + side + j, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
        end
        start_pos = start_pos + (seg_length + 1) + gap_size
    end
    advance_pointer(thickness)
end

function Common_Spiral(side, direction, num_loops, thickness, seg_length)
    direction = direction or defaults.direction
    num_loops = num_loops or defaults.spiral_loops
    thickness = thickness or defaults.thickness * 2.5 -- The thickness for a spiral should be higher than a barrage's thickness
    seg_length = seg_length or defaults.segment_length

    local segs_per_loop = Level.get_sides() / seg_length
    for i = 0, num_loops * segs_per_loop do
        for j = 0, seg_length - 1 do
            defaults.wall_func(side + i * seg_length * direction + j * direction, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
        end
        advance_pointer(thickness * Level.get_delay_mult())
    end
end

function Common_Mirror_Spiral(side, direction, num_loops, thickness, seg_length)
    direction = direction or defaults.direction
    seg_length = seg_length or defaults.segment_length
    num_loops = num_loops or math.floor(defaults.spiral_loops / 2) -- Mirror spirals, because of the opposing wall, can appear twice as long as regular spirals
    thickness = thickness or defaults.thickness * 2.5

    local segs_per_loop = Level.get_sides() / seg_length
    local hs = half_sides()
    for i = 0, num_loops * segs_per_loop do
        for j = 0, seg_length - 1 do
            defaults.wall_func(side + i * seg_length * direction + j * direction, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
            defaults.wall_func(side + hs + i * seg_length * direction + j * direction, thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
        end
        advance_pointer(thickness * Level.get_delay_mult())
    end
end

function Common_Tunnel(side, direction, delay, reps, barrage_thickness, gap_size, tunnel_seg_length)
    direction = direction or defaults.direction
    reps = reps or defaults.tunnel_reps
    barrage_thickness = barrage_thickness or defaults.thickness
    gap_size = gap_size or defaults.gap_size
    tunnel_seg_length = tunnel_seg_length or defaults.segment_length

    local sides = Level.get_sides()
    delay = delay or adaptive_travel_distance() * (sides - tunnel_seg_length)
    delay = delay * Level.get_delay_mult()

    -- 1. Create the tunnel segment
    local tunnel_thickness = (barrage_thickness * 2 * reps) + delay * (2 * reps - 1)
    for i = 0, tunnel_seg_length - 1 do
        defaults.wall_func(side + i, tunnel_thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
    end

    local s, e
    -- 2. Create "barrages"
    for b = 1, 2 * reps do
        if direction > 0 then
            s = tunnel_seg_length + gap_size
            e = sides - 1
        else
            s = tunnel_seg_length
            e = sides - 1 - gap_size
        end

        for i = s, e do
            defaults.wall_func(side + i, barrage_thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
        end
        advance_pointer(barrage_thickness)
        direction = -direction
        if b < 2 * reps then
            advance_pointer(delay)
        end
    end
end

-- WARNING: Incompatible with shapes with less than 6 sides
function Common_Alt_Tunnel(side, delay, reps, barrage_thickness, gap_size, num_tunnels)
    delay = delay or adaptive_travel_distance() * (half_sides() - 1)
    reps = reps or defaults.tunnel_reps
    barrage_thickness = barrage_thickness or defaults.thickness
    gap_size = gap_size or defaults.gap_size
    num_tunnels = num_tunnels or defaults.tunnel_alt_amount

    local sides = Level.get_sides()
    local segment_length = sides / num_tunnels
    delay = delay * Level.get_delay_mult()

    -- 1. Create the tunnel segments
    local tunnel_thickness = (barrage_thickness * 2 * reps) + delay * (2 * reps - 1)
    for i = 0, num_tunnels - 1 do
        defaults.wall_func(side + i * segment_length, tunnel_thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
    end

    -- 2. Create the alternating "branches"
    local s, e
    for b = 1, 2 * reps do
        if b % 2 == 0 then
            s = 1 + gap_size
            e = segment_length - 1
        else
            s = 1
            e = segment_length - gap_size - 1
        end
        for i = 0, num_tunnels - 1 do
            for j = s, e do
                defaults.wall_func(side + i * segment_length + j, barrage_thickness, DISTANCE_POINTER, unpack(defaults.wall_args))
            end
        end
        advance_pointer(barrage_thickness)
        if b < 2 * reps then
            advance_pointer(delay)
        end
    end
end

-- Return our local functions as a module that can be customly named
return {
    defaults = defaults,

    set_pointer = set_pointer,
    advance_pointer = advance_pointer,
    reset_pointer = reset_pointer,
    update_pointer = update_pointer,
    can_spawn = can_spawn,

    random_side = random_side,
    half_sides = half_sides,
    side_distance_mult = side_distance_mult,
    adaptive_travel_distance = adaptive_travel_distance,
    end_pattern = end_pattern,
}