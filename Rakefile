require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

task default: :spec

namespace :version do
  desc "Bump patch version (x.y.Z)"
  task :bump_patch do
    bump_version(:patch)
  end

  desc "Bump minor version (x.Y.0)"
  task :bump_minor do
    bump_version(:minor)
  end

  desc "Bump major version (X.0.0)"
  task :bump_major do
    bump_version(:major)
  end

  def bump_version(level)
    version_file = "lib/compare_logs/version.rb"
    content = File.read(version_file)
    
    current_version = content.match(/VERSION = "(\d+)\.(\d+)\.(\d+)"/)[1..3].map(&:to_i)
    major, minor, patch = current_version
    
    new_version = case level
                  when :major
                    "#{major + 1}.0.0"
                  when :minor
                    "#{major}.#{minor + 1}.0"
                  when :patch
                    "#{major}.#{minor}.#{patch + 1}"
                  end
    
    new_content = content.gsub(/VERSION = "\d+\.\d+\.\d+"/, "VERSION = \"#{new_version}\"")
    File.write(version_file, new_content)
    
    puts "Version bumped from #{current_version.join('.')} to #{new_version}"
    puts "Don't forget to update CHANGELOG.md and commit the changes!"
  end
end

namespace :changelog do
  desc "Generate changelog from git commits"
  task :generate do
    generate_changelog
  end

  def generate_changelog
    require 'time'
    require_relative 'lib/compare_logs/version'
    
    version = CompareLogs::VERSION
    date = Time.now.strftime("%Y-%m-%d")
    
    changelog_file = "CHANGELOG.md"
    
    # Get commits since last tag (or all commits if no tags)
    last_tag = `git describe --tags --abbrev=0 2>/dev/null`.strip
    commit_range = last_tag.empty? ? "" : "#{last_tag}..HEAD"
    
    commits = `git log #{commit_range} --pretty=format:"%s" --reverse`.split("\n")
    
    if commits.empty?
      puts "No commits found to add to changelog"
      return
    end
    
    # Categorize commits
    added = []
    changed = []
    fixed = []
    other = []
    
    commits.each do |commit|
      case commit
      when /^(feat|add)/i
        added << commit.gsub(/^(feat|add):?\s*/i, '')
      when /^(fix|bugfix)/i
        fixed << commit.gsub(/^(fix|bugfix):?\s*/i, '')
      when /^(change|update|refactor)/i
        changed << commit.gsub(/^(change|update|refactor):?\s*/i, '')
      else
        other << commit
      end
    end
    
    # Build new entry
    new_entry = "\n## [#{version}] - #{date}\n\n"
    
    if added.any?
      new_entry += "### Added\n"
      added.each { |item| new_entry += "- #{item}\n" }
      new_entry += "\n"
    end
    
    if changed.any?
      new_entry += "### Changed\n"
      changed.each { |item| new_entry += "- #{item}\n" }
      new_entry += "\n"
    end
    
    if fixed.any?
      new_entry += "### Fixed\n"
      fixed.each { |item| new_entry += "- #{item}\n" }
      new_entry += "\n"
    end
    
    if other.any?
      new_entry += "### Other\n"
      other.each { |item| new_entry += "- #{item}\n" }
      new_entry += "\n"
    end
    
    # Read existing changelog
    if File.exist?(changelog_file)
      existing = File.read(changelog_file)
      # Insert new entry after the # Changelog header
      if existing =~ /^# Changelog\s*\n/
        updated = existing.sub(/^# Changelog\s*\n/, "# Changelog\n#{new_entry}")
      else
        updated = "# Changelog\n#{new_entry}#{existing}"
      end
    else
      updated = "# Changelog\n#{new_entry}"
    end
    
    File.write(changelog_file, updated)
    puts "Changelog updated with version #{version}"
    puts "Review CHANGELOG.md and commit the changes"
  end
end
