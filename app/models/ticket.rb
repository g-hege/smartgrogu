# frozen_string_literal: true

class Ticket < ApplicationRecord
  has_many :scan_logs, class_name: 'TicketScanLog', dependent: :nullify

  validates :code, presence: true, uniqueness: true

  scope :unused, -> { where(used_at: nil) }
  scope :used, -> { where.not(used_at: nil) }
  scope :for_config, ->(config_id) { where(config_id: config_id) }

  def used?
    used_at.present?
  end
end