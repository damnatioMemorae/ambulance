local math    = math
local Metrics = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function Metrics.accuracy(yTrue, yPred)
        local correct, n = 0, #yTrue
        for i = 1, n do if yTrue[i] == yPred[i] then correct = correct + 1 end end
        return n == 0 and 0 or correct / n
end

function Metrics.mse(yTrue, yPred)
        local sum, n = 0, #yTrue
        for i = 1, n do
                local d = yTrue[i] - yPred[i]
                sum     = sum + d * d
        end
        return n == 0 and 0 or sum / n
end

function Metrics.rmse(yTrue, yPred) return math.sqrt (Metrics.mse (yTrue, yPred)) end

function Metrics.mae(yTrue, yPred)
        local sum, n = 0, #yTrue
        for i = 1, n do sum = sum + math.abs (yTrue[i] - yPred[i]) end
        return n == 0 and 0 or sum / n
end

function Metrics.r2(yTrue, yPred)
        local n = #yTrue
        if n == 0 then return 0 end
        local mean = 0
        for i = 1, n do mean = mean + yTrue[i] end
        mean                 = mean / n
        local ss_res, ss_tot = 0, 0
        for i = 1, n do
                local d = yTrue[i] - yPred[i]
                ss_res  = ss_res + d * d
                d       = yTrue[i] - mean
                ss_tot  = ss_tot + d * d
        end
        return ss_tot == 0 and 1 or 1 - ss_res / ss_tot
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return Metrics
