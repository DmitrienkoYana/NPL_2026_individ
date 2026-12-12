-- Работа с журналом обслуживания велосипеда (без внешних библиотек).
local BikeLog = {}

local function trim(text)
    return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function valid_date(date)
    if type(date) ~= 'string' then return false end
    local ys, ms, ds = date:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    if not ys then return false end
    local y, m, d = tonumber(ys), tonumber(ms), tonumber(ds)
    if y < 1 or m < 1 or m > 12 then return false end
    local days = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
    if m == 2 and (y % 400 == 0 or (y % 4 == 0 and y % 100 ~= 0)) then
        days[2] = 29
    end
    return d >= 1 and d <= days[m]
end

local function valid_text(value, allow_empty)
    return type(value) == 'string'
       and (allow_empty or trim(value) ~= '')
       and not value:find('[\t\r\n]')
end

function BikeLog.validate_entry(entry)
    if type(entry) ~= 'table' then return false, 'запись должна быть таблицей' end
    if not valid_date(entry.date) then return false, 'неверная дата (нужен ГГГГ-ММ-ДД)' end
    if type(entry.km) ~= 'number' or entry.km < 0 or entry.km % 1 ~= 0
       or entry.km > 100000000 then
        return false, 'пробег должен быть неотрицательным целым числом'
    end
    if not valid_text(entry.kind, false) then return false, 'неверный вид обслуживания' end
    if not valid_text(entry.note, true) then return false, 'неверный комментарий' end
    return true
end

function BikeLog.add(entries, entry)
    local ok, reason = BikeLog.validate_entry(entry)
    if not ok then return false, reason end
    local previous = entries[#entries]
    if previous then
        if entry.date < previous.date then
            return false, 'дата не может быть раньше предыдущей записи'
        end
        if entry.km < previous.km then
            return false, 'показание одометра не может уменьшаться'
        end
    end
    entries[#entries + 1] = {
        date = entry.date, km = entry.km,
        kind = trim(entry.kind), note = entry.note
    }
    return true
end

local function split_row(line)
    return line:match('^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$')
end

function BikeLog.load(path, allow_missing)
    local file, error_text = io.open(path, 'r')
    if not file then
        if allow_missing and error_text and error_text:find('No such file', 1, true) then
            return {}
        end
        return nil, 'не удалось открыть файл: ' .. tostring(error_text)
    end
    local entries = {}
    local line_number = 0
    for line in file:lines() do
        line_number = line_number + 1
        line = line:gsub('\r$', '')
        if line ~= '' and line:sub(1, 1) ~= '#' then
            local date, km, kind, note = split_row(line)
            if not date then
                file:close()
                return nil, 'строка ' .. line_number .. ': ожидается 4 поля через TAB'
            end
            local ok, reason = BikeLog.add(entries, {
                date = date, km = tonumber(km), kind = kind, note = note
            })
            if not ok then
                file:close()
                return nil, 'строка ' .. line_number .. ': ' .. reason
            end
        end
    end
    file:close()
    return entries
end

function BikeLog.save(path, entries)
    local file, reason = io.open(path, 'w')
    if not file then return false, 'ошибка сохранения: ' .. tostring(reason) end
    file:write('# дата\tпробег_км\tвид_работ\tкомментарий\n')
    for _, entry in ipairs(entries) do
        file:write(string.format('%s\t%d\t%s\t%s\n',
            entry.date, entry.km, entry.kind, entry.note))
    end
    file:close()
    return true
end

function BikeLog.report(entries)
    local last_km = #entries > 0 and entries[#entries].km or 0
    local types = {}
    local intervals = {}
    local previous_type = {}
    for index, entry in ipairs(entries) do
        if index > 1 then
            intervals[#intervals + 1] = {
                from = entries[index - 1].date,
                to = entry.date,
                km = entry.km - entries[index - 1].km
            }
        end
        local info = types[entry.kind]
        if not info then
            info = {kind = entry.kind, intervals = {}}
            types[entry.kind] = info
        end
        if previous_type[entry.kind] then
            local prior = previous_type[entry.kind]
            info.intervals[#info.intervals + 1] = {
                from = prior.km, to = entry.km, km = entry.km - prior.km
            }
        end
        previous_type[entry.kind] = entry
        info.last_date = entry.date
        info.last_km = entry.km
        info.since_km = last_km - entry.km
    end
    local kinds = {}
    for kind in pairs(types) do kinds[#kinds + 1] = kind end
    table.sort(kinds)
    return {
        count = #entries,
        current_km = last_km,
        trip_km = #entries > 0 and last_km - entries[1].km or 0,
        kinds = kinds, types = types, intervals = intervals
    }
end

function BikeLog.format_list(entries)
    local rows = {'ЖУРНАЛ ОБСЛУЖИВАНИЯ', 'Дата       | Пробег | Вид работ | Комментарий'}
    if #entries == 0 then
        rows[#rows + 1] = 'Записей пока нет.'
    else
        for _, item in ipairs(entries) do
            rows[#rows + 1] = string.format('%s | %6d | %s | %s',
                item.date, item.km, item.kind, item.note)
        end
    end
    rows[#rows + 1] = 'Всего записей: ' .. #entries
    return table.concat(rows, '\n')
end

function BikeLog.format_report(entries)
    local result = BikeLog.report(entries)
    local rows = {
        'ОТЧЁТ ПО ПРОБЕГУ',
        'Записей: ' .. result.count,
        'Последний одометр: ' .. result.current_km .. ' км',
        'Пробег между первой и последней записью: ' .. result.trip_km .. ' км',
        '', 'ПОСЛЕДНЕЕ ОБСЛУЖИВАНИЕ КАЖДОГО ВИДА'
    }
    if result.count == 0 then rows[#rows + 1] = 'Нет данных.' end
    for _, kind in ipairs(result.kinds) do
        local info = result.types[kind]
        rows[#rows + 1] = string.format(
            '%s: %s, %d км; после обслуживания: %d км',
            kind, info.last_date, info.last_km, info.since_km)
    end
    rows[#rows + 1] = ''
    rows[#rows + 1] = 'ИНТЕРВАЛЫ МЕЖДУ СОСЕДНИМИ ЗАПИСЯМИ'
    if #result.intervals == 0 then rows[#rows + 1] = 'Нет пар записей.' end
    for _, item in ipairs(result.intervals) do
        rows[#rows + 1] = string.format('%s → %s: %d км', item.from, item.to, item.km)
    end
    rows[#rows + 1] = ''
    rows[#rows + 1] = 'ИНТЕРВАЛЫ МЕЖДУ ОБСЛУЖИВАНИЯМИ ОДНОГО ВИДА'
    local found = false
    for _, kind in ipairs(result.kinds) do
        for _, interval in ipairs(result.types[kind].intervals) do
            found = true
            rows[#rows + 1] = string.format('%s: %d → %d км (интервал %d км)',
                kind, interval.from, interval.to, interval.km)
        end
    end
    if not found then rows[#rows + 1] = 'Повторных обслуживаний нет.' end
    return table.concat(rows, '\n')
end

return BikeLog
