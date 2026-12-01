local mime  = require "mime"
local ltn12 = require "ltn12"
local https = require "ssl.https"
local zip   = require "brimworks.zip"
local lfs   = require "lfs"
local env   = require "lua-dotenv"
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function download(owner, dataset, output)
        local ok, err_env = env.load ".env"
        if not ok then print ("Could not load config: ", err_env) end
        local kaggle_username = env.get "KAGGLE_USERNAME"
        local kaggle_apikey   = env.get "KAGGLE_APIKEY"
        local file, err_file  = io.open (output, "wb")
        if not file then return nil, err_file end
        local response, code, _header, status = https.request {
                url     = ("https://www.kaggle.com/api/v1/datasets/download/%s/%s"):format (owner, dataset),
                headers = { Authorization = "Basic "..mime.b64 (kaggle_username..":"..kaggle_apikey) },
                sink    = ltn12.sink.file (file),
        }
        if response ~= 1 or code ~= 200 then
                os.remove (output)
                return nil, status or ("HTTP error: %s"):format (tostring (code))
        end
        return true
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function extract(zipPath, outputDir)
        local function mkdirP(path)
                local current = ""
                for part in path:gmatch "[^/]+" do
                        current    = current == "" and part or current.."/"..part
                        local attr = lfs.attributes (current)
                        if not attr then
                                local ok, err = lfs.mkdir (current)
                                if not ok then
                                        attr = lfs.attributes (current)
                                        if not attr or attr.mode ~= "directory" then return nil, err end
                                end
                        elseif attr.mode ~= "directory" then
                                return nil, current.." is not a directory"
                        end
                end
                return true
        end
        outputDir      = outputDir or "."
        local arc, err = zip.open (zipPath)
        if not arc then return nil, err end
        local function helper()
                local ok, mkdir_err = mkdirP (outputDir)
                if not ok then return nil, mkdir_err end
                for i = 1, arc:get_num_files () do
                        local stat, stat_err = arc:stat (i)
                        if not stat then return nil, stat_err end
                        local filename   = stat.name
                        local normalized = filename:gsub ("\\", "/")
                        if normalized:match "^/"
                        or normalized:match "^%a:"
                        then
                                return nil, "Unsafe archive path: "..filename
                        end
                        for part in normalized:gmatch "[^/]+" do
                                if part == ".." then
                                        return nil, "Unsafe archive path: "..filename
                                end
                        end
                        local destination = outputDir.."/"..normalized
                        if normalized:sub (-1) == "/" then
                                local _ok, _err = mkdirP (destination)
                                if not _ok then return nil, _err end
                        else
                                local directory = destination:match "^(.*)/[^/]+$"
                                if directory then
                                        local _ok, _err = mkdirP (directory)
                                        if not _ok then return nil, _err end
                                end
                                local input, read_err = arc:open (i)
                                if not input then return nil, read_err end
                                local output, write_err = io.open (destination, "wb")
                                if not output then
                                        input:close ()
                                        return nil, write_err
                                end
                                while true do
                                        local data, read_error = input:read (8192)
                                        if not data or data == "" then
                                                if read_error then
                                                        output:close ()
                                                        input:close ()
                                                        return nil, read_error
                                                end
                                                break
                                        end
                                        local written, write_error = output:write (data)
                                        if not written then
                                                output:close ()
                                                input:close ()
                                                return nil, write_error
                                        end
                                end
                                input:close ()
                                output:close ()
                        end
                end
                return true
        end
        local success, result = pcall (helper)
        arc:close ()
        if not success then return nil, result end
        return result
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return { download = download, extract = extract }
