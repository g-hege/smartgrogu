# frozen_string_literal: true

class TicketScanLog < ApplicationRecord
  STATUSES = %w[valid already_used invalid].freeze

  belongs_to :ticket, optional: true

  validates :code, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :recent, -> { order(scanned_at: :desc) }
  scope :by_status, ->(status) { where(status: status) }
end
