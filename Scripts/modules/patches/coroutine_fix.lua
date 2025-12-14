---@diagnostic disable: duplicate-set-field
--[[
	Written by Baumm, patched by APEIRO.
	
	This script incorporates a workaround to a serious issue in Open Hexagon's Lua wrapper, where 
	engine functions (in which the wrapper defines them as "userdata") will not work properly when
	they are called within a coroutine. 

	This is accomplished by overwriting all engine functions to yield in a coroutine.
]]

-- checks if callable userdata returns itself when called in coroutine
-- only works if function returns at least 1 value
-- (This is because on the c side the function returns the number of output values
--  but for some reason the lua wrapper doesn't push them on the stack when in a coroutine
--  (I think that's what's happening) which is why you get the same userdata back again)
local function is_broken(udata)
    local meta = getmetatable(udata)
    return meta and meta.__call and coroutine.wrap(meta.__call)(udata) == udata
end

-- check if a userdata's metatable has a _typeid property,
-- which is set by the game's lua wrapper to a lightuserdata
local function is_game_function(udata)
    local meta = getmetatable(udata)
    return meta and type(meta._typeid) == "userdata"
end

-- only fix if broken
if is_broken(u_inMenu) then
    local call = {} -- table memory adress is always unique

    -- overwrite all game functions to yield if in a coroutine
    for k, v in pairs(_G) do
        if type(v) == "userdata" and is_game_function(v) then
            _G[k] = function(...)
                if coroutine.running() then
                    return coroutine.yield(call, _G[k], ...)
                else
                    return v(...)
                end
            end
        end
    end

    -- overwrite resume to not return on game function calls, but instead call and continue again
    -- (works with nested coroutines as well as the game functions are still overwritten)
    local old_resume = coroutine.resume
    coroutine.resume = function(co, ...)
        local ret = { old_resume(co, ...) }
        while ret[2] == call do
            ret = { old_resume(co, ret[3](select(4, unpack(ret)))) }
        end
        return unpack(ret)
    end
end