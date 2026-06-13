FactoryBot.define do
  factory :campaign do
    sequence(:title) { |n| "Campaign #{n}" }
    status { "pending" }

    # Campaigns require at least one recipient; build them by default.
    transient do
      recipients_count { 3 }
    end

    after(:build) do |campaign, evaluator|
      if campaign.recipients.empty?
        campaign.recipients = build_list(:recipient, evaluator.recipients_count, campaign: campaign)
      end
    end
  end
end
