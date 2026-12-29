module API
  module V1
    class Base < Grape::API

      before do
        provided_key = headers['X-API-Key'].presence ||
                       headers['Authorization'].to_s.sub(/\ABearer\s+/i, '').presence

        allowed_keys = [Rails.application.credentials.apikey]
#        allowed_keys << '12345' if Rails.env.local?
        allowed_keys.compact!

        authorized = provided_key.present? &&
                     allowed_keys.any? { |expected| ActiveSupport::SecurityUtils.secure_compare(provided_key.to_s, expected.to_s) }

        error!('401 Unauthorized!!', 401) unless authorized
      end

      mount API::V1::DailyRuntime
      mount API::V1::DailyEnergy
      mount API::V1::EventMonitor
      mount API::V1::TicketValidations
    end
  end
end
