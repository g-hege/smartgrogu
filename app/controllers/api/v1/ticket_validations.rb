# app/api/v1/ticket_validations.rb
module API
  module V1
    class TicketValidations < Grape::API
      version 'v1', using: :path
      format :json
      prefix :api

      helpers do
        def ticket_payload(ticket)
          {
            name: ticket.holder_name,
            type: ticket.ticket_type,
            gate: ticket.gate,
            seat: ticket.seat
          }.compact
        end
      end

      resource :validate do
        desc 'Validates a scanned ticket for Open Ticket Scanner'
        params do
          requires :code, type: String, desc: 'Scanned QR or barcode value'
          optional :type, type: String, desc: 'Barcode format (qr, code128, ...)'
          optional :configId, type: String, desc: 'Scanner configuration ID'
          optional :scannerName, type: String, desc: 'Scanner display name'
          optional :deviceId, type: String, desc: 'Scanner device ID'
          optional :scannedAt, type: String, desc: 'ISO-8601 scan timestamp'
        end

        post do
          scanned_at = begin
            params[:scannedAt].present? ? Time.iso8601(params[:scannedAt]) : Time.current
          rescue ArgumentError
            Time.current
          end

          code = params[:code].to_s.strip

          result = ActiveRecord::Base.transaction do
            ticket = ::Ticket.lock.find_by(code: code)

            unless ticket
              ::TicketScanLog.create!(
                code: code,
                status: 'invalid',
                scanner_name: params[:scannerName],
                device_id: params[:deviceId],
                config_id: params[:configId],
                scanned_at: scanned_at
              )
              next { status: 'invalid', message: 'Ticket nicht gefunden' }
            end

            if ticket.used_at.present?
              ::TicketScanLog.create!(
                ticket: ticket,
                code: code,
                status: 'already_used',
                scanner_name: params[:scannerName],
                device_id: params[:deviceId],
                config_id: params[:configId],
                scanned_at: scanned_at
              )
              next {
                status: 'already_used',
                message: "Bereits entwertet um #{ticket.used_at.strftime('%H:%M:%S')}",
                ticket: ticket_payload(ticket)
              }
            end

            ticket.update!(
              used_at: scanned_at,
              used_by_device: params[:deviceId],
              used_by_scanner: params[:scannerName]
            )

            ::TicketScanLog.create!(
              ticket: ticket,
              code: code,
              status: 'valid',
              scanner_name: params[:scannerName],
              device_id: params[:deviceId],
              config_id: params[:configId],
              scanned_at: scanned_at
            )

            {
              status: 'valid',
              message: "Willkommen — #{ticket.ticket_type} Entry",
              ticket: ticket_payload(ticket)
            }
          end

          status 200
          result
        end
      end
    end
  end
end