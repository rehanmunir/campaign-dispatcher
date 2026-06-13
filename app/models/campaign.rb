class Campaign < ApplicationRecord
  include ActionView::RecordIdentifier

  STATUSES = { pending: "pending", processing: "processing", completed: "completed" }.freeze
  enum :status, STATUSES, default: :pending

  has_many :recipients, dependent: :destroy
  accepts_nested_attributes_for :recipients,
                                allow_destroy: true,
                                reject_if: ->(attrs) { attrs[:name].blank? && attrs[:email].blank? }

  validates :title, presence: true
  validates :recipients, presence: true

  after_update_commit :broadcast_progress, if: :saved_change_to_status?

  # Counts hit the DB directly. The dispatch job updates recipients loaded in
  # its own scope, so a cached association here would be stale.
  def total_count     = recipients.count
  def sent_count      = recipients.sent.count
  def failed_count    = recipients.failed.count
  def processed_count = sent_count + failed_count

  def progress_percent
    return 0 if total_count.zero?

    (processed_count.to_f / total_count * 100).round
  end

  def broadcast_progress
    broadcast_replace_to(
      self,
      target: dom_id(self, :progress),
      partial: "campaigns/progress",
      locals: { campaign: self }
    )
  end
end
