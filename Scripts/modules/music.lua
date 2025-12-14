--[[
    This file takes the music functionality that is present in Open Hexagon and adapts it to be a
    lot easier to use in Lua. In addition, it also implements its own custom interfacing for 
    timelines, which is needed for beatmaps to work.

    This script also establishes the "beat dictionary" system, a crucial component needed to 
    construct and operate beatmaps.
]]

local timelines = require("modules.timelines.core")

-- ## MUSIC FUNCTIONS ## --

-- Private music table
local _music = {
    time = 0,
    duration = 0,
    playing = true,
    sync_difficulty = true,
    pitch = 1,
    id = "",
    PAUSED_ID = "silence", -- Put an id to a file that has no audio to give the impression the music is paused
    timelines = {},
}
-- Public music table
Music = {
    bpm = 0,
    segments = {},
}

function Music.play()
    if (not _music.playing) then
        a_setMusicSeconds(_music.id, _music.time)
        for i = 1, #_music.timelines do
            timelines.change_speed(_music.timelines[i], _music.pitch)
        end
    end
    _music.playing = true
end

function Music.pause()
    if (_music.playing) then
        a_setMusicSeconds(_music.PAUSED_ID, 0)
        _music.playing = false
        for i = 1, #_music.timelines do
            timelines.change_speed(_music.timelines[i], 0)
        end
    end
end

function Music.stop()
    Music.pause()
    _music.time = 0
    for i = 1, #_music.timelines do
        timelines.restart(_music.timelines[i])
    end
end

function Music.is_playing()
    return _music.playing
end

function Music.switch(new_id)
    if (Music.is_playing()) then
        Music.stop()
    end
    _music.id = new_id
    if (#_music.timelines > 0) then
        for i = 1, #_music.timelines do
            timelines.remove(_music.timelines[i])
        end
        _music.timelines = {}
    end
end

function Music.get_pitch()
    return _music.pitch
end

function Music.set_pitch(pitch)
    _music.pitch = pitch
    a_setMusicPitch(pitch)
    for i = 1, #_music.timelines do
        timelines.change_speed(_music.timelines[i], pitch)
    end
end

function Music.get_seconds()
    return _music.time
end

function Music.set_seconds(seconds)
    _music.time = seconds
    if (_music.playing) then
        a_setMusicSeconds(_music.id, seconds)
    end
    for i = 1, #_music.timelines do
        timelines.change_timer(_music.timelines[i], seconds)
    end
end

function Music.set_segment(segment)
    _music.time = Music.segments[segment]
    if (_music.playing) then
        a_setMusicSeconds(_music.id, Music.segments[segment])
    end
    for i = 1, #_music.timelines do
        timelines.change_timer(_music.timelines[i], Music.segments[segment])
    end
end

function Music.sync_to_difficulty(toggle)
    if toggle and (_music.sync_difficulty ~= toggle) then
        Music.set_pitch(_music.pitch * (u_getDifficultyMult() ^ 0.12))
    elseif (_music.sync_difficulty ~= toggle) then
        Music.set_pitch(_music.pitch / (u_getDifficultyMult() ^ 0.12))
    end
    _music.sync_difficulty = toggle
    a_syncMusicToDM(toggle)
end

function Music.get_duration()
    return _music.duration
end

function Music.set_duration(duration)
    _music.duration = duration
    for func in pairs(_music.timelines) do
        timelines.change_loop_time(func, duration)
    end
end

function Music.update(delta_time)
    if (_music.playing) then
        _music.time = _music.time + (delta_time / 60) * _music.pitch
    end
end

function Music.create_timeline(lua_func)
    timelines.create_loop(lua_func, _music.time, _music.duration)
    _music.timelines[#_music.timelines+1] = lua_func
    if (_music.playing) then
        timelines.change_speed(lua_func, _music.pitch)
    else
        timelines.change_speed(lua_func, 0)
    end
end

-- ## MUSIC TIMELINE STUFF ## --

-- A dictionary that stores strings to numbers, where the values are interpolated based on "sliders".
-- This dictionary is commonly read to sync attributes, incorporating rhythm to those attributes.
local beat_dict = {}

-- The resting attribute is the default value it'll be when not activated
local slider_resting = {}
-- The active attribute is the value it'll be when activated
local slider_active = {}
-- The transition attribute is a value 0-1 to indicate where the value is at between resting and active
local slider_transition = {}
-- The speed attributes controls how fast the transition attribute changes
local slider_speed = {}
-- The ease_method attribute controls how the value transitions from active to resting
local slider_ease_method = {}

-- Enum regarding different easing methods
Easing = {
    LINEAR = function (x) return x end,
    IN = {
        QUADRATIC = function (x) return x * x end,
        CUBIC = function (x) return x ^ 3 end,
        EXPONENTIAL = function (x) return x == 0 and 0 or 2 ^ (10 * x - 10) end,
        CIRCLE = function (x) return 1 - math.sqrt(1 - x * x) end,
        SINE = function (x) return 1 - math.cos(x * math.pi / 2) end
    },
    IN_OUT = {
        QUADRATIC = function (x) return x < 0.5 and (2 * x ^ 2) or (1 - (-2 * x + 2) ^ 2 / 2) end,
        CUBIC = function (x) return x < 0.5 and (4 * x ^ 3) or (1 - (-2 * x + 2) ^ 3 / 2) end,
        EXPONENTIAL = function (x) return x < 0.5 and (x == 0 and 0 or 2 ^ (20 * x - 10) / 2) or (x == 1 and 1 or (2 - 2 ^ (-20 * x + 10)) / 2) end,
        CIRCLE = function (x) return x < 1 and (1 - math.sqrt(1 - x * x)) / 2 or (math.sqrt(1 - (2 - x) ^ 2) + 1) / 2 end,
        SINE = function (x) return (1 - math.cos(math.pi * x)) / 2 end
    },
    OUT = {
        QUADRATIC = function (x) return math.sqrt(x) end,
        CUBIC = function (x) return x ^ (1/3) end,
        EXPONENTIAL = function (x) return x == 1 and 1 or -2 ^ (-10 * x) + 1 end, -- TODO
        CIRCLE = function (x) return math.sqrt(1 - (x - 1) ^ 2) end,
        SINE = function (x) return math.sin(x * math.pi / 2) end -- TODO
    }
}

-- Create a new slider to the beat dictionary
local function value_slider(name, resting, active, speed, ease_method)
    speed = speed or 1
    ease_method = ease_method or Easing.LINEAR

    if speed <= 0 then
        error("Cannot have a negative/zero speed for a slider: "..speed.." <= 0")
    end

    beat_dict[name] = resting
    slider_resting[name] = resting
    slider_active[name] = active
    slider_transition[name] = 0
    slider_speed[name] = speed
    slider_ease_method[name] = ease_method
end

-- Alias of "value_slider" where parameter names are more music focused.
-- Intensity (active) is relative to value (resting) instead of absolute.
-- Dampening is inverse of speed.
local function beat_slider(name, value, intensity, dampening, ease_method)
    dampening = dampening or 1
    ease_method = ease_method or Easing.LINEAR
    value_slider(name, value, value + intensity, 1 / dampening, ease_method)
end

-- Remove a slider from the dictionary
local function remove_slider(name)
    beat_dict[name] = nil
    slider_resting[name] = nil
    slider_active[name] = nil
    slider_transition[name] = nil
    slider_speed[name] = nil
    slider_ease_method[name] = nil
end

local function get_resting(name)
    return slider_resting[name]
end

-- Set the resting value for a slider
local function set_resting(name, value)
    slider_resting[name] = value
end

local function get_active(name)
    return slider_active[name]
end

-- Set the active value for a slider
local function set_active(name, value)
    slider_active[name] = value
end

local function get_intensity(name)
    return slider_active[name] - slider_resting[name]
end

-- Set the "intensity" for a slider (which is relative to the resting value)
local function set_intensity(name, value)
    slider_active[name] = slider_resting[name] + value
end

local function get_speed(name)
    return slider_speed[name]
end

-- Set the speed of a slider
local function set_speed(name, value)
    slider_speed[name] = value
end

-- Set the "dampening" of a slider (which is inverse to speed)
local function set_dampening(name, value)
    slider_speed[name] = 1 / value
end

-- Set the easing method for a slider
local function set_ease_method(name, func)
    slider_ease_method[name] = func
end

-- Force the slider to rest
local function rest(name)
    slider_transition[name] = 0
end

-- Set the slider to the active value and start the transition back
-- The optional value argument is how far you want to set the slider to the active value
local function beat(name, value)
    value = value or 1
    slider_transition[name] = math.min(value, 1)
end

-- Makes the resting value the active value, and replaces the resting value with a new value.
-- Then, the slider is set to active and starts transitioning to the new value.
-- Optionally, you can specifically the dampening/duration for the beat towards.
local function beat_towards(name, value, dampening)
    set_active(name, slider_resting[name])
    set_resting(name, value)
    if dampening then
        set_dampening(name, dampening)
    end
    slider_transition[name] = 1
end

-- A special type of beat where you go from active to resting in a certain duration.
-- This is named after sustains, which you can often come across in a song.
-- Be aware this function permanently changes slider attributes and must be reset.
local function sustain(name, active, resting, duration)
    set_active(name, active)
    set_resting(name, resting)
    set_dampening(name, duration)
    slider_transition[name] = 1
end

-- Linear interpolation function. Meant to be a helper function for update.
local function lerp(initial, final, i)
    return (1 - i) * initial + i * final
end

local function update(delta_time)
    for name in pairs(beat_dict) do
        local trans = slider_transition[name]
        if trans <= 0 then
            slider_transition[name] = 0
            goto sliders_continue
        end
        trans = trans - (delta_time / 60) * slider_speed[name]
        trans = math.max(trans, 0)
        slider_transition[name] = trans
        local t = slider_ease_method[name](trans)
        beat_dict[name] = lerp(slider_resting[name], slider_active[name], t)
        ::sliders_continue::
    end
end

-- Given a slider name, a BPM, and a start and ending timestamp, sets the slider at a
-- constant rate to where it matches the BPM.
-- This is intended to be used within a timeline coroutine.
local function beat_to_bpm(name, bpm, start_time, end_time)
    local inc = 60 / bpm
    for i = start_time, end_time, inc do
        coroutine.yield(i)
        beat(name)
    end
end

-- A variant of beat_to_bpm where a lua function is called instead of setting a slider directly.
-- This is intended to be used within a timeline coroutine.
local function func_to_bpm(lua_func, bpm, start_time, end_time)
    local inc = 60 / bpm
    for i = start_time, end_time, inc do
        coroutine.yield(i)
        lua_func()
    end
end

return {
    dict = beat_dict,

    value_slider = value_slider,
    beat_slider = beat_slider,
    remove_slider = remove_slider,

    get_resting = get_resting,
    get_active = get_active,
    get_intensity = get_intensity,
    get_speed = get_speed,

    set_resting = set_resting,
    set_active = set_active,
    set_intensity = set_intensity,
    set_speed = set_speed,
    set_dampening = set_dampening,
    set_ease_method = set_ease_method,

    rest = rest,
    beat = beat,
    beat_towards = beat_towards,
    sustain = sustain,

    update = update,

    beat_to_bpm = beat_to_bpm,
    func_to_bpm = func_to_bpm,
    -- Aliases
    invoke = beat,
    fire = beat,
    transition = beat_towards,
    reset = rest,
}