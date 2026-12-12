package.path = 'src/?.lua;' .. package.path
local bike = require('bike_log')
local count, passed = 0, 0

local function test(label, action)
    count = count + 1
    local ok, message = pcall(action)
    if not ok then
        io.stderr:write('FAIL: ' .. label .. ' — ' .. tostring(message) .. '\n')
        os.exit(1)
    end
    passed = passed + 1
    print('OK: ' .. label)
end

local function equal(actual, expected)
    assert(actual == expected, 'ожидалось ' .. tostring(expected) .. ', получено ' .. tostring(actual))
end

local function entry(date, km, kind, note)
    return {date = date, km = km, kind = kind or 'осмотр', note = note or ''}
end

local function rejects(record)
    local ok = bike.validate_entry(record)
    assert(not ok)
end

local function example()
    local rows, reason = bike.load('data/sample_log.tsv')
    assert(rows, reason)
    return rows
end

test('загрузка восьми записей из TSV', function() equal(#example(), 8) end)
test('дата первой записи', function() equal(example()[1].date, '2026-01-10') end)
test('пробег последней записи', function() equal(example()[8].km, 1120) end)
test('корректная запись', function() assert(bike.validate_entry(entry('2026-04-30', 1150))) end)
test('високосная дата 2024-02-29', function() assert(bike.validate_entry(entry('2024-02-29', 0))) end)
test('не существует 2026-02-29', function() rejects(entry('2026-02-29', 0)) end)
test('не существует 2026-04-31', function() rejects(entry('2026-04-31', 0)) end)
test('неверный формат даты', function() rejects(entry('26.04.2026', 0)) end)
test('отрицательный пробег запрещён', function() rejects(entry('2026-05-01', -1)) end)
test('дробный пробег запрещён', function() rejects(entry('2026-05-01', 1.5)) end)
test('текст вместо пробега запрещён', function() rejects(entry('2026-05-01', '120')) end)
test('пустой вид работы запрещён', function() rejects(entry('2026-05-01', 2, '')) end)
test('табуляция в комментарии запрещена', function() rejects(entry('2026-05-01', 2, 'осмотр', 'a\tb')) end)
test('строка перевода в комментарии запрещена', function() rejects(entry('2026-05-01', 2, 'осмотр', 'a\nb')) end)
test('неубывающий одометр', function()
    local items = {entry('2026-03-01', 100)}
    local ok = bike.add(items, entry('2026-03-02', 90))
    assert(not ok); equal(#items, 1)
end)
test('дата не может идти назад', function()
    local items = {entry('2026-03-01', 100)}
    local ok = bike.add(items, entry('2026-02-01', 110))
    assert(not ok); equal(#items, 1)
end)
test('в один день допускается обслуживание нескольких видов', function()
    local items = {entry('2026-03-01', 100)}
    assert(bike.add(items, entry('2026-03-01', 100, 'смазка_цепи')))
    equal(#items, 2)
end)
test('новая запись добавляется в конец', function()
    local items = example()
    assert(bike.add(items, entry('2026-05-01', 1180, 'осмотр', 'Повторная проверка')))
    equal(#items, 9); equal(items[9].km, 1180)
end)
test('отчёт содержит 8 записей', function() equal(bike.report(example()).count, 8) end)
test('пробег по журналу 1120 км', function() equal(bike.report(example()).trip_km, 1120) end)
test('после смазки цепи 210 км', function()
    equal(bike.report(example()).types['смазка_цепи'].since_km, 210)
end)
test('после регулировки тормозов 340 км', function()
    equal(bike.report(example()).types['регулировка_тормозов'].since_km, 340)
end)
test('интервал между смазками 380 км', function()
    equal(bike.report(example()).types['смазка_цепи'].intervals[1].km, 380)
end)
test('интервал между смазками 410 км', function()
    equal(bike.report(example()).types['смазка_цепи'].intervals[2].km, 410)
end)
test('интервалы между соседними записями — 7', function()
    equal(#bike.report(example()).intervals, 7)
end)
test('виды работ упорядочены', function()
    local kinds = bike.report(example()).kinds
    for i = 2, #kinds do assert(kinds[i - 1] < kinds[i]) end
end)
test('текстовый отчёт содержит последнее обслуживание', function()
    assert(bike.format_report(example()):find('210 км', 1, true))
end)
test('текстовый список содержит дату и вид работ', function()
    local s = bike.format_list(example())
    assert(s:find('2026-04-25', 1, true))
    assert(s:find('осмотр', 1, true))
end)
test('сохранение и повторное чтение TSV', function()
    local file = os.tmpname()
    local ok, why = bike.save(file, example())
    assert(ok, why)
    local rows, err = bike.load(file)
    os.remove(file)
    assert(rows, err)
    equal(#rows, 8); equal(rows[7].kind, 'смазка_цепи')
end)
test('ошибка: неверная строка TSV', function()
    local file = os.tmpname()
    local output = assert(io.open(file, 'w'))
    output:write('incorrect format\n'); output:close()
    local rows, reason = bike.load(file)
    os.remove(file)
    assert(not rows and reason:find('строка 1', 1, true))
end)
test('пустой список обрабатывается', function()
    local report = bike.report({})
    equal(report.count, 0)
    equal(report.current_km, 0)
end)
test('неизвестный файл вызывает ошибку', function()
    local file = os.tmpname() .. '_not_found'
    local rows, reason = bike.load(file)
    assert(not rows and type(reason) == 'string')
end)

print(string.format('ИТОГО: %d из %d тестов пройдено', passed, count))
