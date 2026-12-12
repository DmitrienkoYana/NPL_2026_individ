module BisectionCore

export BisectionTask, BisectionResult, load_tasks, bisect, solve_sequential,
       solve_parallel, same_results

# Набор функций задаётся прямо в программе, внешние пакеты не требуются.
const FUNCTIONS = Dict{String, Function}(
    "cubic"       => (x -> x^3 - x - 2),
    "cosminusx"   => (x -> cos(x) - x),
    "squareminus2" => (x -> x^2 - 2),
    "sinminus05"  => (x -> sin(x) - 0.5),
    "linear"      => (x -> x - 1),
)

const MAX_ITERATIONS = 256

struct BisectionTask
    id::String
    function_id::String
    left::Float64
    right::Float64
    epsilon::Float64
end

struct BisectionResult
    task::BisectionTask
    status::Symbol
    root::Union{Nothing, Float64}
    function_value::Union{Nothing, Float64}
    iterations::Int
    message::String
end

function failure(task::BisectionTask, message::String)
    return BisectionResult(task, :error, nothing, nothing, 0, message)
end

function success(task::BisectionTask, root::Float64, value::Float64,
                 iterations::Int)
    return BisectionResult(task, :ok, root, value, iterations, "корень найден")
end

function load_tasks(path::String)
    isfile(path) || throw(ArgumentError("файл не найден: $path"))
    tasks = BisectionTask[]
    ids = Set{String}()

    for (line_number, raw_line) in enumerate(eachline(path))
        line = strip(raw_line)
        (isempty(line) || startswith(line, "#")) && continue

        parts = strip.(split(line, '\t'; keepempty=true))
        length(parts) == 5 || throw(ArgumentError(
            "строка $line_number: ожидается 5 полей через табуляцию"))

        id, function_id = parts[1], parts[2]
        isempty(id) && throw(ArgumentError("строка $line_number: пустой id"))
        id in ids && throw(ArgumentError("строка $line_number: повтор id '$id'"))

        numbers = try
            parse.(Float64, parts[3:5])
        catch
            throw(ArgumentError(
                "строка $line_number: границы и точность должны быть числами"))
        end

        push!(tasks, BisectionTask(id, function_id, numbers...))
        push!(ids, id)
    end

    isempty(tasks) && throw(ArgumentError("файл не содержит заданий"))
    return tasks
end

function bisect(task::BisectionTask)
    a, b, eps = task.left, task.right, task.epsilon

    if !all(isfinite, (a, b, eps))
        return failure(task, "границы или точность не являются конечными числами")
    end
    a < b || return failure(task, "левая граница должна быть меньше правой")
    eps > 0 || return failure(task, "точность должна быть положительной")

    f = get(FUNCTIONS, task.function_id, nothing)
    f === nothing && return failure(task, "неизвестная функция: $(task.function_id)")

    fa, fb = f(a), f(b)
    all(isfinite, (fa, fb)) || return failure(task, "значение функции не конечно")

    fa == 0 && return success(task, a, fa, 0)
    fb == 0 && return success(task, b, fb, 0)

    if signbit(fa) == signbit(fb)
        return failure(task, "на концах отрезка нет смены знака")
    end

    for iteration in 1:MAX_ITERATIONS
        middle = a + (b - a) / 2
        fm = f(middle)
        isfinite(fm) || return failure(task, "значение функции не конечно")

        if abs(fm) <= eps || (b - a) / 2 <= eps
            return success(task, middle, fm, iteration)
        end

        if middle == a || middle == b
            return failure(task, "достигнута точность машинного представления")
        end

        if signbit(fa) != signbit(fm)
            b = middle
        else
            a, fa = middle, fm
        end
    end

    return failure(task, "превышен предел итераций")
end

function solve_sequential(tasks::Vector{BisectionTask})
    return [bisect(task) for task in tasks]
end

function solve_parallel(tasks::Vector{BisectionTask})
    results = Vector{BisectionResult}(undef, length(tasks))

    # Каждая итерация записывает только собственный индекс: гонок записи нет.
    Threads.@threads for i in eachindex(tasks)
        results[i] = bisect(tasks[i])
    end

    return results
end

function same_results(first::Vector{BisectionResult},
                      second::Vector{BisectionResult})
    length(first) == length(second) || return false

    return all(eachindex(first)) do i
        a, b = first[i], second[i]
        a.task.id == b.task.id && a.status == b.status &&
        a.root == b.root && a.function_value == b.function_value &&
        a.iterations == b.iterations && a.message == b.message
    end
end

end # module
