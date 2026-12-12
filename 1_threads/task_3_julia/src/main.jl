include(joinpath(@__DIR__, "BisectionCore.jl"))
using .BisectionCore
using Printf

function print_result(index::Int, result::BisectionResult)
    id = result.task.id
    name = result.task.function_id

    if result.status == :ok
        @printf("%2d. %-3s %-13s КОРЕНЬ: % .10f | f(x): % .2e | итераций: %d\n",
                index, id, name, result.root, result.function_value,
                result.iterations)
    else
        println("$(lpad(string(index), 2)). $id $name — ОШИБКА: $(result.message)")
    end
end

function main(args::Vector{String})
    if length(args) != 1
        println(stderr, "Использование: julia --threads=4 src/main.jl data/tasks.tsv")
        return 1
    end

    tasks = try
        load_tasks(args[1])
    catch error
        println(stderr, "Ошибка входного файла: ", sprint(showerror, error))
        return 1
    end

    sequential = solve_sequential(tasks)
    parallel = solve_parallel(tasks)

    println("Параллельный поиск корней методом бисекции")
    println("Доступно потоков Julia: ", Threads.nthreads())
    println("Заданий: ", length(tasks))
    println(repeat("-", 92))

    for (index, result) in enumerate(parallel)
        print_result(index, result)
    end

    println(repeat("-", 92))
    println("Корни найдены: ", count(r -> r.status == :ok, parallel))
    println("Не выполнены: ", count(r -> r.status == :error, parallel))

    identical = same_results(sequential, parallel)
    println("Совпадение с последовательным расчётом: ", identical ? "ДА" : "НЕТ")
    return identical ? 0 : 1
end

exit(main(ARGS))
