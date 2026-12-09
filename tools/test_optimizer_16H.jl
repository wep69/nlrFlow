# Execute against the exact resolved project: julia --startup-file=no --project=... test_optimizer_16H.jl RUNNER_PATH
using Test
length(ARGS)==1 || error("Supply the installed or reviewed runner path")
include(abspath(ARGS[1]))
s=(u=[1.0],objective=0.5,retcode=SciMLBase.ReturnCode.Default)
@testset "Adam budget is not convergence" begin
    @test check_adam_budget(s,10,10,1.0,0.5,fill(0.5,10)) == ("Default","budget_completed_not_converged")
    @test_throws ErrorException check_adam_budget(s,9,10,1.0,0.5,fill(0.5,9))
    @test_throws ErrorException check_adam_budget(s,10,10,1.0,0.5,[0.5,NaN])
    @test_throws ErrorException check_adam_budget(s,10,10,0.1,0.5,fill(0.5,10))
    @test_throws ErrorException check_adam_budget(s,10,10,1.0,0.4,fill(0.5,10))
    @test_throws ErrorException check_adam_budget(s,10,10,1.0,0.5,fill(0.5,9))
end
