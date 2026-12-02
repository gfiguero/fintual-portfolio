require "rake/testtask"

Rake::TestTask.new do |t|
  t.libs = %w[lib evals test]
  t.pattern = "test/*_test.rb"
end

task default: :test
