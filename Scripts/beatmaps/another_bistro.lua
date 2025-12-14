local beat = require("modules.music")

-- Define our metadata
Music.segments = {0.568, 36.586, 67.773}
Music.bpm = 100
Music.set_duration(174.055)
Music.switch("another_bistro")
Music.set_segment(1)

-- Define our sliders
beat.beat_slider("beat", 90, 30, 0.6, Easing.IN.QUADRATIC)
beat.beat_slider("bass", 0, 1, 0.4, Easing.IN.SINE)
beat.beat_slider("turntable", 0, 0, 1, Easing.IN_OUT.QUADRATIC)
beat.beat_slider("contrast", 0, 1, 1, Easing.LINEAR)

-- Define other useful constants where a slider doesn't feel appropriate
local consts = {
    rotation_dir = 1
}

local function drum()
    beat.fire("beat")
end

local function bass(time, intensity)
    intensity = intensity or 1
    coroutine.yield(time)
    beat.fire("bass")
end

local function reset_bass()
    beat.set_resting("bass", 0)
    beat.set_intensity("bass", 1)
    beat.set_dampening("bass", 0.4)
    beat.set_ease_method("bass", Easing.IN.SINE)
end

-- ## STEMS & TIMELINES ## --

-- The main beat of the track
local function drum_stem()
    beat.func_to_bpm(drum, Music.bpm, 0.6, 26)
    -- No drum here
    beat.func_to_bpm(drum, Music.bpm, 27, 37)
    -- Funny wind up
    beat.func_to_bpm(drum, Music.bpm, 39, 47)
    -- Disc turn
    beat.func_to_bpm(drum, Music.bpm, 48.6, 65)
    beat.func_to_bpm(drum, Music.bpm, 67.8, 84.5)
    beat.func_to_bpm(drum, Music.bpm, 87, 95)
    beat.func_to_bpm(drum, Music.bpm, 96.6, 99.8)
    coroutine.yield(101.4)
        drum()
    coroutine.yield(102)
        drum()
    beat.func_to_bpm(drum, Music.bpm, 103.8, 113)
    beat.func_to_bpm(drum, Music.bpm, 115.8, 132.5)
    -- The beat becomes a bit more complex here
    for i = 135, 142, 2.4 do
        coroutine.yield(i)
            drum()
        coroutine.yield(i + 0.6)
            drum()
        coroutine.yield(i + 1)
            drum()
        coroutine.yield(i + 1.5)
            drum()
        coroutine.yield(i + 1.8)
            drum()
    end
    coroutine.yield(14.2)
        drum()
    beat.func_to_bpm(drum, Music.bpm, 144.6, 171)
end

local bass_default_strength = 0.4
local function bass_loop_1(start_time, variant)
    bass(start_time, bass_default_strength)
    bass(start_time + 0.305721, bass_default_strength)
    bass(start_time + 0.487381, bass_default_strength)
    bass(start_time + 0.919378, bass_default_strength)
    bass(start_time + 1.340298, bass_default_strength)
    if variant == 2 then
        bass(start_time + 1.837441, bass_default_strength + 0.3)
        bass(start_time + 2.133585, bass_default_strength + 0.3)
    end
    bass(start_time + 2.436905, bass_default_strength)
    bass(start_time + 2.557683, bass_default_strength)
    bass(start_time + 2.711611, bass_default_strength)
    bass(start_time + 2.875548, bass_default_strength)
    bass(start_time + 3.340775, bass_default_strength)
    bass(start_time + 3.907909, bass_default_strength + 0.15)
    bass(start_time + 4.198123, bass_default_strength + 0.15)
    bass(start_time + 4.377567, bass_default_strength + 0.15)
    bass(start_time + 4.506059, bass_default_strength + 0.15)
    bass(start_time + 4.809564, bass_default_strength)
    if variant == 2 then
        bass(start_time + 5.12511, bass_default_strength)
    end
    bass(start_time + 5.275488, bass_default_strength)
    bass(start_time + 5.715178, bass_default_strength)
    bass(start_time + 5.990588, bass_default_strength)
    if variant == 1 then
        bass(start_time + 6.60422, bass_default_strength)
        bass(start_time + 6.90862, bass_default_strength)
        bass(start_time + 7.106722, bass_default_strength)
    else
        bass(start_time + 6.151904, bass_default_strength)
    end
    bass(start_time + 7.242011, bass_default_strength)
    bass(start_time + 7.531916, bass_default_strength)
    bass(start_time + 7.694029, bass_default_strength)
    bass(start_time + 8.120388, bass_default_strength)
    bass(start_time + 8.283111, bass_default_strength)
    bass(start_time + 8.710732, bass_default_strength)
    bass(start_time + 9.164842, bass_default_strength)
end

-- Similar to bass_loop_1, but with a different ending. This loop functions as a bridge
local function bass_loop_2(start_time, variant)
    bass(start_time + 0, bass_default_strength)
    bass(start_time + 0.328451, bass_default_strength)
    bass(start_time + 0.461716, bass_default_strength)
    bass(start_time + 0.900548, bass_default_strength)
    bass(start_time + 1.331303, bass_default_strength)
    bass(start_time + 2.435113, bass_default_strength)
    bass(start_time + 2.554917, bass_default_strength)
    bass(start_time + 2.711066, bass_default_strength)
    bass(start_time + 2.882022, bass_default_strength)
    bass(start_time + 3.335486, bass_default_strength)
    bass(start_time + 3.895408, bass_default_strength + 0.15)
    bass(start_time + 4.19073, bass_default_strength + 0.15)
    bass(start_time + 4.369382, bass_default_strength + 0.15)
    bass(start_time + 4.495167, bass_default_strength + 0.15)
    bass(start_time + 4.80325, bass_default_strength)
    bass(start_time + 5.269933, bass_default_strength)
    bass(start_time + 5.70927, bass_default_strength)
    bass(start_time + 5.988185, bass_default_strength)
    bass(start_time + 6.594451, bass_default_strength)
    bass(start_time + 6.900254, bass_default_strength)
    bass(start_time + 7.116813, bass_default_strength)
    bass(start_time + 7.248295, bass_default_strength)
    bass(start_time + 7.531883, bass_default_strength)
    bass(start_time + 7.68399, bass_default_strength)
    bass(start_time + 8.101639, bass_default_strength)
    bass(start_time + 8.271792, bass_default_strength)
    -- Variant 2 adds back the two notes that are at the end of bass_loop_1
    if variant == 2 then
        bass(start_time + 8.710732, bass_default_strength)
        bass(start_time + 9.164842, bass_default_strength)
    end
end

-- The "chorus" bass loop
local function bass_loop_3(start_time, variant)
    reset_bass()
    bass(start_time, bass_default_strength)
    bass(start_time + 0.297488, bass_default_strength)
    bass(start_time + 0.865306, bass_default_strength)
    bass(start_time + 1.046761, bass_default_strength)
    coroutine.yield(start_time + 1.501489)
        beat.set_ease_method("bass", Easing.LINEAR)
        beat.sustain("bass", 0.2, 0.3, 0.3)
    coroutine.yield(start_time + 1.793922)
        beat.sustain("bass", 0.5, 0.6, 0.3)
    coroutine.yield(start_time + 2.092941)
        beat.sustain("bass", 0.8, 0.9, 0.325)
    coroutine.yield(start_time + 2.416989)
        reset_bass()
        bass(start_time + 2.416989, bass_default_strength)
    bass(start_time + 2.700201, bass_default_strength)
    bass(start_time + 3.266181, bass_default_strength)
    bass(start_time + 3.459248, bass_default_strength)
    bass(start_time + 3.876812, bass_default_strength)
    bass(start_time + 4.178475, bass_default_strength)
    bass(start_time + 4.471519, bass_default_strength)
    bass(start_time + 4.801911, bass_default_strength)
    bass(start_time + 5.063352, bass_default_strength)
    bass(start_time + 5.666677, bass_default_strength)
    bass(start_time + 5.948229, bass_default_strength)
    bass(start_time + 6.451, bass_default_strength)
    bass(start_time + 6.881946, bass_default_strength)
    coroutine.yield(start_time + 7.169244)
        beat.sustain("bass", 0.8, 0, 1.22)
    if variant == 1 then
        coroutine.yield(start_time + 8.38164)
            beat.sustain("bass", bass_default_strength + 0.2, bass_default_strength, 0.6)
        coroutine.yield(start_time + 8.979219)
            beat.sustain("bass", bass_default_strength + 0.4, bass_default_strength, 0.33)
        coroutine.yield(start_time + 9.306739)
            beat.sustain("bass", bass_default_strength + 0.4, bass_default_strength, 0.271)
    end
end

-- First outro bass loop
local function bass_loop_4(start_time, variant)
    bass(start_time + 0, bass_default_strength)
    bass(start_time + 0.60728, bass_default_strength)
    bass(start_time + 0.920753, bass_default_strength)
    bass(start_time + 1.223815, bass_default_strength)
    bass(start_time + 1.509526, bass_default_strength)
    bass(start_time + 1.819529, bass_default_strength)
    bass(start_time + 2.116807, bass_default_strength)
    bass(start_time + 2.329645, bass_default_strength)
    coroutine.yield(start_time + 2.426809)
        beat.sustain("bass", bass_default_strength + 0.2, 0, 0.314)
    coroutine.yield(start_time + 2.740282)
        reset_bass()
    bass(start_time + 2.740282, bass_default_strength)
    bass(start_time + 3.336919, bass_default_strength)
    bass(start_time + 3.586037, bass_default_strength)
    if (variant == 1) then
        coroutine.yield(start_time + 3.941031)
            beat.sustain("bass", bass_default_strength, 0, 0.625)
        coroutine.yield(start_time + 4.563827)
            reset_bass()
    else
        -- Variant 2's last note is a strum instead of a sustain
        bass(start_time + 3.941031, bass_default_strength)
    end
end

-- Second outro bass loop. This one has more sustains and sliding notes, so beat_towards makes an appearance to capture this.
local function bass_loop_5(start_time)
    coroutine.yield(start_time)
        beat.set_resting("bass", beat.get_active("bass"))
        beat.beat_towards("bass", 0.75, 0.36)
    coroutine.yield(start_time + 0.357162)
        beat.beat_towards("bass", 0.6, 0.3)
    coroutine.yield(start_time + 0.654315)
        beat.beat_towards("bass", 0.5, 0.27)
    coroutine.yield(start_time + 0.922477)
        beat.set_active("bass", 0.6)
        beat.set_dampening("bass", 0.3)
        beat.fire("bass")
    coroutine.yield(start_time + 1.225114)
        beat.sustain("bass", 0.2, 0, 0.5)
    coroutine.yield(start_time + 1.820029)
        beat.set_active("bass", 0.7)
        beat.beat_towards("bass", 0.6, 0.3)
    coroutine.yield(start_time + 2.142917)
        beat.beat_towards("bass", 0.5)
    coroutine.yield(start_time + 2.422992)
        beat.beat_towards("bass", 0.4)
    coroutine.yield(start_time + 2.733393)
        beat.beat_towards("bass", 0)
    coroutine.yield(start_time + 3.322085)
        beat.set_active("bass", 0.5)
        beat.beat_towards("bass", 0.4)
    coroutine.yield(start_time + 3.611079)
        beat.beat_towards("bass", 0)
    coroutine.yield(start_time + 4.248936)
        reset_bass()
    bass(start_time + 4.248936, bass_default_strength)
    bass(start_time + 4.557533, bass_default_strength)
end

-- The bass stem of the track, which will affect rotation
local function bass_stem()
    bass_loop_1(0, 1)
    bass_loop_1(10.233, 1)
    bass_loop_1(19.818, 2)
    bass_loop_1(29.413, 3)
    bass_loop_2(39.038, 1)
    for i = 0, 3 do
        bass_loop_3(48.660 + i * 9.578, 1)
    end
    coroutine.yield(87.043)
        reset_bass()
    bass_loop_2(87.043, 1)
    bass_loop_2(96.572, 2)
    bass_loop_2(106.206, 1)
    for i = 0, 1 do
        bass_loop_3(115.847 + i * 9.578, 1)
    end
    -- Variant 2 is a distorted chorus missing the last 3 notes
    bass_loop_3(135.058, 2)
    bass_loop_4(144.620, 1)
    bass_loop_5(149.423)
    bass_loop_4(154.212, 2)
    bass_loop_4(159.012, 1)
    bass_loop_4(163.823, 1)
    bass_loop_5(168.611)
    bass(173.410, bass_default_strength)
end

-- This is a timeline that switches the rotation each bar/loop
local function switch_rot()
    local timings = {10.233, 19.818, 29.413, 39.038, 48.66, 58.238, 67.816, 77.394, 87.043, 96.572, 106.206, 115.847, 125.425, 135.058, 144.620, 154.212, 163.823}
    for i = 1, #timings do
        coroutine.yield(timings[i])
            consts.rotation_dir = consts.rotation_dir * -1
    end
end

-- This timeline controls the rotation of the background.
-- I think of setting background rotation like how a DJ manually turns a disc on a turntable
local function disk_jockey()
    -- Funny spin
    coroutine.yield(37.567)
        beat.beat_towards("turntable", 720, 2.8)
        beat.set_ease_method("contrast", Easing.OUT.QUADRATIC)
        beat.beat_towards("contrast", 1, 1.47)
    coroutine.yield(39.038)
        beat.set_ease_method("contrast", Easing.IN.QUADRATIC)
        beat.beat_towards("contrast", 0, 1.33)
    -- This is an actual record scratching that a DJ would make
    coroutine.yield(47.415)
        beat.set_dampening("contrast", 0.3)
        beat.set_ease_method("turntable", Easing.IN.QUADRATIC)
        beat.beat_towards("turntable", 660, 0.136)
        beat.fire("contrast")
    coroutine.yield(47.551)
        beat.beat_towards("turntable", 720, 0.15)
    coroutine.yield(48.025)
        beat.beat_towards("turntable", 660, 0.136)
        beat.fire("contrast")
    coroutine.yield(48.159)
        beat.beat_towards("turntable", 720, 0.15)
    coroutine.yield(48.31)
        beat.set_ease_method("turntable", Easing.IN_OUT.QUADRATIC)
    -- Another funny spin
    coroutine.yield(123.259)
        beat.beat_towards("turntable", 0, 2.8)
        beat.set_ease_method("contrast", Easing.OUT.QUADRATIC)
        beat.beat_towards("contrast", 1, 1.47)
    coroutine.yield(124.729)
        beat.set_ease_method("contrast", Easing.IN.QUADRATIC)
        beat.beat_towards("contrast", 0, 1.33)
    -- Another disc turn
    coroutine.yield(143.419)
        beat.set_dampening("contrast", 0.3)
        beat.set_ease_method("turntable", Easing.IN.QUADRATIC)
        beat.beat_towards("turntable", 60, 0.136)
        beat.fire("contrast")
    coroutine.yield(143.555)
        beat.beat_towards("turntable", 0, 0.15)
    coroutine.yield(144.024)
        beat.beat_towards("turntable", 60, 0.136)
        beat.fire("contrast")
    coroutine.yield(144.16)
        beat.beat_towards("turntable", 720, 0.15)
    coroutine.yield(144.32)
        beat.set_ease_method("turntable", Easing.IN_OUT.QUADRATIC)
    coroutine.yield(145)
        beat.set_resting("turntable", 0)
        beat.rest("turntable")
end

-- Create timelines
Music.create_timeline(drum_stem)
Music.create_timeline(bass_stem)
Music.create_timeline(switch_rot)
Music.create_timeline(disk_jockey)
return {
    dict = beat.dict,
    consts = consts,
    drum_stem = drum_stem,
    bass_stem = bass_stem,

    switch_rot = switch_rot,
    disk_jockey = disk_jockey
}