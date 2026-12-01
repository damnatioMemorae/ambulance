local tree    = ".luarocks"
package.path  = package.path
    ..";"..tree.."/share/lua/5.5/?.lua"
    ..";"..tree.."/share/lua/5.5/?/init.lua"
package.cpath = package.cpath
    ..";"..tree.."/lib/lua/5.5/?.so"

local kaggle   = require "src.kaggle"
local lfs      = require "lfs"
local csv      = require "src.data.csv"
local dataset_ = require "src.data.dataset"
local trainer_ = require "src.training.trainer"

math.randomseed (os.time ())
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local OWNER       = "ilkeryildiz"
local DATASET     = "emergency-service-triage-application"
local DATA_DIR    = "./data"
local ZIP_PATH    = DATA_DIR.."/dataset.zip"
local EXTRACT_DIR = DATA_DIR.."/dataset"
local MODELS_DIR  = "./model"

local TARGET_KEYWORDS = {
        "triage", "level", "category", "class", "label", "target",
        "priority", "severity", "urgency", "classification",
}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function ensureDirectory(path)
        if not lfs.attributes (path) then
                local ok, err = lfs.mkdir (path)
                if not ok then return nil, "could not create directory "..path..": "..tostring (err) end
        end
        return true
end

local function findCsv(directory)
        local function scan(path, results)
                results = results or {}
                for entry in lfs.dir (path) do
                        if entry ~= "." and entry ~= ".." then
                                local full = path.."/"..entry
                                local attr = lfs.attributes (full)
                                if attr and attr.mode == "directory" then
                                        scan (full, results)
                                elseif attr and attr.mode == "file" and full:lower ():match "%.csv$" then
                                        table.insert (results, full)
                                end
                        end
                end
                return results
        end
        local csvs = scan (directory)
        if #csvs == 0 then return nil, "no CSV file found in "..directory end
        table.sort (csvs)
        return csvs[1]
end

local function columnNames(row)
        local names = {}
        for name in pairs (row) do table.insert (names, name) end
        table.sort (names)
        return names
end

local function detectTargetColumn(rows)
        local names = columnNames (rows[1])
        for _, name in ipairs (names) do
                local lower = name:lower ()
                for _, keyword in ipairs (TARGET_KEYWORDS) do
                        if lower:find (keyword, 1, true) then return name end
                end
        end
        return names[#names]
end

local function looksNumeric(rows, name)
        local checked, numeric = 0, 0
        for i = 1, math.min (#rows, 50) do
                local value = rows[i][name]
                if value ~= nil then
                        checked = checked + 1
                        if tonumber (value) then numeric = numeric + 1 end
                end
        end
        return checked > 0 and numeric / checked >= 0.8
end

local function detectFeatureColumns(rows, targetColumn)
        local names    = columnNames (rows[1])
        local features = {}
        for _, name in ipairs (names) do
                if name ~= targetColumn and looksNumeric (rows, name) then table.insert (features, name) end
        end
        if #features == 0 then
                for _, name in ipairs (names) do
                        if name ~= targetColumn then table.insert (features, name) end
                end
        end
        return features
end

local ALGORITHMS = {
        kmeans  = "kmeans",
        linreg  = "linreg",
        logreg  = "logreg",
        dectree = "dectree",
        randfor = "randfor",
        all     = nil,
}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function main()
        local cli_algorithm = arg and arg[1] or nil
        local cli_target    = arg and arg[2] or nil
        local algorithm     = ALGORITHMS[cli_algorithm or "all"]
        if cli_algorithm and not algorithm then
                error ("Unknown algorithm '"..tostring (cli_algorithm)..
                        "'. Use: kmeans, linreg, logreg, dectree, randfor, or all")
        end
        assert (ensureDirectory (DATA_DIR), "could not create data directory")
        print "[Ambulance] Downloading dataset from Kaggle..."
        local ok, err = kaggle.download (OWNER, DATASET, ZIP_PATH)
        if not ok then error ("Download failed: "..tostring (err)) end
        print "[Ambulance] Download complete!"
        print "[Ambulance] Extracting dataset..."
        ok, err = kaggle.extract (ZIP_PATH, EXTRACT_DIR)
        if not ok then error ("Extraction failed: "..tostring (err)) end
        print "[Ambulance] Extraction complete!"
        local csv_path, f_err = findCsv (EXTRACT_DIR)
        if not csv_path then error ("Could not locate dataset CSV: "..tostring (f_err)) end
        print ("[Ambulance] Using CSV: "..csv_path)
        local rows, l_err = csv.load (csv_path, ";", { headers = true })
        if not rows then error ("Could not load CSV: "..tostring (l_err)) end
        if #rows == 0 then error "CSV file is empty" end
        local dataset         = dataset_.new (rows, columnNames (rows[1]))
        local target_column   = cli_target or detectTargetColumn (rows)
        local feature_columns = detectFeatureColumns (rows, target_column)
        print ("[Ambulance] Target column: "..target_column)
        print ("[Ambulance] Feature columns: "..table.concat (feature_columns, ", "))
        print ("[Ambulance] Algorithm: "..(cli_algorithm or "all"))
        print "[Ambulance] Training model(s)..."
        local trainer = trainer_.new ()
        local results = trainer:run (dataset, feature_columns, target_column, {
                test_ratio    = 0.2,
                models_dir    = MODELS_DIR,
                algorithm     = algorithm,
                kmeans_k      = 3,
                learning_rate = 0.01,
                epochs        = 2000,
                max_depth     = 10,
                min_samples   = 5,
                n_trees       = 10,
        })
        print "[Ambulance] Training complete!"
        print ("[Ambulance] Train rows: "..results.train_rows..", test rows: "..results.test_rows)
        print "[Ambulance] Results:"
        for _, metric in ipairs (results.metrics) do
                if metric.type == "clustering" then
                        print (string.format ("  - %s: k=%d inertia=%.4f", metric.name, metric.k, metric.inertia))
                elseif metric.type == "regression" then
                        print (string.format ("  - %s: mse=%.4f rmse=%.4f r2=%.4f", metric.name, metric.mse, metric.rmse,
                                              metric.r2))
                else
                        print (string.format ("  - %s: accuracy=%.4f", metric.name, metric.accuracy))
                end
        end
        print ("[Ambulance] Model(s) saved to "..MODELS_DIR.."/")
        print "[Ambulance] Finished!"
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local success, err = xpcall (main, debug.traceback)
if not success then
        io.stderr:write (err.."\n")
        os.exit (1)
end
os.exit (0)
