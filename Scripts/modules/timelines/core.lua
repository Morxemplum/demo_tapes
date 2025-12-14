require("modules.patches.coroutine_fix")

--[[
    This file establishes the foundations for being able to create custom timelines in Lua using
    coroutines. While Open Hexagon has built in timelines for level events and has the custom 
    timeline system, this module has the following advantages:

    * Better error handling: 
        The timeline evaluation functions from the engine don't take kindly to errors in the 
        stringified Lua code, crashing your game if one does occur. This module will rightfully 
        error instead.

    * Permits local scopes: 
        Since the engine has to compile a string to Lua code, it only has access to global 
        variables (_G). With more demanding timelines, this can pollute _G with a ton of variables
        and can impact memory, performance, and productivity. This module runs any Lua function you
        wish, which can utilize non-global variables outside the function.

    * Timer control: 
        Custom timelines from the engine do not allow you to change the internal timer used to 
        progress the timeline. This module allows you to do so easily.
]]

-- The coroutines themselves
local threads = {}
-- The time values associated with the thread.
local timers = {}
-- For looping timelines, these are the timestamps in which the timeline ends and will automatically restart
local loops = {}
-- In case you want to progress the timeline at a non-standard speed, you'll find it here
local speeds = {}
-- Time values received from yield that must be reached before continuing the timeline
local pending = {}

-- ## TIMELINE MANAGEMENT FUNCTIONS ## --

-- Given a lua function and an optional starting time, create a coroutine that acts as a timeline.
-- If a start time is not given, the timeline will be evaluated with the level's timer.
local function create(lua_func, start_time)
    local thread = coroutine.create(lua_func)
    threads[lua_func] = thread
    if (start_time) then
        timers[lua_func] = start_time
    end
end

-- Given a lua function, starting time, and ending time, creates a looping timeline.
-- When the timer for the timeline reaches the ending timeline, it will automatically restart
local function create_loop(lua_func, start_time, end_time)
    local thread = coroutine.create(lua_func)
    threads[lua_func] = thread
    timers[lua_func] = start_time
    if (end_time <= 0) then
        error("Loop time can not be <= 0 ("..end_time..")")
        return
    end
    loops[lua_func] = end_time
end

-- Remove the timeline associated with the lua function
local function remove(lua_func)
    if threads[lua_func] then
        -- If there is a pending wait, remove it
        if pending[threads[lua_func]] then
            pending[threads[lua_func]] = nil
        end
        threads[lua_func] = nil
        -- If there is a timer, remove it
        if timers[lua_func] then
            timers[lua_func] = nil
        end
        -- If there is a loop, remove it
        if loops[lua_func] then
            loops[lua_func] = nil
        end
        -- If there is a speed, remove it
        if speeds[lua_func] then
            speeds[lua_func] = nil
        end
    end
end

-- Restart the timeline for the given lua function at time 0
local function restart(lua_func)
    local thread = coroutine.create(lua_func)
    threads[lua_func] = thread
    timers[lua_func] = 0
end

-- Restart all running timelines that have custom timers
local function reload()
    for func in pairs(threads) do
        if timers[func] then
            restart(func)
        end
    end
end

-- Change the loop time for a looping timeline
local function change_loop_time(lua_func, end_time)
    if (loops[lua_func]) then
        if (end_time <= 0) then
            error("Loop time can not be <= 0 ("..end_time..")")
            return
        end
        loops[lua_func] = end_time
        if (timers[lua_func] >= end_time) then
            restart(lua_func)
        end
    else
        error("Can't add loop time "..end_time.." to non-looping timeline!")
    end
end

-- Change the speed that we progress through a timeline
local function change_speed(lua_func, speed)
    if (timers[lua_func]) then
        if (speed < 0) then
            error("Can't progress a timeline backwards ("..speed.." < 0)")
        end
        speeds[lua_func] = speed
    else
        error("Can't change the speed of a timeline to "..speed.." using the level timer.")
    end
end

-- Change the time that is currently on a timeline.
-- If you set the time to a value less than the current time on the timeline, it will restart to properly go back.
-- If you set the time to a value greater than a loop time, it will restart.
local function change_timer(lua_func, time)
    if timers[lua_func] and timers[lua_func] > time then
        restart(lua_func)
    end
    timers[lua_func] = time
    if loops[lua_func] and loops[lua_func] <= time then
        restart(lua_func)
    end
end

-- Update our timers, and resume any timelines if their timer passes the yield
local function update(delta_time)
    for func, co in pairs(threads) do
        if coroutine.status(co) == "suspended" then
            local timer = timers[func] or l_getLevelTime()
            while (pending[co] or 0) <= timer do
                pending[co] = nil
                local ok, wait_time = coroutine.resume(co)
                if not ok then
                    error("Error in timeline: "..wait_time)
                else
                    if (loops[func] and wait_time and wait_time >= loops[func]) then
                        error("Looping timeline is yielding a time past the loop time ("..wait_time.." >= "..loops[func]..")")
                    end
                    pending[co] = wait_time
                end
                if coroutine.status(co) == "dead" then
                    break
                end
            end
        -- Completed non-looping timelines should be culled.
        elseif not loops[func] and coroutine.status(co) == "dead" then
            remove(func)
        end
    end
    for func, time in pairs(timers) do
        local speed = speeds[func] or 1
        timers[func] = time + delta_time * speed / 60
        if (loops[func] and timers[func] >= loops[func]) then
            restart(func)
        end
    end
end

return {
    create = create,
    create_loop = create_loop,
    remove = remove,
    restart = restart,
    reload = reload,
    update = update,

    change_loop_time = change_loop_time,
    change_speed = change_speed,
    change_timer = change_timer
}