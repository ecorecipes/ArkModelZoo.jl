using JET
using ArkModelZoo
using Test

@testset "JET static analysis" begin
    JET.test_package(ArkModelZoo; target_modules = (ArkModelZoo,), toplevel_logger = nothing)
end
