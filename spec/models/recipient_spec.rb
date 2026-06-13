require "rails_helper"

RSpec.describe Recipient, type: :model do
  describe "validations" do
    it "is valid with a name, email, and campaign" do
      expect(build(:recipient)).to be_valid
    end

    it "requires a name" do
      recipient = build(:recipient, name: nil)
      expect(recipient).not_to be_valid
      expect(recipient.errors[:name]).to include("can't be blank")
    end

    it "requires an email" do
      recipient = build(:recipient, email: nil)
      expect(recipient).not_to be_valid
      expect(recipient.errors[:email]).to include("can't be blank")
    end

    it "requires a campaign" do
      expect(build(:recipient, campaign: nil)).not_to be_valid
    end

    ["plainaddress", "@nodomain.com", "name@.com", "spaces here@example.com"].each do |bad_email|
      it "rejects the malformed email #{bad_email.inspect}" do
        expect(build(:recipient, email: bad_email)).not_to be_valid
      end
    end

    %w[jane@example.com a.b+tag@sub.domain.co].each do |good_email|
      it "accepts the well-formed email #{good_email.inspect}" do
        expect(build(:recipient, email: good_email)).to be_valid
      end
    end
  end

  describe "status enum" do
    it "defaults to queued" do
      expect(Recipient.new.status).to eq("queued")
    end

    it "exposes the three states" do
      expect(Recipient.statuses.keys).to contain_exactly("queued", "sent", "failed")
    end
  end

  describe "broadcasting" do
    it "broadcasts when the status changes" do
      recipient = create(:recipient)
      expect(recipient).to receive(:broadcast_status_change)
      recipient.sent!
    end

    it "does not broadcast when an unrelated attribute changes" do
      recipient = create(:recipient)
      expect(recipient).not_to receive(:broadcast_status_change)
      recipient.update!(name: "Renamed")
    end
  end
end
