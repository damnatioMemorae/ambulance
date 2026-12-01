local math     = math
local KMeans   = {}
KMeans.__index = KMeans
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function KMeans.new(k, maxIters, tol)
        local self     = setmetatable ({}, KMeans)
        self.k         = k or 3
        self.max_iters = maxIters or 100
        self.tol       = tol or 1e-4
        self.centroids = {}
        self.labels    = {}
        self.inertia   = 0
        return self
end

local function euclideanDistance(a, b)
        local sum = 0
        for i = 1, #a do
                local d = (a[i] or 0) - (b[i] or 0)
                sum     = sum + d * d
        end
        return math.sqrt (sum)
end

function KMeans:fit(data)
        local n   = #data
        local dim = #data[1]
        local k   = math.min (self.k, n)
        self.centroids = {}
        local used     = {}
        while #self.centroids < k do
                local idx = math.random (1, n)
                if not used[idx] then
                        used[idx]      = true
                        local centroid = {}
                        for d = 1, dim do centroid[d] = data[idx][d] end
                        table.insert (self.centroids, centroid)
                end
        end
        self.labels   = {}
        local inertia = 0
        for _ = 1, self.max_iters do
                self.labels       = {}
                local new_inertia = 0
                for i = 1, n do
                        local best_centroid, best_distance = 1, math.huge
                        for c = 1, k do
                                local distance = euclideanDistance (data[i], self.centroids[c])
                                if distance < best_distance then
                                        best_distance = distance
                                        best_centroid = c
                                end
                        end
                        self.labels[i] = best_centroid
                        new_inertia    = new_inertia + best_distance * best_distance
                end
                local changed = false
                for c = 1, k do
                        local sum, count = {}, 0
                        for i = 1, n do
                                if self.labels[i] == c then
                                        count = count + 1
                                        for d = 1, dim do sum[d] = (sum[d] or 0) + data[i][d] end
                                end
                        end
                        if count > 0 then
                                local new_centroid = {}
                                for d = 1, dim do new_centroid[d] = sum[d] / count end
                                for d = 1, dim do
                                        if math.abs (new_centroid[d] - (self.centroids[c][d] or 0)) > self.tol then
                                                changed = true
                                        end
                                end
                                self.centroids[c] = new_centroid
                        end
                end
                inertia = new_inertia
                if not changed then break end
        end
        self.inertia = inertia
        return self
end

function KMeans:predict(point)
        local best_centroid, best_distance = 1, math.huge
        for c = 1, #self.centroids do
                local distance = euclideanDistance (point, self.centroids[c])
                if distance < best_distance then
                        best_distance = distance
                        best_centroid = c
                end
        end
        return best_centroid
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return KMeans
