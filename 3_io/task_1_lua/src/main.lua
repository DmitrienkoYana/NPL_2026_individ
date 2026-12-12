-- Запускать из папки task_1_lua.
local script_dir = (arg[0] or ''):match('^(.*[/\\])') or './'
package.path = script_dir .. '?.lua;' .. package.path
local log = require('bike_log')

local function usage()
    print('Журнал обслуживания велосипеда — Lua')
    print('Команды:')
    print('  lua src/main.lua list data/sample_log.tsv')
    print('  lua src/main.lua report data/sample_log.tsv')
    print('  lua src/main.lua add output/demo.tsv 2026-05-12 1300 смазка_цепи "После дождя"')
    print('  lua src/main.lua menu output/demo.tsv')
end

local function read_or_error(path, allow_missing)
    local entries, reason = log.load(path, allow_missing)
    if not entries then error(reason, 0) end
    return entries
end

local function add_record(path, date, km, kind, note)
    local entries = read_or_error(path, true)
    local ok, reason = log.add(entries, {
        date = date, km = tonumber(km), kind = kind, note = note
    })
    if not ok then error(reason, 0) end
    local saved, saving_error = log.save(path, entries)
    if not saved then error(saving_error, 0) end
    print('Запись добавлена: ' .. date .. ', ' .. km .. ' км, ' .. kind)
end

local function ask(prompt)
    io.write(prompt)
    return io.read('*l')
end

local function menu(path)
    while true do
        print('\nЖУРНАЛ ВЕЛОСИПЕДА')
        print('1 — добавить обслуживание')
        print('2 — показать журнал')
        print('3 — отчёт по пробегу')
        print('0 — выход')
        local command = ask('Выбор: ')
        if command == '0' or command == nil then
            print('Работа завершена.')
            break
        elseif command == '1' then
            local date = ask('Дата (ГГГГ-ММ-ДД): ')
            local km = ask('Пробег (км): ')
            local kind = ask('Вид работ: ')
            local note = ask('Комментарий: ')
            if not (date and km and kind and note) then break end
            local ok, message = pcall(add_record, path, date, km, kind, note)
            if not ok then print('Ошибка: ' .. tostring(message)) end
        elseif command == '2' or command == '3' then
            local ok, message = pcall(function()
                local entries = read_or_error(path, true)
                if command == '2' then print(log.format_list(entries))
                else print(log.format_report(entries)) end
            end)
            if not ok then print('Ошибка: ' .. tostring(message)) end
        else
            print('Неизвестная команда.')
        end
    end
end

local function main(args)
    local command, path = args[1], args[2]
    if command == 'help' or command == '--help' then usage(); return end
    if not command or not path then usage(); error('укажите команду и путь к журналу', 0) end
    if command == 'list' then
        print(log.format_list(read_or_error(path, false)))
    elseif command == 'report' then
        print(log.format_report(read_or_error(path, false)))
    elseif command == 'add' then
        if #args ~= 6 then usage(); error('для add нужно 4 поля записи', 0) end
        add_record(path, args[3], args[4], args[5], args[6])
    elseif command == 'menu' then
        menu(path)
    else
        usage()
        error('неизвестная команда: ' .. command, 0)
    end
end

local ok, reason = pcall(main, arg)
if not ok then
    io.stderr:write('Ошибка: ' .. tostring(reason) .. '\n')
    os.exit(1)
end
