local math                 = math
local LogisticRegression   = {}
LogisticRegression.__index = LogisticRegression
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function sigmoid(z)
        if z >= 0 then
                return 1 / (1 + math.exp (-z))
        else
                local ez = math.exp (z)
                return ez / (1 + ez)
        end
end

local function standardize(matrix)
        local params, standardized = {}, {}
        local n, cols              = #matrix, #matrix[1]
        for j = 1, cols do
                local sum = 0
                for i = 1, n do sum = sum + matrix[i][j] end
                local mean    = sum / n
                local var_sum = 0
                for i = 1, n do
                        local d = matrix[i][j] - mean
                        var_sum = var_sum + d * d
                end
                local std = math.sqrt (var_sum / n)
                params[j] = { mean = mean, std = std }
        end
        for i = 1, n do
                local line = {}
                for j = 1, cols do
                        local p = params[j]
                        line[j] = p.std == 0 and 0 or (matrix[i][j] - p.mean) / p.std
                end
                table.insert (standardized, line)
        end
        return standardized, params
end

local function applyStandardize(matrix, params)
        local standardized = {}
        local cols         = #matrix[1]
        for i = 1, #matrix do
                local line = {}
                for j = 1, cols do
                        local p = params[j]
                        line[j] = p.std == 0 and 0 or (matrix[i][j] - p.mean) / p.std
                end
                table.insert (standardized, line)
        end
        return standardized
end

local function trainBinary(x, y, learningRate, epochs)
        local n       = #x
        local dim     = #x[1]
        local weights = {}
        for j = 1, dim do weights[j] = 0 end
        local bias = 0
        for _ = 1, epochs do
                local grad_w = {}
                for j = 1, dim do grad_w[j] = 0 end
                local grad_b = 0
                for i = 1, n do
                        local z = bias
                        for j = 1, dim do z = z + weights[j] * x[i][j] end
                        local prediction = sigmoid (z)
                        local error      = prediction - y[i]
                        grad_b           = grad_b + error
                        for j = 1, dim do grad_w[j] = grad_w[j] + error * x[i][j] end
                end
                for j = 1, dim do
                        weights[j] = weights[j] - (learningRate / n) * grad_w[j]
                end
                bias = bias - (learningRate / n) * grad_b
        end
        return { weights = weights, bias = bias }
end

function LogisticRegression.new(learningRate, epochs)
        local self         = setmetatable ({}, LogisticRegression)
        self.learning_rate = learningRate or 0.01
        self.epochs        = epochs or 1000
        self.classes       = {}
        self.classifiers   = {}
        self.x_params      = {}
        return self
end

function LogisticRegression:fit(x, y)
        local classes, seen = {}, {}
        for _, value in ipairs (y) do
                if not seen[value] then
                        seen[value] = true
                        table.insert (classes, value)
                end
        end
        self.classes     = classes
        local xs, params = standardize (x)
        self.x_params    = params
        self.classifiers = {}
        for _, class in ipairs (classes) do
                local binary = {}
                for i = 1, #y do table.insert (binary, y[i] == class and 1 or 0) end
                table.insert (self.classifiers, {
                        class = class,
                        model = trainBinary (xs, binary, self.learning_rate, self.epochs)
                })
        end
        return self
end

function LogisticRegression:predictProba(x)
        local xs    = applyStandardize (x, self.x_params)
        local probs = {}
        local dim   = #self.classifiers[1].model.weights
        for i = 1, #xs do
                local row = {}
                for _, clf in ipairs (self.classifiers) do
                        local z = clf.model.bias
                        for j = 1, dim do z = z + clf.model.weights[j] * xs[i][j] end
                        row[clf.class] = sigmoid (z)
                end
                table.insert (probs, row)
        end
        return probs
end

function LogisticRegression:predict(x)
        local probs  = self:predictProba (x)
        local labels = {}
        for i = 1, #probs do
                local best_class, best_proba = nil, -1
                for class, proba in pairs (probs[i]) do
                        if proba > best_proba then
                                best_proba = proba; best_class = class
                        end
                end
                table.insert (labels, best_class)
        end
        return labels
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return LogisticRegression
