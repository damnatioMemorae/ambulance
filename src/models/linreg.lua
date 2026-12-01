local math               = math
local LinearRegression   = {}
LinearRegression.__index = LinearRegression
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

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

function LinearRegression.new(learningRate, epochs)
        local self         = setmetatable ({}, LinearRegression)
        self.learning_rate = learningRate or 0.01
        self.epochs        = epochs or 1000
        self.weights       = {}
        self.bias          = 0
        self.x_params      = {}
        return self
end

function LinearRegression:fit(x, y)
        local n   = #x
        local dim = #x[1]
        local xs, params = standardize (x)
        self.x_params    = params
        self.weights = {}
        for j = 1, dim do self.weights[j] = 0 end
        self.bias = 0
        for _ = 1, self.epochs do
                local grad_w = {}
                for j = 1, dim do grad_w[j] = 0 end
                local grad_b = 0
                for i = 1, n do
                        local prediction = self.bias
                        for j = 1, dim do prediction = prediction + self.weights[j] * xs[i][j] end
                        local error = prediction - y[i]
                        grad_b      = grad_b + error
                        for j = 1, dim do grad_w[j] = grad_w[j] + error * xs[i][j] end
                end
                for j = 1, dim do
                        self.weights[j] = self.weights[j] - (self.learning_rate / n) * grad_w[j]
                end
                self.bias = self.bias - (self.learning_rate / n) * grad_b
        end
        return self
end

function LinearRegression:predict(x)
        local xs          = applyStandardize (x, self.x_params)
        local predictions = {}
        local dim         = #self.weights
        for i = 1, #xs do
                local prediction = self.bias
                for j = 1, dim do prediction = prediction + self.weights[j] * xs[i][j] end
                table.insert (predictions, prediction)
        end
        return predictions
end

function LinearRegression:score(x, y)
        local predictions = self:predict (x)
        local mean        = 0
        for i = 1, #y do mean = mean + y[i] end
        mean                 = mean / #y
        local ss_res, ss_tot = 0, 0
        for i = 1, #y do
                local d = y[i] - predictions[i]
                ss_res  = ss_res + d * d
                d       = y[i] - mean
                ss_tot  = ss_tot + d * d
        end
        return ss_tot == 0 and 1 or 1 - ss_res / ss_tot
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return LinearRegression
