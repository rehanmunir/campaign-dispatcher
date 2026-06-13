RSpec.configure do |config|
  config.include ActiveJob::TestHelper

  # The suite runs jobs inline by default. Tag an example with
  # `:test_queue_adapter` when it needs to assert enqueuing instead of running.
  config.around(:each, :test_queue_adapter) do |example|
    original = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    example.run
    ActiveJob::Base.queue_adapter = original
  end
end
