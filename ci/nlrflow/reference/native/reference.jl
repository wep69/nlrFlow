# Independent Julia reference only; standard library, no nlrFlow calls.
length(ARGS)==1 || error("Usage: julia --project=. native/reference.jl NEW_output_directory")
out=ARGS[1]; ispath(out) && error("Output exists"); mkpath(out)
function model(n,b,x)
 if n=="Lanczos3"
   e=exp.(-x .* b[2:2:6]); return vcat(sum(e .* b[1:2:5]),vec(permutedims(hcat(e,-x .* e .* b[1:2:5]))))
 elseif n=="BoxBOD"
   u=-expm1(-b[2]*x); return [b[1]*u,u,b[1]*x*exp(-b[2]*x)]
 elseif n=="Rat43"
   z=b[2]-b[3]*x; l=max(0,z)+log1p(exp(-abs(z))); u=exp(-l/b[4]); v=b[1]*u; s=exp(-max(0,-z))/(1+exp(-abs(z))); return [v,u,-v*s/b[4],v*s*x/b[4],v*l/b[4]^2]
 elseif n=="Misra1b"
   a=b[2]*x/2; u=-expm1(-2*log1p(a)); return [b[1]*u,u,b[1]*x/(1+a)^3]
 end
 error("Unknown model")
end
open(joinpath(out,"actual.csv"),"w") do io
 println(io,"dataset,point,observation,quantity,parameter,actual")
 for l in Iterators.drop(eachline("fixtures/points.csv"),1)
  r=split(l,','); n=r[1]; x=parse(Float64,r[4]); p=parse(Int,r[5]); b=parse.(Float64,r[6:5+p]); v=model(n,b,x)
  for k in 0:p
   println(io,join((r[1],r[2],r[3],k==0 ? "prediction" : "jacobian",k,v[k+1]),','))
  end
 end
end
open(joinpath(out,"ode.csv"),"w") do io
 println(io,"a,b,t,actual_1,actual_2")
 for l in Iterators.drop(eachline("fixtures/ode_checks.csv"),1)
  r=split(l,','); a,b,t=parse.(Float64,r[1:3]); g=abs(b-a); u=exp(-a*t); v=g==0 ? a*t*u : -a*exp(-min(a,b)*t)*expm1(-g*t)/g
  println(io,join((a,b,t,u,v),','))
 end
end
# Gaussian log tails require independent implementation; optional StatsFuns, no fallback.
if Base.find_package("StatsFuns") !== nothing
 @eval import StatsFuns
 open(joinpath(out,"tails.csv"),"w") do io
  println(io,"z,actual")
  for l in Iterators.drop(eachline("fixtures/tail_checks.csv"),1)
   z=parse(Float64,split(l,',')[1]); println(io,"$z,$(StatsFuns.normlogcdf(z))")
  end
 end
end
open(joinpath(out,"sessionInfo.txt"),"w") do io
 println(io,"Independent Julia reference, VERSION=",VERSION," project=",Base.active_project())
end
