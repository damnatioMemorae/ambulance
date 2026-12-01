local utils         = require "src.utils"
local case          = utils.case
local X             = utils.predicate
local T             = utils.thunk
local Serialization = {}
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function serializeValue(value)
        --[[
        return case (value) {
                ["nil"]  = "nil",
                [X.booq] = tostring,
                [X.numq] = T (string.format) ("%.17g", value),
                [X.strq] = T (string.format) ("%q", value),
                [X.tblq] = function()
                        local parts, is_array, max_key = {}, true, 0
                        for key in pairs (value) do
                                if type (key) ~= "number" or key < 1 or key ~= math.floor (key) then
                                        is_array = false
                                elseif key > max_key then
                                        max_key = key
                                end
                        end
                        if is_array then
                                for i = 1, max_key do
                                        table.insert (parts, serializeValue (value[i]))
                                end
                                return "{"..table.concat (parts, ",").."}"
                        end
                        for key, val in pairs (value) do
                                local key_str
                                if type (key) == "string" then
                                        key_str = key
                                else
                                        key_str = "["..serializeValue (key).."]"
                                end
                                table.insert (parts, key_str.."="..serializeValue (val))
                        end
                        return "{"..table.concat (parts, ",").."}"
                end,
                _        = "nil",
        }
        --]]
        ---[[
        local t = type (value)
        if t == "nil" then
                return "nil"
        elseif t == "boolean" then
                return tostring (value)
        elseif t == "number" then
                return string.format ("%.17g", value)
        elseif t == "string" then
                return string.format ("%q", value)
        elseif t == "table" then
                local parts, is_array, max_key = {}, true, 0
                for key in pairs (value) do
                        if type (key) ~= "number" or key < 1 or key ~= math.floor (key) then
                                is_array = false
                        elseif key > max_key then
                                max_key = key
                        end
                end
                if is_array then
                        for i = 1, max_key do
                                table.insert (parts, serializeValue (value[i]))
                        end
                        return "{"..table.concat (parts, ",").."}"
                end
                for key, val in pairs (value) do
                        local key_str
                        if type (key) == "string" then
                                key_str = key
                        else
                                key_str = "["..serializeValue (key).."]"
                        end
                        table.insert (parts, key_str.."="..serializeValue (val))
                end
                return "{"..table.concat (parts, ",").."}"
        else
                return "nil"
        end
        --]]
end

function Serialization.save(model, path)
        local file, err = io.open (path, "w")
        if not file then return nil, err end
        file:write ("return "..serializeValue (model).."\n")
        file:close ()
        return true
end

function Serialization.load(path)
        local chunk, err = loadfile (path)
        if not chunk then return nil, err end
        return chunk ()
end

function Serialization.bless(model, class)
        if not model or not class then return model end
        return setmetatable (model, class)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return Serialization
