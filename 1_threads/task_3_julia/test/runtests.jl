using Test
include(joinpath(@__DIR__, "..", "src", "BisectionCore.jl"))
using .BisectionCore

const INPUT = joinpath(@__DIR__, "..", "data", "tasks.tsv")
const TASKS = load_tasks(INPUT)

@testset "1.3 — бисекция и потоки" begin
    @testset "Загрузка набора заданий" begin
        @test length(TASKS) == 12
        @test TASKS[1].id == "T01"
        @test TASKS[end].id == "T12"
    end

    @testset "Численные корни" begin
        expected = Dict(
            "T01" => 1.5213797068045676,
            "T02" => 0.7390851332151607,
            "T03" => sqrt(2.0),
            "T04" => pi / 6,
            "T06" => -sqrt(2.0),
        )
        results = solve_sequential(TASKS)
        for result in results
            if haskey(expected, result.task.id)
                @test result.status == :ok
                @test isapprox(result.root, expected[result.task.id]; atol=1e-7)
                @test abs(result.function_value) <= 1e-6
            end
        end
    end

    @testset "Корень на границе интервала" begin
        @test bisect(TASKS[7]).root == 1.0
        @test bisect(TASKS[7]).iterations == 0
        @test bisect(TASKS[8]).root == 1.0
        @test bisect(TASKS[8]).iterations == 0
    end

    @testset "Неподходящие интервалы и параметры" begin
        for index in 5:12
            if index in (6, 7, 8)
                continue
            end
            @test bisect(TASKS[index]).status == :error
        end
        @test occursin("смены знака", bisect(TASKS[5]).message)
        @test occursin("левая граница", bisect(TASKS[10]).message)
        @test occursin("точность", bisect(TASKS[11]).message)
        @test occursin("неизвестная функция", bisect(TASKS[12]).message)
    end

    @testset "Параллельные и последовательные результаты" begin
        sequential = solve_sequential(TASKS)
        parallel = solve_parallel(TASKS)
        @test same_results(sequential, parallel)
        @test count(r -> r.status == :ok, parallel) == 7
        @test count(r -> r.status == :error, parallel) == 5
    end

    @testset "Проверка ошибок входного файла" begin
        @test_throws ArgumentError load_tasks("/несуществующий_файл_1_3.tsv")
        mktemp() do path, io
            write(io, "T01\tcubic\tnot_a_number\t2\t1e-8\n")
            close(io)
            @test_throws ArgumentError load_tasks(path)
        end
        mktemp() do path, io
            write(io, "T01\tcubic\t1\t2\t1e-8\nT01\tcubic\t1\t2\t1e-8\n")
            close(io)
            @test_throws ArgumentError load_tasks(path)
        end
    end
end
