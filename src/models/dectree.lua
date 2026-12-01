local DecisionTree   = {}
DecisionTree.__index = DecisionTree
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function DecisionTree.new(maxDepth, minSamples)
        local self         = setmetatable ({}, DecisionTree)
        self.max_depth     = maxDepth or 10
        self.min_samples   = minSamples or 5
        self.root          = nil
        self.feature_count = 0
        return self
end

local function giniImpurity(labels)
        local n = #labels
        if n == 0 then return 0 end
        local counts = {}
        for _, label in ipairs (labels) do counts[label] = (counts[label] or 0) + 1 end
        local impurity = 1
        for _, count in pairs (counts) do
                local p  = count / n
                impurity = impurity - p * p
        end
        return impurity
end

local function mostCommonLabel(labels)
        local counts = {}
        for _, label in ipairs (labels) do counts[label] = (counts[label] or 0) + 1 end
        local best_label, best_count = nil, -1
        for label, count in pairs (counts) do
                if count > best_count then
                        best_count = count; best_label = label
                end
        end
        return best_label
end

local function isPure(labels)
        local first = labels[1]
        for i = 2, #labels do if labels[i] ~= first then return false end end
        return true
end

local function bestSplit(x, y, featureIndices)
        local n                                       = #y
        local parent_gini                             = giniImpurity (y)
        local best_gain, best_feature, best_threshold = -1, nil, nil
        for _, feature in ipairs (featureIndices) do
                local values = {}
                for i = 1, n do values[x[i][feature]] = true end
                local sorted = {}
                for value in pairs (values) do table.insert (sorted, value) end
                table.sort (sorted)
                for _, threshold in ipairs (sorted) do
                        local left_labels, right_labels = {}, {}
                        for i = 1, n do
                                if x[i][feature] <= threshold then
                                        table.insert (left_labels, y[i])
                                else
                                        table.insert (right_labels, y[i])
                                end
                        end
                        if #left_labels > 0 and #right_labels > 0 then
                                local p    = #left_labels / n
                                local gain = parent_gini - p * giniImpurity (left_labels) -
                                    (1 - p) * giniImpurity (right_labels)
                                if gain > best_gain then
                                        best_gain      = gain
                                        best_feature   = feature
                                        best_threshold = threshold
                                end
                        end
                end
        end
        return best_feature, best_threshold, best_gain
end

function DecisionTree:fit(x, y, featureIndices)
        self.feature_count = #x[1]
        featureIndices     = featureIndices or {}
        if #featureIndices == 0 then
                featureIndices = {}
                for j = 1, self.feature_count do table.insert (featureIndices, j) end
        end
        self.root = self:_grow (x, y, featureIndices, 0)
        return self
end

function DecisionTree:_grow(x, y, featureIndices, depth)
        local n    = #y
        local leaf = {
                leaf    = true,
                value   = mostCommonLabel (y),
                samples = n,
                gini    = giniImpurity (y),
        }
        if n < self.min_samples or depth >= self.max_depth or isPure (y) then return leaf end
        local feature, threshold, gain = bestSplit (x, y, featureIndices)
        if not feature or gain <= 0 then return leaf end
        local left_x, left_y, right_x, right_y = {}, {}, {}, {}
        for i = 1, n do
                if x[i][feature] <= threshold then
                        table.insert (left_x, x[i]); table.insert (left_y, y[i])
                else
                        table.insert (right_x, x[i]); table.insert (right_y, y[i])
                end
        end
        return {
                leaf      = false,
                feature   = feature,
                threshold = threshold,
                gain      = gain,
                samples   = n,
                gini      = giniImpurity (y),
                left      = self:_grow (left_x, left_y, featureIndices, depth + 1),
                right     = self:_grow (right_x, right_y, featureIndices, depth + 1),
        }
end

function DecisionTree:predict(x)
        local labels = {}
        for i = 1, #x do table.insert (labels, self:_traverse (x[i], self.root)) end
        return labels
end

function DecisionTree:_traverse(point, node)
        if node.leaf then return node.value end
        if point[node.feature] <= node.threshold then
                return self:_traverse (point, node.left)
        else
                return self:_traverse (point, node.right)
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return DecisionTree
