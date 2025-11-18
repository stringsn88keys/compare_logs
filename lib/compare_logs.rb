require_relative "compare_logs/version"

module CompareLogs
  class Error < StandardError; end

  class Comparator
    attr_reader :files

    # Default substitutions that are always applied
    DEFAULT_SUBSTITUTIONS = [
      [/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{7}/, 'BUILD_TIMESTAMP'],
      [/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z/, 'ISO8601_TIMESTAMP'],
      [/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{9} [-+]\d{4}/, 'INTERNAL_TIMESTAMP'],
      [/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}[-+]\d{2}:\d{2}/, 'INTERNAL_TIMESTAMP2'],
      [/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}/, 'INTERNAL_TIMESTAMP3'],
      [/\w{3}, \d{2} \w{3} \d{4} \d{2}:\d{2}:\d{2} GMT/, 'HTTP_DATE'],
      [/\d{14}/, 'INTEGER_TIMESTAMP'],
      [/\d{2}\/\d{2}\/\d{4} \d{1,2}:\d{2}:\d{2} [AP]M/, 'WINDOWS_TIMESTAMP'],
      [/\d{14}\.\d{4}/, 'BUILDLOG_TIMESTAMP'],
      [/ \d+\.\d+s/, ' SOME_TIMING'],
      [/\h{8}-\h{4}-\h{4}-\h{4}-\h{12}/, 'GUID'],
      [/\h{8}-\h{4}-\h{4}-\h{12}/, 'GUIDLIKE'],
      [/\d{8}-\d{5}-[[:alnum:]]{5,6}\./, 'DIRNAME.']
    ].freeze

    def initialize(args = [])
      @args = args
      @files = []
      @aggressive = false
      @ignore_versions = false
      @ignore_timings = false
      load_custom_substitutions
    end

    def run
      parse_arguments
      normalize_files
      if @aggressive
        remove_common_lines
      end
      launch_diff_viewer
    end

    private

    def parse_arguments
      # Check for --aggressive flag
      if @args.include?('--aggressive')
        @aggressive = true
        @args.delete('--aggressive')
      end

      # Check for --ignore-versions flag
      if @args.include?('--ignore-versions')
        @ignore_versions = true
        @args.delete('--ignore-versions')
      end

      # Check for --ignore-timings flag
      if @args.include?('--ignore-timings')
        @ignore_timings = true
        @args.delete('--ignore-timings')
      end

      if @args.empty? || @args.length > 2
        print_usage
        exit
      end

      if @args.first == "help"
        print_usage
        exit
      end

      @files = if @args.length <= 1
                 find_files_from_pattern
               else
                 @args
               end

      if @files.empty?
        puts "No files found to compare"
        exit 1
      end
    end

    def find_files_from_pattern
      glob_string = case @args[0]
                    when /\*/
                      @args[0]
                    when /actions/
                      "#{ENV['HOME']}/Downloads/logs_*/*#{@args[1]}*.txt"
                    else
                      "#{ENV['HOME']}/Downloads/*.log"
                    end

      Dir.glob(glob_string).sort { |a, b| File.ctime(a) <=> File.ctime(b) }.last(2).reverse
    end

    def normalize_files
      @files.each do |file|
        normalized_content = normalize_content(file)
        File.open("#{file}.modified", 'wt') do |f|
          f.puts normalized_content
        end
      end
    end

    def normalize_content(file)
      # Try reading with UTF-8 first, fall back to UTF-16LE if that fails
      content = begin
        File.read(file, encoding: 'UTF-8')
      rescue ArgumentError, Encoding::InvalidByteSequenceError, Encoding::UndefinedConversionError
        begin
          File.read(file, encoding: 'UTF-16LE:UTF-8')
        rescue ArgumentError, Encoding::InvalidByteSequenceError, Encoding::UndefinedConversionError
          # Last resort: read as binary and force UTF-8, replacing invalid bytes
          File.read(file, encoding: 'binary').force_encoding('UTF-8').scrub('?')
        end
      end
      
      # Ensure the content is valid UTF-8 before applying substitutions
      content = content.encode('UTF-8', invalid: :replace, undef: :replace, replace: '?')
      
      # Apply version substitution if --ignore-versions flag is set
      if @ignore_versions
        content = content.gsub(/\b\d+\.\d+\.\d+\b/, 'VERSION')
      end
      
      # Apply timing substitution if --ignore-timings flag is set
      if @ignore_timings
        # Match patterns like "1.234 seconds", "3.231322 minutes", "5 hours", etc.
        content = content.gsub(/\b\d+\.?\d*\s+(seconds?|minutes?|hours?|milliseconds?|ms)\b/i, 'TIMING')
      end
      
      # Apply all substitutions (default + custom)
      all_substitutions.each do |pattern, replacement|
        content = content.gsub(pattern, replacement)
      end
      
      content
    end

    def all_substitutions
      DEFAULT_SUBSTITUTIONS + @custom_substitutions
    end

    def load_custom_substitutions
      @custom_substitutions = []
      
      # Load config from ~/.compare_logs
      config_file = File.expand_path('~/.compare_logs')
      
      if File.exist?(config_file)
        File.readlines(config_file).each do |line|
          # Skip comments and empty lines
          line = line.strip
          next if line.empty? || line.start_with?('#')
          
          # Parse pattern|||replacement format
          pattern_str, replacement = line.split('|||', 2)
          next unless pattern_str && replacement
          
          begin
            pattern = Regexp.new(pattern_str.strip)
            @custom_substitutions << [pattern, replacement.strip]
          rescue RegexpError => e
            warn "Invalid regex pattern '#{pattern_str}': #{e.message}"
          end
        end
      end
    end

    def remove_common_lines
      return unless @files.length == 2
      
      # Read both modified files
      file1_path = "#{@files[0]}.modified"
      file2_path = "#{@files[1]}.modified"
      
      lines1 = File.readlines(file1_path)
      lines2 = File.readlines(file2_path)
      
      # Find common lines (lines that exist in both files)
      common_lines = lines1 & lines2
      
      if common_lines.empty?
        puts "No common lines found to remove"
        return
      end
      
      # Remove common lines from both files
      unique_lines1 = lines1 - common_lines
      unique_lines2 = lines2 - common_lines
      
      # Write back the filtered content
      File.write(file1_path, unique_lines1.join)
      File.write(file2_path, unique_lines2.join)
      
      puts "Aggressive mode: Removed #{common_lines.length} common lines"
    end

    def launch_diff_viewer
      modified_files = @files.map { |f| "\"#{f}.modified\"" }.join(' ')
      system("gvimdiff #{modified_files}")
    end

    def print_usage
      puts "Usage:"
      puts "  compare_logs [OPTIONS] actions ubuntu-2004"
      puts "  compare_logs [OPTIONS] file1.log file2.log"
      puts "  compare_logs [OPTIONS]                      # for Downloads/*.log"
      puts "  compare_logs help                           # show this help"
      puts ""
      puts "Options:"
      puts "  --aggressive       Remove all lines that are identical in both files after normalization"
      puts "  --ignore-versions  Normalize x.y.z version strings to VERSION"
      puts "  --ignore-timings   Normalize timing strings (e.g., '1.234 seconds') to TIMING"
    end
  end
end
