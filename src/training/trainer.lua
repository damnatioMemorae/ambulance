local lfs           = require "lfs"
local dataset_      = require "src.data.dataset"
local preproc       = require "src.data.preproc"
local metrics       = require "src.training.metrics"
local serialization = require "src.serialization.model"

local kmeans  = require "src.models.kmeans"
local linreg  = require "src.models.linreg"
local logreg  = require "src.models.logreg"
local dectree = require "src.models.dectree"
local randfor = require "src.models.randfor"

local Trainer   = {}
Trainer.__index = Trainer
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function Trainer.new()
        return setmetatable ({}, Trainer)
end

local function clusterCounts(labels)
        local counts = {}
        for _, label in ipairs (labels) do counts[label] = (counts[label] or 0) + 1 end
        return counts
end

local function allNumeric(vector)
        for _, value in ipairs (vector) do
                if tonumber (value) == nil then return false end
        end
        return true
end

-- @param dataset      full dataset
-- @param featureColumns columns used as inputs
-- @param targetColumn column to predict / cluster against
-- @param options table with test_ratio, models_dir, algorithm (nil   = all) and hyperparameters
-- @return results table with trained models and evaluation metrics
function Trainer:run(dataset, featureColumns, targetColumn, options)
        options          = options or {}
        local test_ratio = options.test_ratio or 0.2
        local models_dir = options.models_dir or "./model"
        local algorithm  = options.algorithm -- nil => all
        if not lfs.attributes (models_dir) then
                local ok, err = lfs.mkdir (models_dir)
                if not ok then error ("Could not create models directory: "..tostring (err)) end
        end
        local results = {
                feature_columns = featureColumns,
                target_column   = targetColumn,
                train_rows      = 0,
                test_rows       = 0,
                models          = {},
                metrics         = {},
        }
        local function algo(name)
                return function(fn)
                        if algorithm and algorithm ~= name then return end
                        fn ()
                end
        end
        local raw_target                          = dataset:target_vector (targetColumn)
        local encoded, _value_to_id, _id_to_value = preproc.label_encode (raw_target)
        local n                                   = #dataset.rows
        local augmented_rows, augmented_columns   = {}, {}
        for _, name in ipairs (featureColumns) do table.insert (augmented_columns, name) end
        table.insert (augmented_columns, "__target_encoded")
        table.insert (augmented_columns, "__target_raw")
        for i = 1, n do
                local row = {}
                for _, name in ipairs (featureColumns) do row[name] = dataset.rows[i][name] end
                row["__target_encoded"] = encoded[i]
                row["__target_raw"]     = raw_target[i]
                table.insert (augmented_rows, row)
        end
        local augmented         = dataset_.new (augmented_rows, augmented_columns)
        local train_ds, test_ds = augmented:split (test_ratio)
        results.train_rows      = train_ds:row_count ()
        results.test_rows       = test_ds:row_count ()
        local x_train           = train_ds:to_matrix (featureColumns)
        local x_test            = test_ds:to_matrix (featureColumns)
        local y_train_enc       = train_ds:target_vector "__target_encoded"
        local y_test_enc        = test_ds:target_vector "__target_encoded"
        local _y_test_raw       = test_ds:target_vector "__target_raw"
        local dim               = #x_train[1]
        local feature_indices   = {}
        for j = 1, dim do table.insert (feature_indices, j) end
        local train_raw = train_ds:target_vector "__target_raw"
        local test_raw  = test_ds:target_vector "__target_raw"
        local y_train_reg, y_test_reg
        if allNumeric (train_raw) and allNumeric (test_raw) then
                y_train_reg, y_test_reg = {}, {}
                for _, value in ipairs (train_raw) do table.insert (y_train_reg, tonumber (value)) end
                for _, value in ipairs (test_raw) do table.insert (y_test_reg, tonumber (value)) end
        else
                y_train_reg = y_train_enc
                y_test_reg  = y_test_enc
        end
        local kmn = algo "kmeans"
        local lnr = algo "linreg"
        local lgr = algo "logreg"
        local dtr = algo "dectree"
        local rdf = algo "randfor"
        ---- K-MEANS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        kmn (function()
                local model = kmeans.new (options.kmeans_k or 3)
                model:fit (x_train)
                local train_labels, test_labels = {}, {}
                for i = 1, #x_train do table.insert (train_labels, model:predict (x_train[i])) end
                for i = 1, #x_test do table.insert (test_labels, model:predict (x_test[i])) end
                serialization.save (model, models_dir.."/kmeans.lua")
                table.insert (results.models, {
                        name = "kmeans",
                        path = models_dir.."/kmeans.lua",
                        type = "clustering",
                })
                table.insert (results.metrics, {
                        name           = "kmeans",
                        type           = "clustering",
                        k              = model.k,
                        inertia        = model.inertia,
                        train_clusters = clusterCounts (train_labels),
                        test_clusters  = clusterCounts (test_labels),
                })
        end)

        ---- LINEAR REGRESSION ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        lnr (function()
                local model = linreg.new (options.learning_rate or 0.01, options.epochs or 2000)
                model:fit (x_train, y_train_reg)
                local predictions = model:predict (x_test)
                serialization.save (model, models_dir.."/linreg.lua")
                table.insert (results.models, {
                        name = "linreg",
                        path = models_dir.."/linreg.lua",
                        type = "regression",
                })
                table.insert (results.metrics, {
                        name = "linreg",
                        type = "regression",
                        mse  = metrics.mse (y_test_reg, predictions),
                        rmse = metrics.rmse (y_test_reg, predictions),
                        r2   = model:score (x_test, y_test_reg),
                })
        end)

        ---- LOGISTIC REGRESSION -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        lgr (function()
                local model = logreg.new (options.learning_rate or 0.01, options.epochs or 2000)
                model:fit (x_train, y_train_enc)
                local predictions = model:predict (x_test)
                serialization.save (model, models_dir.."/logreg.lua")
                table.insert (results.models, {
                        name = "logreg",
                        path = models_dir.."/logreg.lua",
                        type = "classification",
                })
                table.insert (results.metrics, {
                        name     = "logreg",
                        type     = "classification",
                        accuracy = metrics.accuracy (y_test_enc, predictions),
                        classes  = model.classes,
                })
        end)

        ---- DECISION TREE ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        dtr (function()
                local model = dectree.new (options.max_depth or 10, options.min_samples or 5)
                model:fit (x_train, y_train_enc, feature_indices)
                local predictions = model:predict (x_test)
                serialization.save (model, models_dir.."/dectree.lua")
                table.insert (results.models, {
                        name = "dectree",
                        path = models_dir.."/dectree.lua",
                        type = "classification",
                })
                table.insert (results.metrics, {
                        name      = "dectree",
                        type      = "classification",
                        accuracy  = metrics.accuracy (y_test_enc, predictions),
                        max_depth = model.max_depth,
                })
        end)

        ---- RANDOM FOREST ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
        rdf (function()
                local model = randfor.new (options.n_trees or 10, options.max_depth or 10, options.min_samples or 5)
                model:fit (x_train, y_train_enc)
                local predictions = model:predict (x_test)
                serialization.save (model, models_dir.."/randfor.lua")
                table.insert (results.models, {
                        name = "randfor",
                        path = models_dir.."/randfor.lua",
                        type = "classification",
                })
                table.insert (results.metrics, {
                        name     = "randfor",
                        type     = "classification",
                        accuracy = metrics.accuracy (y_test_enc, predictions),
                        n_trees  = model.n_trees,
                })
        end)
        return results
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return Trainer
