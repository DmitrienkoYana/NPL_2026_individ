# frozen_string_literal: true

require 'minitest/autorun'
require 'tmpdir'
require 'open3'

class FileStatsTest < Minitest::Test
  SCRIPT = File.expand_path('../src/main.rb', __dir__)

  def test_multithreaded_and_single_threaded_results_match
    Dir.mktmpdir do |dir|
      File.binwrite(File.join(dir, 'a.txt'), "one\ntwo\n")
      File.binwrite(File.join(dir, 'b.TXT'), 'last line without newline')
      File.binwrite(File.join(dir, 'c.txt'), '')
      File.binwrite(File.join(dir, 'ignored.csv'), 'not counted')
      one, err1, s1 = Open3.capture3('ruby', SCRIPT, '--dir', dir, '--threads', '1')
      many, err2, s2 = Open3.capture3('ruby', SCRIPT, '--dir', dir, '--threads', '3')
      one.force_encoding(Encoding::UTF_8)
      many.force_encoding(Encoding::UTF_8)
      assert s1.success?, err1
      assert s2.success?, err2
      assert_includes one, 'Всего строк: 3'
      assert_includes one, 'Успешно обработано: 3 из 3'
      assert_includes many, 'Всего строк: 3'
      # Thread counts differ, but the sorted results and statistics must not.
      assert_equal one.lines.reject { |x| x.start_with?('Потоков:') }, many.lines.reject { |x| x.start_with?('Потоков:') }
    end
  end

  def test_missing_directory_reports_error
    _out, err, status = Open3.capture3('ruby', SCRIPT, '--dir', '/hopefully/not/a/real/path')
    err.force_encoding(Encoding::UTF_8)
    refute status.success?
    assert_includes err, 'не является каталогом'
  end

  def test_invalid_thread_count_reports_error
    Dir.mktmpdir do |dir|
      _out, err, status = Open3.capture3('ruby', SCRIPT, '--dir', dir, '--threads', '0')
      err.force_encoding(Encoding::UTF_8)
      refute status.success?
      assert_includes err, 'должно быть положительным'
    end
  end

  def test_empty_directory
    Dir.mktmpdir do |dir|
      out, err, status = Open3.capture3('ruby', SCRIPT, '--dir', dir)
      out.force_encoding(Encoding::UTF_8)
      assert status.success?, err
      assert_includes out, 'нет файлов .txt'
    end
  end
end
