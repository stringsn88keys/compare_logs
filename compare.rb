def usage
  puts "ruby compare.rb actions ubuntu-2004"
  puts "ruby compare.rb # for Downloads/*.log"
end

if ARGV.length == 0 || ARGV.length > 2
  usage
  exit
end

if ARGV.length <= 1
  glob_string = case ARGV[0]
                when "help"
                  usage
                  exit
                when /\*/
                  ARGV[0]
                when /actions/
                  "#{ENV['HOME']}/Downloads/logs_*/*#{ARGV[1]}*.txt"
                else
                  "#{ENV['HOME']}/Downloads/*.log"
                end
  list_of_files = Dir.glob(glob_string).sort { |a,b| File.ctime(a) <=> File.ctime(b) }.last(2).reverse
else
  list_of_files = [*ARGV]
end

def sub_out(file)
  File.read(file)
    .gsub(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{7}/,'BUILD_TIMESTAMP')
    .gsub(/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{9} [-+]\d{4}/,'INTERNAL_TIMESTAMP')
    .gsub(/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}[-+]\d{2}:\d{2}/,'INTERNAL_TIMESTAMP2')
    .gsub(/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}/,'INTERNAL_TIMESTAMP3')
    .gsub(/\d{14}/,'INTEGER_TIMESTAMP')
    .gsub(/\d{2}\/\d{2}\/\d{4} \d{1,2}:\d{2}:\d{2} [AP]M/, 'WINDOWS_TIMESTAMP')
    .gsub(/\d{14}\.\d{4}/,'BUILDLOG_TIMESTAMP')
    .gsub(/ \d+\.\d+s/, ' SOME_TIMING')
    .gsub(/\h{8}-\h{4}-\h{4}-\h{4}-\h{12}/, 'GUID')
    .gsub(/\h{8}-\h{4}-\h{4}-\h{12}/, 'GUIDLIKE')
    .gsub(/C:\\Users\\buildkite-agent.*source.wxs/, 'BUILDKITEPATH')
    .gsub(/\d{8}-\d{5}-[[:alnum:]]{5,6}\./,'DIRNAME.')
end

list_of_files.each do |file|
  File.open(file + '.modified', 'wt') do |f|
    f.puts sub_out(file)
  end
end

system("gvimdiff #{list_of_files.map {|f| "\"#{f}.modified\""}.join(' ')}")
