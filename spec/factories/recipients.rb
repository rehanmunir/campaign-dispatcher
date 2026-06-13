FactoryBot.define do
  factory :recipient do
    campaign
    sequence(:name) { |n| "Recipient #{n}" }
    sequence(:email) { |n| "recipient#{n}@example.com" }
    status { "queued" }
  end
end
