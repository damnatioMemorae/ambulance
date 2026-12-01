local Optimizer = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- @param params parameters to update in place
-- @param grads gradients for each parameter (missing keys are treated as 0)
-- @param lr learning rate
function Optimizer.sgd(params, grads, lr)
        for key, value in pairs (params) do
                params[key] = value - lr * (grads[key] or 0)
        end
        return params
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return Optimizer
