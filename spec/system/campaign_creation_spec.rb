require "rails_helper"

RSpec.describe "Campaign creation", type: :system do
  it "creates a campaign with recipients through the form" do
    visit new_campaign_path

    fill_in "Title", with: "Holiday Survey"

    rows = all("[data-nested-form-target='row']")
    rows[0].find("input[name$='[name]']").set("Ada Lovelace")
    rows[0].find("input[name$='[email]']").set("ada@example.com")
    rows[1].find("input[name$='[name]']").set("Alan Turing")
    rows[1].find("input[name$='[email]']").set("alan@example.com")
    # third row left blank on purpose; it should be dropped

    click_button "Create campaign"

    expect(page).to have_content("Holiday Survey")
    expect(page).to have_content("ada@example.com")
    expect(page).to have_content("0 of 2 sent")
  end

  it "adds and removes recipient rows with Stimulus" do
    visit new_campaign_path

    expect(page).to have_css("[data-nested-form-target='row']", count: 3)

    click_button "+ Add recipient"
    expect(page).to have_css("[data-nested-form-target='row']", count: 4)

    within all("[data-nested-form-target='row']").last do
      find("button[data-action='nested-form#remove']").click
    end
    expect(page).to have_css("[data-nested-form-target='row']", count: 3)
  end

  it "shows validation errors for an incomplete recipient" do
    visit new_campaign_path

    fill_in "Title", with: "Broken"
    rows = all("[data-nested-form-target='row']")
    rows[0].find("input[name$='[name]']").set("No Email")
    # email left blank -> invalid

    click_button "Create campaign"

    expect(page).to have_content("prevented this campaign from being saved")
  end
end
