#!/usr/bin/env julia
# nlrFlow optional SciML backend. This file is invoked by R; it does not install packages.

empty!(LOAD_PATH); append!(LOAD_PATH, ["@", "@stdlib"])
using TOML, SHA
const LOCK_PROJECT = Base.active_project()
LOCK_PROJECT !== nothing && isfile(LOCK_PROJECT) || error("Missing active Project.toml")
const LOCK_MANIFEST = joinpath(dirname(LOCK_PROJECT), "Manifest.toml")
isfile(LOCK_MANIFEST) || error("Missing Manifest.toml")
string(VERSION) == get(TOML.parsefile(LOCK_MANIFEST), "julia_version", "") || error("Julia version differs from Manifest.toml")
using CSV, DataFrames, JSON3, Statistics, LinearAlgebra, Random, StableRNGs, Serialization
using SHA, Pkg, SciMLBase
using Lux, ComponentArrays, OrdinaryDiffEq, SciMLSensitivity
using Optimization, OptimizationOptimisers, OptimizationOptimJL
using Zygote, Optim, NeuralPDE, LineSearches, SymbolicRegression

jget(x, k::AbstractString, default=nothing) = haskey(x, Symbol(k)) ? x[Symbol(k)] : (haskey(x, k) ? x[k] : default)
strvec(x) = x === nothing ? String[] : (x isa AbstractString ? String[x] : String[string(c) for c in x])
floatvec(x) = x === nothing ? Float64[] : (x isa Number ? Float64[x] : Float64.(collect(x)))
intvec(x) = x === nothing ? Int[] : (x isa Number ? Int[x] : Int.(collect(x)))

# Check solver return codes and shape before any numerical result is exported.
function checked_trajectory(sol, nstates, times)
    SciMLBase.successful_retcode(sol) || error("Trajectory solver failed: $(sol.retcode)")
    pr = Array(sol)
    size(pr) == (nstates,length(times)) || error("Incomplete trajectory")
    all(isfinite,pr) || error("Nonfinite trajectory")
    length(sol.t)==length(times) && all(isapprox.(sol.t,times;rtol=1e-10,atol=1e-10)) || error("Solver time grid mismatch")
    pr
end
function check_optimizer(sol; budget_allowed=false)
    ok = SciMLBase.successful_retcode(sol)
    budget = sol.retcode == SciMLBase.ReturnCode.MaxIters
    (ok || (budget_allowed && budget)) || error("Optimization failed: $(sol.retcode)")
    all(isfinite,sol.u) || error("Nonfinite optimization parameters")
    isfinite(sol.objective) || error("Nonfinite objective")
    string(sol.retcode)
end
function check_adam_budget(sol, observed_iters, budget, initial_loss, final_loss, history)
    all(isfinite,sol.u) && isfinite(sol.objective) && isfinite(final_loss) && isfinite(initial_loss) || error("Nonfinite Adam evidence")
    all(isfinite,history) || error("Nonfinite Adam history")
    isapprox(Float64(sol.objective),final_loss;rtol=1e-6,atol=1e-10) || error("Adam objective disagrees with reevaluation")
    final_loss <= initial_loss + 1e-10 + 1e-6*abs(initial_loss) || error("Adam objective increased")
    if sol.retcode == SciMLBase.ReturnCode.Default
        observed_iters == budget && length(history)>=budget || error("Adam Default without complete iteration evidence")
        return string(sol.retcode), "budget_completed_not_converged"
    end
    status=check_optimizer(sol;budget_allowed=true)
    return status, SciMLBase.successful_retcode(sol) ? "solver_success" : "budget_completed_not_converged"
end
sha_file(path) = open(io -> bytes2hex(SHA.sha256(io)), path)
preferences_hash(project) = isfile(joinpath(dirname(project),"LocalPreferences.toml")) ? sha_file(joinpath(dirname(project),"LocalPreferences.toml")) : "NONE"

function activation(name)
    name == "relu" && return Lux.relu
    name == "swish" && return x -> x / (1 + exp(-x))
    tanh
end

function make_model(nin, hidden, nout, actname="tanh")
    act = activation(actname)
    layers = Any[]
    prev = nin
    for h in hidden
        push!(layers, Lux.Dense(prev, h, act)); prev = h
    end
    push!(layers, Lux.Dense(prev, nout))
    Lux.Chain(layers...)
end

function interp1(tgrid, values, t)
    t <= tgrid[1] && return values[1]
    t >= tgrid[end] && return values[end]
    j = searchsortedlast(tgrid, t)
    j >= length(tgrid) && return values[end]
    a = (t - tgrid[j]) / (tgrid[j+1] - tgrid[j])
    (1-a)*values[j] + a*values[j+1]
end

function prepare_timeseries(df, cfg)
    tname = String(jget(cfg,"time")); states = strvec(jget(cfg,"states")); covs = strvec(jget(cfg,"covariates", String[]))
    sort!(df, Symbol(tname)); times = Float64.(df[!, Symbol(tname)])
    length(unique(times)) == length(times) || error("Neural ODE/UDE runner expects one row per time for a single trajectory.")
    Y = permutedims(Matrix{Float64}(df[:, Symbol.(states)]))
    C = isempty(covs) ? zeros(0,length(times)) : permutedims(Matrix{Float64}(df[:, Symbol.(covs)]))
    times, states, covs, Y, C
end

function covdict(covs, times, C, t; override_name=nothing, override_times=Float64[], override_values=Float64[])
    d = Dict{String,Float64}()
    for (i,nm) in enumerate(covs)
        if override_name !== nothing && nm == override_name
            j = searchsortedlast(override_times, t); j = clamp(j, 1, length(override_values))
            d[nm] = override_values[j]
        else
            d[nm] = interp1(times, view(C,i,:), t)
        end
    end
    d
end

function nn_input(u, cov, covs, t)
    # Keep the state element type generic so AD/sensitivity methods can propagate through the RHS.
    vcat(collect(u), [cov[nm] for nm in covs], [t])
end

function save_dynamic_outputs(outdir, times, states, Y, pred; training=nothing, decomposition=nothing, diagnostics=nothing, parameters=nothing)
    size(Y)==size(pred)==(length(states),length(times)) || error("Dynamic output shape mismatch")
    all(isfinite,Y) && all(isfinite,pred) || error("Nonfinite dynamic outputs")
    d = DataFrame(time = times)
    for (i,st) in enumerate(states)
        d[!, Symbol(st*"_observed")] = vec(Y[i,:])
        d[!, Symbol(st*"_predicted")] = vec(pred[i,:])
    end
    CSV.write(joinpath(outdir,"predictions.csv"), d)
    training !== nothing && CSV.write(joinpath(outdir,"training.csv"), training)
    decomposition !== nothing && CSV.write(joinpath(outdir,"decomposition.csv"), decomposition)
    diagnostics !== nothing && CSV.write(joinpath(outdir,"diagnostics.csv"), diagnostics)
    parameters !== nothing && CSV.write(joinpath(outdir,"parameters.csv"), parameters)
    rmse = [sqrt(mean(abs2, Y[i,:].-pred[i,:])) for i in eachindex(states)]
    # Preserve legacy pooled RMSE only for a single state; mixed-unit pooling is not meaningful.
    metrics = vcat(["RMSE:"*st for st in states], ["n_time","n_state"])
    values = vcat(rmse,[length(times),length(states)])
    if length(states)==1; push!(metrics,"RMSE"); push!(values,rmse[1]); end
    CSV.write(joinpath(outdir,"summary.csv"), DataFrame(metric=metrics,value=values))
end

function train_neural_ode(df, cfg, outdir; ude=false)
    times, states, covs, Y, C = prepare_timeseries(df,cfg)
    ntrain = Int(jget(cfg,"training_n",length(times)))
    3 <= ntrain <= length(times) || error("Invalid training prefix")
    ntrain < length(times) && !isempty(covs) && !Bool(jget(cfg,"future_covariates_known",false)) && error("Future covariate path not declared available")
    train_times = times[1:ntrain]; train_C = C[:,1:ntrain]; train_Y = Y[:,1:ntrain]
    hidden = intvec(jget(cfg,"hidden",[16,16])); seed = Int(jget(cfg,"seed",20260817)); maxiters = Int(jget(cfg,"maxiters",500))
    lr = Float64(jget(cfg,"learning_rate",0.01)); refine = Bool(jget(cfg,"refine",true)); act = String(jget(cfg,"activation","tanh"))
    scale = Float64(jget(cfg,"neural_scale",1.0)); weight_decay = Float64(jget(cfg,"weight_decay",0.0))
    rng = StableRNG(seed); model = make_model(length(states)+length(covs)+1,hidden,length(states),act); ps,st = Lux.setup(rng,model); ps=Lux.f64(ps); st=Lux.f64(st); p0=ComponentArray(ps)
    known_rhs = String[]; kp = Dict{String,Float64}(); known_rhs_fn = nothing
    if ude
        known_rhs = strvec(jget(cfg,"known_rhs"))
        kpobj = jget(cfg,"known_parameters", Dict())
        for (k,v) in pairs(kpobj); kp[String(k)] = Float64(v); end
        template = String(jget(cfg,"template","generic"))
        if template == "fruit_growth"
            known_rhs_fn = (u, cv, kp, t) -> [kp["r"]*u[1]*(1.0 - u[1]/kp["K"])*cv["soil_water_rel"]]
        elseif template == "crop_growth_rue"
            known_rhs_fn = (u, cv, kp, t) -> [kp["RUE"]*cv["PAR_MJ_m2_d"]*exp(-((cv["temperature_C"]-kp["Topt"])/kp["Twidth"])^2)*cv["soil_water_rel"] - kp["respiration"]*u[1]]
        elseif template == "nitrogen_uptake"
            known_rhs_fn = (u, cv, kp, t) -> [kp["vmax"]*u[2]/(kp["Km"]+u[2])*cv["soil_water_rel"], -kp["vmax"]*u[2]/(kp["Km"]+u[2])*cv["soil_water_rel"]]
        elseif template == "soil_carbon"
            known_rhs_fn = (u, cv, kp, t) -> [-kp["k"]*u[1]*(kp["Q10"]^((cv["temperature_C"]-20.0)/10.0))*cv["soil_water_rel"]]
        else
            error("Generic UDE execution requires a validated differentiable adapter")
        end
    end
    function rhs_with_cov!(du,u,p,t,grid,values)
        cv = covdict(covs,grid,values,t)
        if ude && iszero(scale)
            du .= known_rhs_fn(u,cv,kp,t)
            return nothing
        end
        inp=nn_input(u,cv,covs,t); nn,_=model(inp,p,st)
        if ude
            du .= known_rhs_fn(u,cv,kp,t) .+ scale .* nn
        else
            du .= nn
        end
        nothing
    end
    rhs!(du,u,p,t) = rhs_with_cov!(du,u,p,t,train_times,train_C)
    u0 = vec(train_Y[:,1]); prob = ODEProblem(rhs!,u0,(train_times[1],train_times[end]),p0)
    function predict(p)
        sol=solve(remake(prob;p=p),Tsit5();saveat=train_times,abstol=1e-7,reltol=1e-6,
                    sensealg=InterpolatingAdjoint(autojacvec=ZygoteVJP()))
        checked_trajectory(sol,length(states),train_times)
    end
    # Dimensionless training loss, scaled by observed state magnitude (not a noise model).
    state_scale = max.(maximum(abs,train_Y;dims=2),sqrt(eps(Float64)))
    loss(p) = mean(abs2, (train_Y .- predict(p))./state_scale) + weight_decay*sum(abs2, p)
    hist_iter=Int[]; hist_loss=Float64[]; iter=Ref(0); adam_iter=Ref(0)
    callback = function (state,l)
        iter[] += 1; push!(hist_iter,iter[]); push!(hist_loss,Float64(l)); false
    end
    initial_loss=Float64(loss(p0)); isfinite(initial_loss) || error("Nonfinite initial objective")
    refine_status="not_requested"; refine_interpretation="not_requested"
    if ude && iszero(scale)
        # Data term independent of network parameters. Zero minimizes nonnegative L2 penalty.
        pfit=copy(p0); fill!(pfit,0.0)
        push!(hist_iter,0); push!(hist_loss,Float64(loss(pfit)))
        adam_status="not_run_zero_neural_scale"; adam_interpretation="mechanistic_reference_only"
        refine_status="not_run_zero_neural_scale"; refine_interpretation="mechanistic_reference_only"
    else
        adam_callback = function (state,l)
            adam_iter[]=Int(state.iter)
            callback(state,l)
        end
        optf=OptimizationFunction((x,p)->loss(x),Optimization.AutoZygote()); optprob=OptimizationProblem(optf,p0)
        sol1=Optimization.solve(optprob,OptimizationOptimisers.Adam(lr);callback=adam_callback,maxiters=maxiters)
        adam_status,adam_interpretation=check_adam_budget(sol1,adam_iter[],maxiters,initial_loss,Float64(loss(sol1.u)),hist_loss)
        pfit=sol1.u
        if refine
            optprob2=remake(optprob;u0=pfit)
            sol2=Optimization.solve(optprob2,OptimizationOptimJL.BFGS();callback=callback,maxiters=max(50,Int(round(maxiters/3))))
            refine_status=check_optimizer(sol2;budget_allowed=true)
            refine_interpretation=SciMLBase.successful_retcode(sol2) ? "solver_success" : "budget_completed_not_converged"
            pfit=sol2.u
        end
    end
    pred=predict(pfit); training=DataFrame(iteration=hist_iter,loss=hist_loss)
    baseline = nothing
    if ntrain < length(times)
        # Forecast from the fitted terminal state, never from a retained observation.
        future_times = times[ntrain:end]; future_C = C[:,ntrain:end]
        forecast_rhs!(du,u,p,t) = rhs_with_cov!(du,u,p,t,future_times,future_C)
        forecast_prob = ODEProblem(forecast_rhs!,copy(pred[:,end]),(future_times[1],future_times[end]),pfit)
        future = checked_trajectory(solve(forecast_prob,Tsit5();saveat=future_times,abstol=1e-7,reltol=1e-6),length(states),future_times)
        pred = hcat(pred,future[:,2:end])
        if ude
            # Same initial state and exogenous path; no learned correction.
            baseline_rhs!(du,u,p,t) = (du .= known_rhs_fn(u,covdict(covs,times,C,t),kp,t); nothing)
            baseline_prob = ODEProblem(baseline_rhs!,copy(u0),(times[1],times[end]))
            baseline = checked_trajectory(solve(baseline_prob,Tsit5();saveat=times,abstol=1e-7,reltol=1e-6),length(states),times)
        end
    end
    decomp=nothing
    if ude
        rows=NamedTuple[]
        for j in eachindex(times)
            u=vec(pred[:,j]); cv=covdict(covs,times,C,times[j]); nn,_=model(nn_input(u,cv,covs,times[j]),pfit,st); kn=known_rhs_fn(u,cv,kp,times[j])
            for i in eachindex(states)
                base=(time=times[j],state=states[i],observed=Y[i,j],fitted=u[i],known=kn[i],neural=scale*nn[i],total=kn[i]+scale*nn[i])
                extra=NamedTuple{Tuple(Symbol.(covs))}(Tuple(cv[nm] for nm in covs))
                push!(rows,merge(base,extra))
            end
        end
        decomp=DataFrame(rows)
    end
    diagnostics=DataFrame(metric=vcat(["final_training_loss","initial_training_loss"], ["state_scale:"*st for st in states]),value=vcat([loss(pfit),initial_loss],vec(state_scale)))
    CSV.write(joinpath(outdir,"optimizer_status.csv"),DataFrame(stage=["adam","refinement"],retcode=[adam_status,refine_status],interpretation=[adam_interpretation,refine_interpretation],adam_observed_iteration=[adam_iter[],adam_iter[]]))
    save_dynamic_outputs(outdir,times,states,Y,pred;training=training,decomposition=decomp,diagnostics=diagnostics)
    if baseline !== nothing
        tab = CSV.read(joinpath(outdir,"predictions.csv"),DataFrame)
        for (i,state) in enumerate(states); tab[!,Symbol(state*"_mechanistic")] = vec(baseline[i,:]); end
        CSV.write(joinpath(outdir,"predictions.csv"),tab)
    end
    bundle=Dict("mode"=>ude ? "ude" : "neural_ode","model"=>model,"p"=>pfit,"st"=>st,"times"=>times,"states"=>states,"covariates"=>covs,"Y"=>Y,"C"=>C,"u0"=>u0,"config"=>Dict(String(k)=>v for (k,v) in pairs(cfg)),"known_rhs"=>known_rhs,"known_parameters"=>kp,"neural_scale"=>scale)
    serialize(joinpath(outdir,"model.jls"),bundle)
end

# Post-fit diagnostics only: nonuniform three-point derivative and optional dense audit.
function pinn_diagnostics(sol,prob,times,Y,pred,cfg; widths=nothing,netflux=nothing,bounds=nothing)
    f=prob.f; p=prob.p
    phys=Float64[]
    for j in 2:(length(times)-1)
        a=times[j]-times[j-1]; b=times[j+1]-times[j]
        d=(b/(a+b)).*((pred[:,j].-pred[:,j-1])./a) .+ (a/(a+b)).*((pred[:,j+1].-pred[:,j])./b)
        append!(phys,d.-f(pred[:,j],p,times[j]))
    end
    metrics=["physics_loss","data_mse","initial_max_abs"]
    values=[mean(abs2,phys),mean(abs2,Y.-pred),maximum(abs,pred[:,1].-prob.u0)]
    function addmetric(n,v)
        isfinite(v) || error("Nonfinite PINN diagnostic: "*n)
        push!(metrics,n);push!(values,Float64(v))
    end
    n=jget(cfg,"audit_points",nothing)
    if n!==nothing
        # The audit samples a new uniform grid plus forcing knots; points may overlap collocation.
        uniform=collect(range(first(times),last(times);length=Int(n)))
        tol=64*eps(maximum(abs,times)+1.0)
        grid=sort(vcat(filter(t->minimum(abs.(times.-t))>tol,uniform),times))
        u(t)=Float64.(collect(sol(t)))
        U=hcat([u(t) for t in grid]...)
        all(isfinite,U) || error("Nonfinite dense PINN trajectory")
        refsol=solve(prob,Tsit5();saveat=grid,tstops=times[2:end-1],abstol=1e-10,reltol=1e-9,maxiters=1_000_000)
        ref=checked_trajectory(refsol,size(Y,1),grid)
        addmetric("audit_reference_rmse",sqrt(mean(abs2,U.-ref)))
        addmetric("audit_reference_max_abs",maximum(abs,U.-ref))
        addmetric("audit_grid_n",length(grid))
        # Two central steps on each interval midpoint avoid differentiating forcing knots.
        rr=Float64[]; delta=Float64[]
        for j in 1:(length(grid)-1)
            h=(grid[j+1]-grid[j])/8; t=grid[j]+4h
            h>0 && t+h>t && t-h<t && t+h/2>t && t-h/2<t || error("Audit time spacing too small for derivatives")
            d1=(u(t+h).-u(t-h))./(2h); d2=(u(t+h/2).-u(t-h/2))./h
            append!(rr,d2.-f(u(t),p,t));append!(delta,d2.-d1)
        end
        addmetric("audit_physics_mse",mean(abs2,rr))
        addmetric("audit_derivative_step_rmse",sqrt(mean(abs2,delta)))
        if widths!==nothing
            storage=vec(transpose(widths)*U); flux=[netflux(U[:,i],grid[i]) for i in eachindex(grid)]
            balance=storage.-storage[1].-vcat(0.0,cumsum(diff(grid).*(flux[1:end-1].+flux[2:end])./2))
            addmetric("audit_water_balance_max_abs_cm",maximum(abs,balance))
            addmetric("audit_boundary_net_flux_integral_cm",sum(diff(grid).*(flux[1:end-1].+flux[2:end])./2))
        end
        if bounds!==nothing
            lo,hi=bounds; addmetric("audit_outside_hydraulic_count",count(x->x<lo || x>hi,U))
        end
    end
    if bounds!==nothing
        lo,hi=bounds; addmetric("sample_outside_hydraulic_count",count(x->x<lo || x>hi,pred))
    end
    all(isfinite,values) || error("Nonfinite PINN diagnostics")
    DataFrame(metric=metrics,value=values)
end

function richards_runner(df,cfg,outdir)
    tname=String(jget(cfg,"time")); yname=String(jget(cfg,"response")); zname=String(jget(cfg,"depth")); parsobj=jget(cfg,"parameters")
    pars=Dict{String,Float64}();for (k,v) in pairs(parsobj);pars[String(k)]=Float64(v);end
    times=sort(unique(Float64.(df[!,Symbol(tname)]))); depths=sort(unique(Float64.(df[!,Symbol(zname)])))
    length(depths)>=2 && length(times)>=3 || error("Insufficient Richards grid")
    nrow(df)==length(depths)*length(times) || error("Incomplete or duplicate Richards grid")
    Y=fill(NaN,length(depths),length(times))
    for r in eachrow(df)
        i=findfirst(==(Float64(r[Symbol(zname)])),depths);j=findfirst(==(Float64(r[Symbol(tname)])),times);isnan(Y[i,j]) || error("Duplicate depth-time cell"); Y[i,j]=Float64(r[Symbol(yname)])
    end
    any(x -> !isfinite(x), Y) && error("Richards PINN currently requires a complete depth × time observation grid.")
    covs=strvec(jget(cfg,"covariates",String[])); C=zeros(length(covs),length(times))
    for (ci,nm) in enumerate(covs), (j,t) in enumerate(times)
        vals=Float64.(df[df[!,Symbol(tname)].==t,Symbol(nm)]);C[ci,j]=mean(vals)
    end
    raincol=jget(cfg,"rain_column",nothing); etcol=jget(cfg,"et_column",nothing)
    rainname=raincol===nothing ? nothing : findfirst(==(String(raincol)),covs)
    etname=etcol===nothing ? nothing : findfirst(==(String(etcol)),covs)
    raincol!==nothing && rainname===nothing && error("Rain column missing")
    etcol!==nothing && etname===nothing && error("ET column missing")
    function rain_at(t); rainname===nothing ? 0.0 : interp1(times,view(C,rainname,:),t)/10.0; end
    function et_at(t); etname===nothing ? 0.0 : interp1(times,view(C,etname,:),t)/10.0; end
    widths=vcat(depths[2]-depths[1],diff(depths))
    p0=[pars["theta_r"],pars["theta_s"],pars["alpha"],pars["n"],pars["Ks"]]
    function hydraulic(u,p)
        theta_r,theta_s,alpha,n,Ks = p
        0<=theta_r<theta_s<=1 && alpha>0 && n>1 && Ks>0 || error("Inadmissible hydraulic parameters")
        m=1-1/n
        Se=clamp.((u.-theta_r)./(theta_s-theta_r),1e-6,1-1e-6)
        h=-((Se.^(-1/m).-1).^(1/n))./alpha
        K=Ks.*sqrt.(Se).*(1 .- (1 .- Se.^(1/m)).^m).^2
        h,K
    end
    function richards(u,p,t)
        h,K=hydraulic(u,p)
        internal=0.5.*(K[1:end-1].+K[2:end]).*(1 .- diff(h)./diff(depths))
        q=vcat(rain_at(t),internal,K[end])
        sink=vcat(et_at(t),zeros(length(depths)-1))
        (q[1:end-1].-q[2:end].-sink)./widths
    end
    netflux(u,t)=rain_at(t)-et_at(t)-last(hydraulic(u,p0)[2])
    prob=ODEProblem(richards,vec(Y[:,1]),(times[1],times[end]),p0)
    hidden=intvec(jget(cfg,"hidden",[24,24]));rng=StableRNG(Int(jget(cfg,"seed",20260817)))
    chain=make_model(1,hidden,length(depths),"tanh"); ps,_=Lux.setup(rng,chain); opt=Optim.LBFGS(linesearch=LineSearches.BackTracking())
    W=fill(1/length(times),length(times));dataset=vcat([vec(Y[i,:]) for i in 1:size(Y,1)],[times,W])
    dt=length(times)>1 ? minimum(diff(times))/2 : 0.1
    estimate=Bool(jget(cfg,"estimate_parameters",false))
    estimate && error("Inverse PINN estimation is disabled until constrained parameter adapter is validated")
    strategy_name = String(jget(cfg,"strategy","weighted_interval"))
    ncoll = Int(jget(cfg,"collocation_points",500))
    strategy = strategy_name == "grid" ? NeuralPDE.GridTraining(dt) : NeuralPDE.WeightedIntervalTraining(fill(1/3,3),ncoll)
    alg=NeuralPDE.NNODE(chain,opt,ps;strategy=strategy,dataset=dataset,param_estim=estimate)
    sol=solve(prob,alg;verbose=false,abstol=1e-6,maxiters=Int(jget(cfg,"maxiters",1500)),saveat=times)
    pred=checked_trajectory(sol,length(depths),times)
    states=["theta_depth_"*replace(string(z),"."=>"_") for z in depths]
    pfit = p0
    diag=pinn_diagnostics(sol,prob,times,Y,pred,cfg;widths=widths,netflux=netflux,bounds=(p0[1],p0[2]))
    save_dynamic_outputs(outdir,times,states,Y,pred;diagnostics=diag)
    long=DataFrame(time=Float64[],depth=Float64[],observed=Float64[],predicted=Float64[])
    for j in eachindex(times),i in eachindex(depths);push!(long,(times[j],depths[i],Y[i,j],pred[i,j]));end
    CSV.write(joinpath(outdir,"predictions.csv"),long)
    CSV.write(joinpath(outdir,"parameters.csv"),DataFrame(parameter=["theta_r","theta_s","alpha","n","Ks"],value=pfit))
end

function pinn_runner(df,cfg,outdir)
    problem=String(jget(cfg,"problem"))
    problem=="richards_1d" && return richards_runner(df,cfg,outdir)
    tname=String(jget(cfg,"time")); yname=String(jget(cfg,"response"));sort!(df,Symbol(tname));times=Float64.(df[!,Symbol(tname)]);y=Float64.(df[!,Symbol(yname)])
    pobj=jget(cfg,"parameters");pars=Dict{String,Float64}();for (k,v) in pairs(pobj);pars[String(k)]=Float64(v);end
    if problem=="logistic_growth"
        p0=[pars["r"],pars["K"]]; f=(u,p,t)->[p[1]*u[1]*(1-u[1]/p[2])]
    elseif problem=="first_order_nutrient"
        p0=[pars["k"],pars["K"]]; f=(u,p,t)->[p[1]*(p[2]-u[1])]
    else
        error("Unsupported PINN problem template: $problem")
    end
    prob=ODEProblem(f,[y[1]],(times[1],times[end]),p0);hidden=intvec(jget(cfg,"hidden",[24,24]));chain=make_model(1,hidden,1,"tanh")
    rng=StableRNG(Int(jget(cfg,"seed",20260817))); ps,_=Lux.setup(rng,chain)
    opt=Optim.LBFGS(linesearch=LineSearches.BackTracking());W=fill(1/length(times),length(times));dataset=[y,times,W]
    dt=length(times)>1 ? minimum(diff(times))/2 : 0.1; estimate=Bool(jget(cfg,"estimate_parameters",false))
    estimate && error("Inverse PINN estimation is disabled until constrained parameter adapter is validated")
    strategy_name = String(jget(cfg,"strategy","weighted_interval"))
    ncoll = Int(jget(cfg,"collocation_points",500))
    strategy = strategy_name == "grid" ? NeuralPDE.GridTraining(dt) : NeuralPDE.WeightedIntervalTraining(fill(1/3,3),ncoll)
    alg=NeuralPDE.NNODE(chain,opt,ps;strategy=strategy,dataset=dataset,param_estim=estimate)
    sol=solve(prob,alg;verbose=false,abstol=1e-6,maxiters=Int(jget(cfg,"maxiters",1500)),saveat=times);pred=checked_trajectory(sol,1,times)
    pfit=p0
    pnames = problem=="logistic_growth" ? ["r","K"] : ["k","K"]
    diag=pinn_diagnostics(sol,prob,times,reshape(y,1,:),pred,cfg)
    save_dynamic_outputs(outdir,times,[yname],reshape(y,1,:),pred;parameters=DataFrame(parameter=pnames,value=pfit),diagnostics=diag)
end

function opfun(name)
    name=="+" && return +; name=="-" && return -; name=="*" && return *; name=="/" && return /
    error("Unsupported binary operator: $name")
end
function uopfun(name)
    name=="exp" && return exp; name=="log" && return log; name=="sqrt" && return sqrt; name=="sin" && return sin; name=="cos" && return cos
    error("Unsupported unary operator: $name")
end

function symbolic_runner(df,cfg,outdir)
    # The search is stochastic. Seed Julia's global RNG so the user-requested seed is
    # honored. Multithreaded evolutionary search can still show small platform-level
    # differences, so nlrFlow treats candidates as hypotheses that must be refitted.
    Random.seed!(Int(jget(cfg,"seed",20260817)))
    response=String(jget(cfg,"response"));preds=strvec(jget(cfg,"predictors"));X=permutedims(Matrix{Float64}(df[:,Symbol.(preds)]));y=Float64.(df[!,Symbol(response)])
    bin=[opfun(x) for x in strvec(jget(cfg,"binary_operators",["+","-","*","/"]))];un=[uopfun(x) for x in strvec(jget(cfg,"unary_operators",["exp","log","sqrt"]))]
    parmode=Symbol(String(jget(cfg,"parallelism","serial")));deterministic=Bool(jget(cfg,"deterministic",true))
    deterministic && parmode != :serial && error("deterministic symbolic search requires parallelism=:serial")
    options=SymbolicRegression.Options(binary_operators=bin,unary_operators=un,maxsize=Int(jget(cfg,"maxsize",18)),parsimony=1e-4,deterministic=deterministic)
    ntrain=Int(jget(cfg,"training_n",length(y)))
    3<=ntrain<=length(y) || error("Invalid symbolic training partition")
    nv=length(y)-ntrain
    hof=SymbolicRegression.equation_search(X[:,1:ntrain],y[1:ntrain];niterations=Int(jget(cfg,"niterations",200)),options=options,variable_names=preds,parallelism=parmode,verbosity=0,progress=false)
    dom=SymbolicRegression.calculate_pareto_frontier(hof);rows=NamedTuple[]
    for (i,member) in enumerate(dom)
        c=SymbolicRegression.compute_complexity(member,options);loss=member.loss;eq=SymbolicRegression.string_tree(member.tree,options;variable_names=preds)
        rmse=NaN; mae=NaN; nvalid=0; status=nv==0 ? "not_requested" : "failed"
        if nv>0
            try
                prediction,ok=SymbolicRegression.eval_tree_array(member.tree,X[:,ntrain+1:end],options)
                nvalid=length(prediction)==nv ? count(isfinite,prediction) : 0
                if ok && nvalid==nv
                    e=prediction-y[ntrain+1:end]; r=sqrt(mean(abs2,e)); a=mean(abs,e)
                    if isfinite(r) && isfinite(a)
                        rmse=r;mae=a;status="evaluated"
                    end
                end
            catch err
                err isa InterruptException && rethrow()
                @warn "Candidate validation failed" candidate=i exception=err
            end
        end
        push!(rows,(complexity=c,loss=loss,equation=eq,candidate_id=i,n_validation=nv,n_valid=nvalid,validation_rmse=rmse,validation_mae=mae,validation_status=status))
    end
    CSV.write(joinpath(outdir,"candidates.csv"),DataFrame(rows));CSV.write(joinpath(outdir,"summary.csv"),DataFrame(metric=["n_candidates"],value=[length(rows)]))
end

function control_runner(cfg,outdir)
    src=String(jget(cfg,"source_dir"));modelpath=joinpath(src,"model.jls");isfile(modelpath)||error("Saved SciML model was not found: $modelpath")
    sha_file(modelpath)==String(jget(cfg,"source_model_sha256")) || error("Source model hash mismatch")
    project=Base.active_project(); mf=project===nothing ? "" : joinpath(dirname(project),"Manifest.toml")
    isfile(mf) && sha_file(mf)==jget(cfg,"source_environment_sha256") && string(VERSION)==jget(cfg,"source_julia_version") || error("Source Julia environment mismatch or unavailable")
    sha_file(project)==jget(cfg,"source_project_sha256") && preferences_hash(project)==jget(cfg,"source_preferences_sha256") && sha_file(@__FILE__)==jget(cfg,"source_runner_sha256") || error("Source project, preferences or runner mismatch")
    b=deserialize(modelpath);mode=String(b["mode"]);model=b["model"];pfit=b["p"];st=b["st"];times=Float64.(b["times"]);states=String.(b["states"]);covs=String.(b["covariates"]);C=b["C"];u0=Float64.(b["u0"])
    control_name=String(jget(cfg,"control_covariate"));control_name in covs || error("control_covariate must be one of the covariates used during model training.")
    ctimes=floatvec(jget(cfg,"control_times"));lo=floatvec(jget(cfg,"lower"));up=floatvec(jget(cfg,"upper"));initial=floatvec(jget(cfg,"initial"));target=String(jget(cfg,"target_state"));idx=findfirst(==(target),states);idx===nothing&&error("target_state was not fitted.")
    penalty=Float64(jget(cfg,"input_penalty",0.01));scale=Float64(get(b,"neural_scale",1.0));kp=get(b,"known_parameters",Dict{String,Float64}());rhs=get(b,"known_rhs",String[])
    template=String(jget(b["config"],"template","generic"))
    function control_known(u,cov,kp,t)
        template=="fruit_growth" && return [kp["r"]*u[1]*(1-u[1]/kp["K"])*cov["soil_water_rel"]]
        template=="crop_growth_rue" && return [kp["RUE"]*cov["PAR_MJ_m2_d"]*exp(-((cov["temperature_C"]-kp["Topt"])/kp["Twidth"])^2)*cov["soil_water_rel"]-kp["respiration"]*u[1]]
        template=="nitrogen_uptake" && return [kp["vmax"]*u[2]/(kp["Km"]+u[2])*cov["soil_water_rel"],-kp["vmax"]*u[2]/(kp["Km"]+u[2])*cov["soil_water_rel"]]
        template=="soil_carbon" && return [-kp["k"]*u[1]*kp["Q10"]^((cov["temperature_C"]-20)/10)*cov["soil_water_rel"]]
        error("Unsupported control template")
    end
    times==floatvec(jget(cfg,"source_times")) || error("Source time grid mismatch")
    # Clip the exposure interval to the simulated horizon; discard inactive knots
    # from the solver so terminal-only values cannot affect integration.
    durations=max.(0.0,min.(vcat(ctimes[2:end],times[end]),times[end]).-max.(ctimes,times[1]))
    active=findall(>(0),durations); isempty(active)&&error("No active control interval")
    ac_times=max.(ctimes[active],times[1])
    function simulate(ctrl)
        function f!(du,u,p,t)
            cv=covdict(covs,times,C,t;override_name=control_name,override_times=ac_times,override_values=ctrl[active]);nn,_=model(nn_input(u,cv,covs,t),pfit,st)
            if mode=="ude";du .= control_known(u,cv,kp,t) .+ scale.*nn;else;du .= nn;end;nothing
        end
        prob=ODEProblem(f!,u0,(times[1],times[end]));sol=solve(prob,Tsit5();saveat=times,abstol=1e-7,reltol=1e-6,tstops=filter(t->times[1]<t<times[end],ac_times));checked_trajectory(sol,length(states),times)
    end
    objective(x)=begin pr=simulate(x); -pr[idx,end]+penalty*dot(x,durations) end
    baseline=objective(initial);isfinite(baseline)||error("Nonfinite initial objective")
    free=findall((durations .> 0) .& (lo .< up));best=copy(initial);status="fixed_schedule"
    function expand_control(x)
        z=copy(initial);z[free]=x;z
    end
    if !isempty(free)
        optf=OptimizationFunction((x,p)->objective(expand_control(x)));prob=OptimizationProblem(optf,initial[free],lb=lo[free],ub=up[free])
        sol=Optimization.solve(prob,Optim.NelderMead();maxiters=Int(jget(cfg,"maxiters",300)));status=check_optimizer(sol);best=expand_control(Float64.(sol.u))
    end
    all((lo .<= best) .& (best .<= up)) || error("Control bounds violated");pred=simulate(best)
    final_objective=-pred[idx,end]+penalty*dot(best,durations)
    isfinite(final_objective)&&final_objective<=baseline+1e-8*max(1,abs(baseline)) || error("Control objective worsened relative to initial schedule")
    CSV.write(joinpath(outdir,"control.csv"),DataFrame(time=ctimes,control=best,duration=durations,integrated_input=best.*durations));pd=DataFrame(time=times);for (i,stn) in enumerate(states);pd[!,Symbol(stn*"_predicted")]=vec(pred[i,:]);end;CSV.write(joinpath(outdir,"predictions.csv"),pd)
    CSV.write(joinpath(outdir,"summary.csv"),DataFrame(metric=["objective","terminal_target","integrated_control","initial_objective"],value=[final_objective,pred[idx,end],dot(best,durations),baseline]))
    CSV.write(joinpath(outdir,"optimizer_status.csv"),DataFrame(stage=["control"],retcode=[status]))
end

function main()
    length(ARGS)==5 || error("Usage: nlrflow_sciml_runner.jl MODE CONFIG_JSON INPUT_CSV|NONE OUTPUT_DIR RUN_ID")
    mode,config_path,input_path,outdir,run_id=ARGS;isdir(outdir)||error("Output directory not reserved");basename(outdir)==run_id||error("Run ID mismatch");cfg=JSON3.read(read(config_path,String));df=input_path=="NONE" ? DataFrame() : CSV.read(input_path,DataFrame)
    ch=sha_file(config_path);ih=input_path=="NONE" ? "NONE" : sha_file(input_path)
    isfile(joinpath(outdir,"manifest.json")) && error("Existing manifest")
    if mode=="neural_ode";train_neural_ode(df,cfg,outdir;ude=false)
    elseif mode=="ude";train_neural_ode(df,cfg,outdir;ude=true)
    elseif mode=="pinn";pinn_runner(df,cfg,outdir)
    elseif mode=="symbolic";symbolic_runner(df,cfg,outdir)
    elseif mode=="control";control_runner(cfg,outdir)
    else;error("Unsupported nlrFlow SciML mode: $mode")
    end
    names_allowed=["predictions.csv","training.csv","decomposition.csv","diagnostics.csv","summary.csv","parameters.csv","candidates.csv","design.csv","control.csv","model.jls","optimizer_status.csv"]
    files=Dict(n=>sha_file(joinpath(outdir,n)) for n in names_allowed if isfile(joinpath(outdir,n)))
    versions=Dict(info.name=>string(info.version) for info in values(Pkg.dependencies()) if info.version!==nothing)
    project=Base.active_project()
    env_manifest=project===nothing ? "" : joinpath(dirname(project),"Manifest.toml")
    manifest=Dict("schema"=>"nlrflow-bridge-1","run_id"=>run_id,"mode"=>mode,"status"=>"completed","config_sha256"=>ch,"input_sha256"=>ih,"runner_sha256"=>sha_file(@__FILE__),"files"=>files,"julia_version"=>string(VERSION),"threads"=>Threads.nthreads(),"packages"=>versions,"project"=>project,"environment_manifest_sha256"=>isfile(env_manifest) ? sha_file(env_manifest) : nothing,"environment_project_sha256"=>sha_file(project),"environment_preferences_sha256"=>preferences_hash(project))
    tmp=joinpath(outdir,"manifest.json.tmp")
    open(io->JSON3.write(io,manifest),tmp,"w")
    mv(tmp,joinpath(outdir,"manifest.json"))
end

abspath(PROGRAM_FILE)==abspath(@__FILE__) && main()
