local math           = math
local decision_tree  = require "src.models.dectree"
local RandomForest   = {}
RandomForest.__index = RandomForest
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function RandomForest.new(nTrees, maxDepth, minSamples, featureSubsample)
        local self             = setmetatable ({}, RandomForest)
        self.n_trees           = nTrees or 10
        self.max_depth         = maxDepth or 10
        self.min_samples       = minSamples or 5
        self.feature_subsample = featureSubsample
        self.trees             = {}
        self.feature_count     = 0
        return self
end

function RandomForest:fit(x, y)
        local n            = #x
        local dim          = #x[1]
        self.feature_count = dim
        local subsample    = self.feature_subsample or math.max (1, math.floor (math.sqrt (dim)))

        self.trees = {}
        for _ = 1, self.n_trees do
                local bx, by = {}, {}
                for _i = 1, n do
                        local idx = math.random (1, n)
                        table.insert (bx, x[idx])
                        table.insert (by, y[idx])
                end

                local pool, feature_indices = {}, {}
                for j = 1, dim do table.insert (pool, j) end
                for _ = 1, subsample do
                        if #pool == 0 then break end
                        local pick = math.random (1, #pool)
                        table.insert (feature_indices, table.remove (pool, pick))
                end
                table.sort (feature_indices)

                local tree = decision_tree.new (self.max_depth, self.min_samples)
                tree:fit (bx, by, feature_indices)
                table.insert (self.trees, tree)
        end
        return self
end

function RandomForest:predict(x)
        local votes = {}
        for i = 1, #x do votes[i] = {} end

        for _, tree in ipairs (self.trees) do
                local tree_preds = tree:predict (x)
                for i = 1, #tree_preds do
                        local label     = tree_preds[i]
                        votes[i][label] = (votes[i][label] or 0) + 1
                end
        end

        local labels = {}
        for i = 1, #x do
                local best_label, best_votes = nil, -1
                for label, count in pairs (votes[i]) do
                        if count > best_votes then
                                best_votes = count; best_label = label
                        end
                end
                table.insert (labels, best_label)
        end
        return labels
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return RandomForest
