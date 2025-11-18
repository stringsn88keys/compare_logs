require_relative "compare_logs/version"
require "dotenv"

module CompareLogs
  class Error < StandardError; end

  class Comparator
    attr_reader :files

    # Default substitutions that are always applied
    DEFAULT_SUBSTITUTIONS = [
      [/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{7}/, 'BUILD_TIMESTAMP'],
      [/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{9} [-+]\d{4}/, 'INTERNAL_TIMESTAMP'],
      [/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}[-+]\d{2}:\d{2}/, 'INTERNAL_TIMESTAMP2'],
      [/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}/, 'INTERNAL_TIMESTAMP3'],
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
      load_custom_substitutions
    end

    def run
      parse_arguments
      normalize_files
      launch_diff_viewer
    end

    private

    def parse_arguments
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
      content = File.read(file)
      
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
      
      # Try to load .env file from current directory or gem root
      [Dir.pwd, File.expand_path('../..', __dir__)].each do |dir|
        env_file = File.join(dir, '.env')
        if File.exist?(env_file)
          Dotenv.load(env_file)
          break
        end
      end

      # Parse COMPARE_LOGS_SUBSTITUTIONS if present
      if ENV['COMPARE_LOGS_SUBSTITUTIONS'] && !ENV['COMPARE_LOGS_SUBSTITUTIONS'].empty?
        ENV['COMPARE_LOGS_SUBSTITUTIONS'].split(',').each do |sub|
          pattern_str, replacement = sub.split('|||', 2)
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

    def launch_diff_viewer
      modified_files = @files.map { |f| "\"#{f}.modified\"" }.join(' ')
      system("gvimdiff #{modified_files}")
    end

    def print_usage
      puts "Usage:"
      puts "  compare_logs actions ubuntu-2004"
      puts "  compare_logs                      # for Downloads/*.log"
      puts "  compare_logs help                 # show this help"
    end
  end
end
