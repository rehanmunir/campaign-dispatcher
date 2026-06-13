class Recipient < ApplicationRecord
  include ActionView::RecordIdentifier

  STATUSES = { queued: "queued", sent: "sent", failed: "failed" }.freeze
  enum :status, STATUSES, default: :queued

  belongs_to :campaign

  validates :name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  after_update_commit :broadcast_status_change, if: :saved_change_to_status?

  private

  # Push this row to anyone watching the campaign and refresh the progress card.
  def broadcast_status_change
    broadcast_replace_to(
      campaign,
      target: dom_id(self),
      partial: "recipients/recipient",
      locals: { recipient: self }
    )
    campaign.broadcast_progress
  end
end
