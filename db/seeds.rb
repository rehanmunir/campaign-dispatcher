# One pending campaign to play with. Safe to run more than once.
title = "Spring 2026 Review Request"

unless Campaign.exists?(title: title)
  recipients = [
    ["Ada Lovelace",      "ada@example.com"],
    ["Alan Turing",       "alan@example.com"],
    ["Grace Hopper",      "grace@example.com"],
    ["Katherine Johnson", "katherine@example.com"],
    ["Dennis Ritchie",    "dennis@example.com"],
    ["Margaret Hamilton", "margaret@example.com"]
  ].map { |name, email| { name: name, email: email } }

  campaign = Campaign.create!(title: title, status: "pending", recipients_attributes: recipients)
  puts "Seeded campaign ##{campaign.id} with #{campaign.recipients.count} recipients."
end
