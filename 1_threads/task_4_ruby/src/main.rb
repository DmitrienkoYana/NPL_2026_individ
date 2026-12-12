# frozen_string_literal: true

require 'optparse'
require 'thread'

# Collects byte size and line count for text files using a worker queue.
module FileStatistics
  DEFAULT_THREADS = 4

  def self.analyze_file(path)
    bytes = File.size(path)
    lines = 0
    File.open(path, 'rb') { |file| file.each_line { lines += 1 } }
    { name: File.basename(path), bytes: bytes, lines: lines }
  rescue SystemCallError, IOError => e
    { name: File.basename(path), error: "#{e.class}: #{e.message}" }
  end

  def self.run(directory, thread_count)
    raise ArgumentError, 'Количество потоков должно быть положительным' unless thread_count.positive?
    raise ArgumentError, 'Указанный путь не является каталогом' unless Dir.exist?(directory)

    files = Dir.children(directory).sort.filter_map do |name|
      path = File.join(directory, name)
      path if File.file?(path) && File.extname(name).downcase == '.txt'
    end

    if files.empty?
      puts 'В каталоге нет файлов .txt'
      return true
    end

    jobs = Queue.new
    results = Queue.new
    files.each { |file| jobs << file }
    workers_count = [thread_count, files.size].min
    workers_count.times { jobs << nil }

    workers = Array.new(workers_count) do
      Thread.new do
        loop do
          path = jobs.pop
          break if path.nil?

          results << analyze_file(path)
        end
      end
    end
    workers.each(&:join)

    records = files.size.times.map { results.pop }.sort_by { |record| record[:name] }
    puts "Каталог: #{File.expand_path(directory)}"
    puts "Потоков: #{workers_count}"
    puts format('%-30s %12s %12s', 'Файл', 'Байты', 'Строки')
    puts '-' * 58
    records.each do |record|
      if record[:error]
        puts "#{record[:name]} — ОШИБКА: #{record[:error]}"
      else
        puts format('%-30s %12d %12d', record[:name], record[:bytes], record[:lines])
      end
    end
    successful = records.reject { |record| record[:error] }
    puts '-' * 58
    puts "Успешно обработано: #{successful.size} из #{files.size}"
    puts "Всего байт: #{successful.sum { |record| record[:bytes] }}"
    puts "Всего строк: #{successful.sum { |record| record[:lines] }}"
    errors = records.size - successful.size
    puts "Ошибок чтения: #{errors}"
    errors.zero?
  end
end

if $PROGRAM_NAME == __FILE__
  options = { threads: FileStatistics::DEFAULT_THREADS }
  parser = OptionParser.new do |opts|
    opts.banner = 'Использование: ruby src/main.rb --dir ПАПКА [--threads N]'
    opts.on('--dir PATH', 'Каталог с текстовыми файлами') { |value| options[:dir] = value }
    opts.on('--threads N', Integer, 'Количество потоков (по умолчанию: 4)') { |value| options[:threads] = value }
    opts.on('-h', '--help', 'Показать помощь') { puts opts; exit 0 }
  end
  begin
    parser.parse!
    raise ArgumentError, 'Укажите каталог с помощью --dir' if options[:dir].nil?

    exit(FileStatistics.run(options[:dir], options[:threads]) ? 0 : 1)
  rescue OptionParser::ParseError, ArgumentError => e
    warn "Ошибка: #{e.message}"
    warn parser
    exit 2
  end
end
