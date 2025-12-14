local timelines = require("modules.timelines.core")

local function basic_timelines()
    local function a()
        coroutine.yield(5)
        print("Test 1 from timeline a")
        coroutine.yield(15)
        print("Test 2 from timeline a")
    end

    local function b()
        coroutine.yield(10)
        print("Test 1 from timeline b")
        coroutine.yield(20)
        print("Test 2 from timeline b")
    end

    timelines.add(a)
    timelines.add(b)
    -- Run the timelines by the update function in a level script
end

local function custom_timers()
    local function c()
        coroutine.yield(5)
        print("Test 1 from timeline c")
        coroutine.yield(15)
        print("Test 2 from timeline c")
    end

    local function d()
        coroutine.yield(10)
        print("Test 1 from timeline d")
        coroutine.yield(20)
        print("Test 2 from timeline d")
    end

    timelines.add(c, 3)
    timelines.add(d, 7)
    -- Run the timelines by the update function in a level script
end

return {basic_timelines, custom_timers}