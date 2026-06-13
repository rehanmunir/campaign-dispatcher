class DispatchCampaignJob < ApplicationJob
  queue_as :default

  FAILURE_RATE = 0.15

  def perform(campaign)
    campaign.processing!

    # Only pick up recipients that haven't been processed yet, so a re-run after
    # a crash picks up where it left off instead of double-sending.
    campaign.recipients.queued.find_each do |recipient|
      simulate_send(recipient)
    rescue => e
      Rails.logger.error("DispatchCampaignJob: recipient #{recipient.id} failed - #{e.message}")
      recipient.failed!
    end

    campaign.completed!
  end

  private

  def simulate_send(recipient)
    sleep(dispatch_delay)
    Random.rand < failure_rate ? recipient.failed! : recipient.sent!
  end

  def dispatch_delay
    Rails.env.test? ? 0 : rand(1..3)
  end

  def failure_rate
    Rails.env.test? ? 0.0 : FAILURE_RATE
  end
end
