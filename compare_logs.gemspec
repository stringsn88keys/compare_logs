require_relative 'lib/compare_logs/version'

Gem::Specification.new do |spec|
  spec.name          = "compare_logs"
  spec.version       = CompareLogs::VERSION
  spec.authors       = ["Thomas Powell"]
  spec.email         = ["twilliampowell@gmail.com"]

  spec.summary       = "A tool to compare log files with timestamp normalization"
  spec.description   = "CompareLogs helps you compare log files by normalizing timestamps, GUIDs, and other variable data, then opening them in a diff viewer."
  spec.homepage      = "https://github.com/stringsn88keys/compare_logs"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.6.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/yourusername/compare_logs"
  spec.metadata["changelog_uri"] = "https://github.com/yourusername/compare_logs/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  spec.files = Dir["{lib,exe}/**/*", "*.md", "*.txt", "*.gemspec", "Gemfile", "Rakefile"]
  
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Runtime dependencies
  spec.add_dependency "dotenv", "~> 2.8"

  # Development dependencies
  spec.add_development_dependency "bundler", "~> 2.0"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
end
