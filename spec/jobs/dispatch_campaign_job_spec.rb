require "rails_helper"

RSpec.describe DispatchCampaignJob, type: :job do
  subject(:dispatch) { described_class.perform_now(campaign) }

  let(:campaign) { create(:campaign, recipients_count: 4) }

  it "marks the campaign completed when finished" do
    dispatch
    expect(campaign.reload).to be_completed
  end

  it "transitions through processing before completing" do
    expect(campaign).to receive(:processing!).ordered.and_call_original
    expect(campaign).to receive(:completed!).ordered.and_call_original
    dispatch
  end

  it "moves every queued recipient out of the queued state" do
    dispatch
    expect(campaign.recipients.reload).to all(satisfy { |r| r.sent? || r.failed? })
    expect(campaign.recipients.queued).to be_empty
  end

  context "when sends succeed (test env failure rate is 0)" do
    it "marks all recipients as sent" do
      dispatch
      expect(campaign.recipients.reload.map(&:status)).to all(eq("sent"))
    end
  end

  context "when a send fails" do
    it "marks recipients as failed without aborting the run" do
      allow_any_instance_of(described_class).to receive(:failure_rate).and_return(1.0)

      dispatch

      expect(campaign.reload).to be_completed
      expect(campaign.recipients.reload.map(&:status)).to all(eq("failed"))
    end
  end

  context "when updating one recipient raises" do
    it "isolates the failure, marks that recipient failed, and finishes" do
      recipients = campaign.recipients.to_a
      boom = recipients.first
      call_count = 0

      allow_any_instance_of(described_class).to receive(:simulate_send) do |_job, recipient|
        call_count += 1
        raise "provider exploded" if recipient == boom

        recipient.sent!
      end

      dispatch

      expect(call_count).to eq(recipients.size)
      expect(boom.reload).to be_failed
      expect(campaign.reload).to be_completed
    end
  end

  context "when some recipients were already sent" do
    it "only touches the ones still queued" do
      already_sent = campaign.recipients.first
      already_sent.sent!

      dispatch

      expect(already_sent.reload).to be_sent
      expect(campaign.recipients.where(status: "queued")).to be_empty
      expect(campaign.recipients.sent.count).to eq(4)
    end
  end

  context "with nothing left to send" do
    it "still completes the campaign" do
      campaign.recipients.update_all(status: "sent")
      dispatch
      expect(campaign.reload).to be_completed
    end
  end

  it "runs on the default queue" do
    expect(described_class.new.queue_name).to eq("default")
  end
end
