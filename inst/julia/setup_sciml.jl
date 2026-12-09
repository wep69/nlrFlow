import Pkg
using Dates, SHA, TOML
empty!(LOAD_PATH); append!(LOAD_PATH, ["@", "@stdlib"])
env = abspath(length(ARGS) >= 1 ? ARGS[1] : joinpath(homedir(), ".nlrFlow", "julia"))
mkpath(env)
project = joinpath(env,"Project.toml")
manifest = joinpath(env,"Manifest.toml")
any(n -> n == "JuliaProject.toml" || startswith(n,"JuliaManifest") || startswith(n,"Manifest-v"), readdir(env)) && error("Alternate project/manifest files not supported")
isfile(project) == isfile(manifest) || error("Incomplete environment: restore both files or use a fresh directory")
existing = isfile(project)
sha(path) = open(io -> bytes2hex(SHA.sha256(io)),path)
before = existing ? (sha(project),sha(manifest)) : nothing
packages = [
    "SciMLBase", "OrdinaryDiffEq", "SciMLSensitivity", "Lux", "Optimization",
    "OptimizationOptimisers", "OptimizationOptimJL", "ComponentArrays",
    "NeuralPDE", "ModelingToolkit", "SymbolicRegression", "CSV",
    "DataFrames", "JSON3", "StableRNGs", "LineSearches", "Optim", "Zygote"
]
Pkg.activate(env)
if existing
    string(VERSION) == get(TOML.parsefile(manifest),"julia_version","") || error("Use the Julia version recorded in Manifest.toml")
    deps = get(TOML.parsefile(project),"deps",Dict())
    all(p -> haskey(deps,p), packages) || error("Required direct dependencies missing; prepare a new dedicated environment")
    Pkg.instantiate()
else
    Pkg.add(packages) # resolve once, together; first setup is not a prevalidated lock
end
Pkg.precompile()
isfile(project) && isfile(manifest) || error("Missing environment files")
existing && before != (sha(project),sha(manifest)) && error("Existing environment files changed during setup; inspect before reuse")
open(joinpath(env, "nlrflow_environment.txt"), "w") do io
    println(io, "Created: ", Dates.now())
    println(io, "Julia: ", VERSION)
    println(io, "Project SHA256: ",sha(project))
    println(io, "Manifest SHA256: ",sha(manifest))
    println(io, join(packages, "\n"))
end
println("nlrFlow SciML environment prepared at: ", env)
