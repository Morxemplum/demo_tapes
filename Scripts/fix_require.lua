--[[
    This script fixes require for Open Hexagon 2 so you can easily use it instead of u_execScript 
    and u_execDependencyScript.

    This is done by:
    1.  Reimplementing searchpath, as the engine nukes this function
    2.  Reimplementing custom loaders for package.loaders, as the engine nukes the default loaders
    3.  Using PACK_FOLDER_NAME and PACK_STEAM_ID below, identifies which pack is yours so a path is
        automatically created to the "Scripts" folder
        a.  This makes it so using require on scripts from your pack doesn't need the full pack 
            name.
    4.  Implementing a RequireDependency function to specifically handle the cases of dependencies
        by sandboxing them
    5.  Overrides the timeline evaluation functions to work properly with sandboxing and add error
        handling at load time

    Usage instructions:
    -   Fill out the first few constants with the appropriate metadata
    -   You should only be executing this in a level script. If you're writing a library or module,
        do NOT execute this in any module at any point. Calling this script redundantly will lead 
        to bugs.
    -   This script should be the very first thing to run (i.e. Execute this before all other
        scripts/dependencies and your level functions)
    -   Update your JSON metadata with this script accordingly. This script checks for hidden
        dependencies (dependencies you don't list in your pack.json).
    -   DO NOT FORGET TO FILL "PACK_STEAM_ID" BEFORE PUBLISHING YOUR PACK! Otherwise your pack will
        be broken upon downloading from the Workshop.
]]

-- Put the folder name for your pack here
local PACK_FOLDER_NAME = "demo_tapes"
-- If you have published your pack on steam, put your Steam ID here so require will work when installed from the workshop
local PACK_STEAM_ID = 3624137877
-- Put in Steam IDs for your dependencies.
-- If you have them locally, put the string for your dependency's folder name
local DEPENDENCY_IDS = {
    2978667875, -- Pseudogame
    "base", -- base
}

--- ## END OF CONFIG ## ---

local function split(input_string, delimiter)
    local result = {}
    for match in string.gmatch(input_string, "([^"..delimiter.."]+)") do
        table.insert(result, match)
    end
    return result
end

local function contains(table, element)
    for _, v in pairs(table) do
        if (v == element) then
            return true
        end
    end
    return false
end

-- Should be the paths for both local and workshop packs
local pack_search_paths = {"./Packs/?", "../../workshop/content/1358090/?"}

-- Split package.path into individual table elements for easier editing
_PACKAGE_PATH = split(package.path, ";")

--- ## REIMPLEMENT THE LOADERS ## ---

local my_loaders = {}
local err_table = {}
-- Make sure the directory separator is OS-agnostic
local DIR_SEP = package.config:sub(1, 1)

-- Windows will error when you try to io.open a directory. So instead, try and open the pack.json file instead for directory validation.
local IS_WINDOWS = (DIR_SEP == "\\")
local pack_search_paths_windows = {"./Packs/?/pack.json", "../../workshop/content/1358090/?/pack.json"}

-- Reimplement searchpath, as the engine nukes this function.
if searchpath == nil then
    function searchpath(name, path, windows_dir)
        windows_dir = windows_dir or false
        -- Workshop IDs will be passed in as a direct number type, breaking the function. We need to cast it to a string.
        if type(name) == "number" then
            name = tostring(name)
        end
        -- Clear our err_table, if any error messages exist
        for k in pairs(err_table) do
            err_table[k] = nil
        end
        local fname = (name:gsub("%.", DIR_SEP))
        -- Iterate over each template separated by ';'
        for template in string.gmatch(path, "[^;]+") do
            -- Replace ? with the module name
            local f_name = template:gsub("%?", fname)
            local f = io.open(f_name, "r")
            if f then
                f:close()
                if (windows_dir) then
                    -- Strip "/pack.json", 10 characters in length
                    return f_name:sub(1, -11)
                else
                    return f_name
                end
            else
                err_table[#err_table+1] = "\n\tno file '" .. f_name .. "'"
            end
        end
        return nil, table.concat(err_table)
    end
end

-- 1. Preload searcher
my_loaders[1] = function(name)
    if package.preload[name] then
        return package.preload[name]
    else
        return "\n\tno field package.preload['" .. name .. "']"
    end
end

-- 2. Lua file searcher
my_loaders[2] = function(name)
    local fname, err = searchpath(name, package.path)
    if not fname then
        return "\n\t" .. err
    end
    local loader, loaderr = loadfile(fname)
    if not loader then
        return "\n\tError loading " .. fname .. ": " .. loaderr
    end
    return loader, fname
end

package.loaders = my_loaders

local function pack_exists(name)
    print("CHECK PACK EXISTS "..name)
    local path
    if (IS_WINDOWS) then
        path = searchpath(name, table.concat(pack_search_paths_windows, ";"), true)
    else
        path = searchpath(name, table.concat(pack_search_paths, ";"))
    end
    return path ~= nil
end

-- A lookup table that allows us to easily get file paths based on disambiguator and pack name
local dependency_lut = {}
-- The dependencies as mentioned in pack.json
local metadata_deps = {}

-- Check to make sure that the dependency is not a "hidden dependency".
-- A hidden dependency is a dependency in DEPENDENCY_IDS that's not present in pack.json
local function is_hidden_dependency(disambiguator, name)
    local conjugate = disambiguator..", "..name
    for i = 1, #metadata_deps do
        if metadata_deps[i] == conjugate then
            return false
        end
    end
    return true
end

-- Based on your DEPENDENCY_IDS, build our lookup table
local function generate_dependency_lut()
    for i = 1, #DEPENDENCY_IDS do
        local dependency = tostring(DEPENDENCY_IDS[i])
        if not pack_exists(dependency) then
            error("Couldn't find dependency: "..dependency)
        end

        local dep_path
        if (IS_WINDOWS) then
            dep_path = searchpath(dependency, table.concat(pack_search_paths_windows, ";"), true)
        else
            dep_path = searchpath(dependency, table.concat(pack_search_paths, ";"))
        end
        local pack_meta = io.open(dep_path..DIR_SEP.."pack.json", "r")
        local disambiguator, name
        if not pack_meta then
            error("Couldn't find pack.json for dependency: "..dependency)
        end

        local lines = ""
        for line in pack_meta:lines() do
            lines = lines..line.."\n"
        end
        -- With regex, find our disambiguator and name of the dependency
        disambiguator = lines:match([["disambiguator"%s*:%s*"(.-)"%s*,]])
        name = lines:match([["name"%s*:%s*"(.-)"%s*,]])
        -- Check to make sure we don't have a hidden dependency
        if is_hidden_dependency(disambiguator, name) then
            error("("..disambiguator..", "..name..") is a hidden dependency. Ensure you specify it in your pack.json")
        end
        -- The period is the way for require to separate directories
        if dep_path and (dep_path:find("^./Packs")) then
            dependency_lut[disambiguator.."_"..name] = "./Packs/"..dependency.."/Scripts"
        else
            dependency_lut[disambiguator.."_"..name] = string.sub(pack_search_paths[2], 1, #pack_search_paths[2] - 1)..dependency.."/Scripts"
        end
    end
end

-- When calling this script at the very beginning of a level, let's only copy the bare basics of _G
_G_ESSENTIALS = {}
for k, v in pairs(_G) do
    if k ~= "_G" and k ~= "_G_ESSENTIALS" and k ~= "_PACKAGE_PATH" then
        _G_ESSENTIALS[k] = v
    end
end

-- To avoid having to repeatedly run the same code, we will cache Lua chunks
-- If a chunk is cached, it won't run again and just returns you the tables it saved, to recreate require's functionality
_CACHED_CHUNKS = {}
local function get_chunk(path)
    if (_CACHED_CHUNKS[path]) then
        return _CACHED_CHUNKS[path], true
    end
    local chunk = assert(loadfile(path))
    return chunk, false
end

-- Does the equivalent of a require, given dependency information and a file path within the 
-- dependency. Similar to require, if the dependency has already loaded, it won't run again and 
-- you'll get the cached results. Returns two things: The table resembling the environment of the
-- dependency, and the return value of the module, if one is present. You can optionally choose to
-- overwrite basic globals, but ONLY SET THIS TO TRUE IF THE DEPENDENCY REQUIRES IT!
function RequireDependency(disambiguator, name, file_path, overwrite_globals)
    local dep_req_path = dependency_lut[disambiguator.."_"..name]
    if not dep_req_path then
        error("Could not find ("..disambiguator..", "..name..") in the dependency lookup table")
    end
    overwrite_globals = overwrite_globals or false

    -- 1. Temporarily update our package.path to replace our pack location with the dependency's location
    -- This is needed if the dependency has require calls
    local pack_path
    if (IS_WINDOWS) then
        pack_path = searchpath(PACK_FOLDER_NAME, pack_search_paths_windows[1], true) or searchpath(PACK_STEAM_ID, pack_search_paths_windows[2], true)
    else
        pack_path = searchpath(PACK_FOLDER_NAME, pack_search_paths[1]) or searchpath(PACK_STEAM_ID, pack_search_paths[2])
    end
    pack_path = pack_path..("/Scripts/?.lua"):gsub("/", DIR_SEP)
    for i = 1, #_PACKAGE_PATH do
        if _PACKAGE_PATH[i] == pack_path then
            table.remove(_PACKAGE_PATH, i)
            break
        end
    end

    local dependency_path = dep_req_path.."/?.lua"
    -- Should hopefully address Windows file paths
    if (DIR_SEP ~= "/") then
        dependency_path = dependency_path:gsub("/", DIR_SEP)
    end
    _PACKAGE_PATH[#_PACKAGE_PATH + 1] = dependency_path
    package.path = table.concat(_PACKAGE_PATH, ";")

    -- 2. Create a table that will have our globals, and a metatable where defined globals will be inserted into the table
    local dependency_globals = {}
    setmetatable(dependency_globals, {
        -- TODO: Find a better way to expose the globals. Exposing _G directly is dangerous and insecure!
        -- Open Hexagon 2 sanitizes _G for us, but when making your own engine, make your own environment.
        __index = _G,
        __newindex = function (t, k, v)
            if (overwrite_globals and _G_ESSENTIALS[k]) then
                rawset(_G, k, v)
            else
                rawset(t, k, v)
            end
            -- Functions need to look in the dependency's environment, not ours
            if (type(v) == "function") then
                setfenv(v, t)
            end
        end
    })
    -- 3. Temporarily overwrite u_execScript to use loadfile. Our fenv is not preserved by u_execScript.
    local _original_exec = u_execScript
    u_execScript = function(path)
        -- To preserve original functionality, we don't use the chunk cache system here
        local exec_chunk = assert(loadfile(dep_req_path.."/"..path))
        setfenv(exec_chunk, dependency_globals)
        exec_chunk()
    end
    -- 4. Set fenv to our table. We cannot use require, as setting the fenv requires a Lua chunk to work as intended.
    -- Instead, we'll use loadfile, which should perform our intended functionality
    local chunk, cached = get_chunk(dep_req_path.."/"..file_path)
    local dep_module
    -- 5. Run our chunk, if not cached
    if (not cached) then
        setfenv(chunk, dependency_globals)
        dep_module = chunk()
        _CACHED_CHUNKS[dep_req_path.."/"..file_path] = {dependency_globals, dep_module}
    else
        -- The cached chunk already has our results, so just bind them
        dependency_globals = chunk[1]
        dep_module = chunk[2]
    end
    -- 6. Do clean up
    u_execScript = _original_exec
    for i = 1, #_PACKAGE_PATH do
        if _PACKAGE_PATH[i] == dependency_path then
            table.remove(_PACKAGE_PATH, i)
            break
        end
    end
    _PACKAGE_PATH[#_PACKAGE_PATH + 1] = pack_path
    package.path = table.concat(_PACKAGE_PATH, ";")
    -- 7. Return our globals table and any returns from our dependency
    return dependency_globals, dep_module
end

--- ## OVERRIDE TIMELINE EVALUATION FUNCTIONS ## ---

_MAIN_CHUNK_QUEUE = {}
_EVENT_CHUNK_QUEUE = {}
_CUSTOM_CHUNK_QUEUES = {}
local _original_t_eval = t_eval
local _original_e_eval = e_eval
local _original_ct_eval = ct_eval
local _original_ct_create = ct_create

-- This is a helper function that evaluates a string of Lua code into a Lua chunk
local function load_code(code, env)
    if code:match("^%s*$") then
        -- If we have a empty/whitespaced string, then don't load it
        return nil
    end
    local func, err = load(code, "chunk", "t", env)

    if not func then
        error("An error has occurred when loading the following code:\n\n"..code.."\n\nError:"..err)
        return nil
    end
    return func
end

function t_eval(code)
    local chunk = load_code(code, getfenv(2))
    if chunk then
        _MAIN_CHUNK_QUEUE[#_MAIN_CHUNK_QUEUE+1] = chunk
        _original_t_eval("_MAIN_CHUNK_QUEUE[1]() table.remove(_MAIN_CHUNK_QUEUE, 1)")
    end
end
function e_eval(code)
    local chunk = load_code(code, getfenv(2))
    if chunk then
        _EVENT_CHUNK_QUEUE[#_EVENT_CHUNK_QUEUE+1] = chunk
        _original_e_eval("_EVENT_CHUNK_QUEUE[1]() table.remove(_EVENT_CHUNK_QUEUE, 1)")
    end
end
local ct_count = -1
function ct_create()
    -- ct_create will not return a handle if in menu
    if (u_inMenu()) then
        return
    end
    ct_count = ct_count + 1
    _CUSTOM_CHUNK_QUEUES[ct_count] = {}
    return _original_ct_create()
end
function ct_eval(handle, code)
    if (u_inMenu()) then
        return
    end
    if not _CUSTOM_CHUNK_QUEUES[handle] then
        error("Custom timeline with handle \""..tostring(handle).."\" does not exist")
        return
    end
    local chunk = load_code(code, getfenv(2))
    if chunk then
        _CUSTOM_CHUNK_QUEUES[handle][#_CUSTOM_CHUNK_QUEUES[handle]+1] = chunk
        _original_ct_eval(handle, ("_CUSTOM_CHUNK_QUEUES[%d][1]() table.remove(_CUSTOM_CHUNK_QUEUES[%d], 1)"):format(handle, handle))
    end
end

--- ## MAIN PROCEDURES BEGIN HERE ## ---

-- Step 0: Clear package.loaded of previous packages. Otherwise, require might fetch a cached module from another level/pack.
-- Also, if a module has an error, that bugged module will persist until you relaunch the game. Clearing package.loaded stops this.
package.loaded = {}

if not pack_exists(PACK_FOLDER_NAME) and not pack_exists(PACK_STEAM_ID) then
    if PACK_STEAM_ID == -1 then
        error("The pack developer(s) forgot to assign their pack's workshop ID to fix require. Contact the pack developer(s) to have this issue fixed.")
    end
    error("Couldn't find your level pack. Did you make sure it matches the folder name?")
else
    -- Take our pack's path and add it to package.path if it doesn't exist
    local pack_path
    if (IS_WINDOWS) then
        pack_path = searchpath(PACK_FOLDER_NAME, pack_search_paths_windows[1], true) or searchpath(PACK_STEAM_ID, pack_search_paths_windows[2], true)
    else
        pack_path = searchpath(PACK_FOLDER_NAME, pack_search_paths[1]) or searchpath(PACK_STEAM_ID, pack_search_paths[2])
    end
    local pack_scripts = pack_path..("/Scripts/?.lua"):gsub("/", DIR_SEP)
    if not contains(_PACKAGE_PATH, pack_scripts) then
        _PACKAGE_PATH[#_PACKAGE_PATH + 1] = pack_scripts
        --print(pack_scripts.." added to package path")
    end

    -- If another pack is in the package path, then remove it
    for i, path in ipairs(_PACKAGE_PATH) do
        local other = path:find("^./Packs")
        if other and path ~= pack_scripts then
            table.remove(_PACKAGE_PATH, i)
            --print("Removed another pack from package path")
        end
    end

    -- Open our pack.json and extract its contents
    local json_string = ""
    local json = io.open(pack_path..DIR_SEP.."pack.json", "r")
    if not json then
        error("Couldn't find pack.json for main level pack")
    end
    for line in json:lines() do
        json_string = json_string..line.."\n"
    end
    -- Extract the disambiguators and names of the dependencies in pack.json
    local disambiguators = {}
    local names = {}
    for disambiguator in json_string:gmatch([["disambiguator"%s*:%s*"(.-)"%s*,]]) do
        disambiguators[#disambiguators+1] = disambiguator
    end
    for name in json_string:gmatch([["name"%s*:%s*"(.-)"%s*,]]) do
        names[#names+1] = name
    end
    for i = 2, #disambiguators do
        metadata_deps[i - 1] = disambiguators[i]..", "..names[i]
    end
end

-- Add the workshop packs directory to the package path, if it doesn't exist.
local workshop_path = pack_search_paths[2]..".lua"
if not contains(_PACKAGE_PATH, workshop_path) then
    _PACKAGE_PATH[#_PACKAGE_PATH + 1] = workshop_path
    --print("Added workshop packs directory to package path")
end

generate_dependency_lut()

-- Create our final path string
package.path = table.concat(_PACKAGE_PATH, ";")