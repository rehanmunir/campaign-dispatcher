require "rails_helper"

RSpec.describe "Campaigns", type: :request do
  describe "GET /campaigns" do
    it "lists campaigns" do
      campaign = create(:campaign, title: "Onboarding Survey")
      get campaigns_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Onboarding Survey")
    end
  end

  describe "GET /campaigns/:id" do
    it "renders the campaign" do
      campaign = create(:campaign, title: "Q3 Push")
      get campaign_path(campaign)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Q3 Push")
    end

    it "returns 404 for a missing campaign" do
      get campaign_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /campaigns/new" do
    it "renders the form with blank recipient rows" do
      get new_campaign_path
      expect(response).to have_http_status(:ok)
      expect(response.body.scan('name="campaign[recipients_attributes]').size).to be >= 1
    end
  end

  describe "POST /campaigns" do
    let(:valid_params) do
      {
        campaign: {
          title: "Spring Review Push",
          recipients_attributes: {
            "0" => { name: "Jane Doe", email: "jane@example.com" },
            "1" => { name: "John Roe", email: "john@example.com" }
          }
        }
      }
    end

    it "creates a campaign with its recipients and redirects to it" do
      expect {
        post campaigns_path, params: valid_params
      }.to change(Campaign, :count).by(1)
        .and change(Recipient, :count).by(2)

      campaign = Campaign.last
      expect(campaign.title).to eq("Spring Review Push")
      expect(campaign).to be_pending
      expect(campaign.recipients.map(&:status)).to all(eq("queued"))
      expect(response).to redirect_to(campaign_path(campaign))
    end

    it "ignores fully-blank recipient rows" do
      params = valid_params.deep_dup
      params[:campaign][:recipients_attributes]["2"] = { name: "", email: "" }

      expect {
        post campaigns_path, params: params
      }.to change(Recipient, :count).by(2)
    end

    context "with a blank title" do
      it "does not create anything and re-renders with 422" do
        post campaigns_path, params: { campaign: { title: "", recipients_attributes: {} } }

        expect(Campaign.count).to eq(0)
        expect(Recipient.count).to eq(0)
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "with a malformed recipient email" do
      it "does not create the campaign and re-renders with 422" do
        params = valid_params.deep_dup
        params[:campaign][:recipients_attributes]["0"][:email] = "not-an-email"

        expect {
          post campaigns_path, params: params
        }.not_to change(Campaign, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "POST /campaigns/:id/dispatch" do
    it "enqueues the dispatch job for a pending campaign", :test_queue_adapter do
      campaign = create(:campaign)

      expect {
        post dispatch_campaign_path(campaign)
      }.to have_enqueued_job(DispatchCampaignJob).with(campaign)
    end

    it "processes the campaign and responds with a turbo stream" do
      campaign = create(:campaign)

      post dispatch_campaign_path(campaign), as: :turbo_stream

      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(campaign.reload).to be_completed
      expect(campaign.recipients.where(status: "queued")).to be_empty
    end

    it "redirects on an HTML request" do
      campaign = create(:campaign)
      post dispatch_campaign_path(campaign)
      expect(response).to redirect_to(campaign_path(campaign))
    end

    it "does not re-dispatch a campaign that is not pending", :test_queue_adapter do
      campaign = create(:campaign, status: "completed")

      expect {
        post dispatch_campaign_path(campaign)
      }.not_to have_enqueued_job(DispatchCampaignJob)
    end

    it "returns 404 for a missing campaign" do
      post dispatch_campaign_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end
end
