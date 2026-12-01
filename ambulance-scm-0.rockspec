package = "ambulance"
version = "scm-0"

source = {
        url = "git://github.com/damnatioMemorae/ambulance.git",
}

description = {
        summary  = "Machine learning training on the ambulance triage dataset (Kaggle), implemented in pure Lua",
        detailed = [[
Downloads a CSV dataset from Kaggle using API credentials from a .env file and trains
K-Means, Linear Regression, Logistic Regression, Decision Tree and Random Forest models
from scratch, with no external machine learning libraries.]],
        homepage = "http://github.com/damnatioMemorae/ambulance.git",
        license  = "MIT/X11",
}

dependencies = {
        "lua >= 5.1",
        "luasocket >= 3.0",
        "luasec >= 1.0",
        -- "lua-zip >= 1.3",
        "lua-zip",
        "luafilesystem >= 1.8",
        "lua-dotenv >= 0.3",
        "ftcsv >= 1.1",
}

build = {
        type    = "none",
        modules = {
                ["src.kaggle"]              = "src/kaggle/init.lua",
                ["src.data"]                = "src/data/init.lua",
                ["src.data.csv"]            = "src/data/csv.lua",
                ["src.data.dataset"]        = "src/data/dataset.lua",
                ["src.data.preproc"]        = "src/data/preproc.lua",
                ["src.models"]              = "src/models/init.lua",
                ["src.models.kmeans"]       = "src/models/kmeans.lua",
                ["src.models.linreg"]       = "src/models/linreg.lua",
                ["src.models.logreg"]       = "src/models/logreg.lua",
                ["src.models.dectree"]      = "src/models/dectree.lua",
                ["src.models.randfor"]      = "src/models/randfor.lua",
                ["src.training.trainer"]    = "src/training/trainer.lua",
                ["src.training.metrics"]    = "src/training/metrics.lua",
                ["src.training.optimizer"]  = "src/training/optimizer.lua",
                ["src.serialization.model"] = "src/serialization/model.lua",
        },
}
