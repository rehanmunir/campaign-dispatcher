require "rails_helper"

RSpec.describe Campaign, type: :model do
  describe "validations" do
    it "is valid with a title and at least one recipient" do
      expect(build(:campaign)).to be_valid
    end

    it "requires a title" do
      campaign = build(:campaign, title: nil)
      expect(campaign).not_to be_valid
      expect(campaign.errors[:title]).to include("can't be blank")
    end

    it "requires at least one recipient" do
      campaign = build(:campaign, recipients_count: 0)
      expect(campaign).not_to be_valid
      expect(campaign.errors[:recipients]).to include("can't be blank")
    end
  end

  describe "status enum" do
    it "defaults to pending" do
      expect(Campaign.new.status).to eq("pending")
    end

    it "exposes the three states" do
      expect(Campaign.statuses.keys).to contain_exactly("pending", "processing", "completed")
    end

    it "supports bang transitions" do
      campaign = create(:campaign)
      campaign.processing!
      expect(campaign).to be_processing
      campaign.completed!
      expect(campaign).to be_completed
    end
  end

  describe "associations" do
    it "destroys its recipients when destroyed" do
      campaign = create(:campaign, recipients_count: 3)
      expect { campaign.destroy }.to change(Recipient, :count).by(-3)
    end
  end

  describe "nested recipient attributes" do
    it "creates recipients from nested attributes" do
      campaign = Campaign.create!(
        title: "Nested",
        recipients_attributes: [{ name: "Ada", email: "ada@example.com" }]
      )
      expect(campaign.recipients.pluck(:name)).to eq(["Ada"])
    end

    it "ignores rows where both name and email are blank" do
      campaign = Campaign.create!(
        title: "Nested",
        recipients_attributes: [
          { name: "Ada", email: "ada@example.com" },
          { name: "", email: "" }
        ]
      )
      expect(campaign.recipients.count).to eq(1)
    end

    it "still validates a partially-filled row" do
      campaign = Campaign.new(
        title: "Nested",
        recipients_attributes: [{ name: "Ada", email: "" }]
      )
      expect(campaign).not_to be_valid
    end

    it "removes a recipient flagged with _destroy" do
      campaign = create(:campaign, recipients_count: 2)
      target = campaign.recipients.first

      campaign.update!(recipients_attributes: [{ id: target.id, _destroy: "1" }])

      expect(campaign.recipients.reload).not_to include(target)
    end
  end

  describe "progress helpers" do
    let(:campaign) { create(:campaign, recipients_count: 5) }

    before do
      recipients = campaign.recipients.to_a
      recipients[0].sent!
      recipients[1].sent!
      recipients[2].failed!
    end

    it "counts sent, failed, and processed recipients" do
      expect(campaign.sent_count).to eq(2)
      expect(campaign.failed_count).to eq(1)
      expect(campaign.processed_count).to eq(3)
      expect(campaign.total_count).to eq(5)
    end

    it "reports progress as a rounded percentage" do
      expect(campaign.progress_percent).to eq(60)
    end

    it "is 0% when there are no recipients" do
      expect(Campaign.new.progress_percent).to eq(0)
    end

    it "is 100% once every recipient is processed" do
      campaign.recipients.queued.each(&:sent!)
      expect(campaign.progress_percent).to eq(100)
    end
  end

  describe "broadcasting" do
    it "broadcasts progress when its status changes" do
      campaign = create(:campaign)
      expect(campaign).to receive(:broadcast_progress)
      campaign.update!(status: "processing")
    end

    it "does not broadcast when an unrelated attribute changes" do
      campaign = create(:campaign)
      expect(campaign).not_to receive(:broadcast_progress)
      campaign.update!(title: "Renamed")
    end
  end
end
