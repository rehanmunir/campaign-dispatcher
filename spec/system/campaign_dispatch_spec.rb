require "rails_helper"

RSpec.describe "Campaign dispatch", type: :system do
  it "updates recipient statuses and progress live, without a page reload" do
    campaign = create(:campaign, title: "Live Demo", recipients_count: 3)

    visit campaign_path(campaign) # subscribes to the campaign's Turbo Stream

    expect(page).to have_content("Live Demo")
    expect(page).to have_content("0 of 3 sent")
    expect(page).to have_css(".rounded-full", text: "Queued", count: 3)

    click_button "Dispatch campaign"

    # The job runs inline (test env), broadcasting row + progress updates over
    # Action Cable to the already-subscribed browser. Capybara waits for them.
    expect(page).to have_content("3 of 3 sent")
    expect(page).to have_css("span", text: "Sent", count: 3)
    expect(page).to have_content("Completed")
    expect(page).to have_content("100% processed")

    # Dispatch button is gone / replaced — no second dispatch possible.
    expect(page).to have_no_button("Dispatch campaign")
  end
end
