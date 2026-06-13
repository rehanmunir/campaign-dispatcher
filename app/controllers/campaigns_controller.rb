class CampaignsController < ApplicationController
  before_action :set_campaign, only: %i[show launch]

  def index
    @campaigns = Campaign.order(created_at: :desc).includes(:recipients)
  end

  def show
  end

  def new
    @campaign = Campaign.new
    3.times { @campaign.recipients.build }
  end

  def create
    @campaign = Campaign.new(campaign_params)

    if @campaign.save
      redirect_to @campaign, notice: "Campaign created. Hit Dispatch to start sending."
    else
      @campaign.recipients.build if @campaign.recipients.empty?
      render :new, status: :unprocessable_entity
    end
  end

  # POST /campaigns/:id/dispatch
  def launch
    DispatchCampaignJob.perform_later(@campaign) if @campaign.pending?

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to @campaign }
    end
  end

  private

  def set_campaign
    @campaign = Campaign.find(params[:id])
  end

  def campaign_params
    params.require(:campaign).permit(
      :title,
      recipients_attributes: %i[id name email _destroy]
    )
  end
end
