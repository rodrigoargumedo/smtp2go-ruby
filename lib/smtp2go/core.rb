require 'json'
require 'httparty'
require 'smtp2go/settings'
require 'smtp2go/exceptions'

module Smtp2go
  # Ruby Library for interacting with the smtp2go API
  class Smtp2goClient
    # Client to handle API interfacing
    attr_reader :headers, :send_endpoint

    # @param region [Symbol, nil] :us, :eu or :au to use a regional endpoint
    #   (defaults to the regionless endpoint)
    def initialize(region: nil)
      @api_key = ENV['SMTP2GO_API_KEY']
      raise Smtp2goAPIKeyException unless @api_key

      @headers = HEADERS.merge(API_KEY_HEADER => @api_key).freeze
      @send_endpoint = api_root(region) + API_SEND_URL
    end

    # @param sender [String] the from email address
    # @param recipients [Array <String>] the email address of the recipient(s)
    # @param subject [String] the email subject
    # @param text [String] the email text content (optional if html or template_id is passed)
    # @param html [String] the email html content (optional if text or template_id is passed)
    # @param cc [Array <String>] cc recipients
    # @param bcc [Array <String>] bcc recipients
    # @param custom_headers [Hash, Array <Hash>] e.g. { 'Reply-To' => 'a@b.com' }
    #   or [{ header: 'Reply-To', value: 'a@b.com' }]
    # @param attachments [Array <Hash>] each with filename and fileblob (base64) or url, optional mimetype
    # @param inlines [Array <Hash>] same format as attachments
    # @param template_id [String] ID of a template to use
    # @param template_data [Hash] variables for the template
    # @param schedule [String] future send time, e.g. '2025-09-10 13:15:00 +1200'
    # @param fastaccept [Boolean] accept the email and process it in the background
    # @return [Smtp2goResponse] response object
    def send_email(sender:, recipients:, subject: nil, text: nil, html: nil,
                   cc: nil, bcc: nil, custom_headers: nil, attachments: nil,
                   inlines: nil, template_id: nil, template_data: nil,
                   schedule: nil, fastaccept: nil)
      raise Smtp2goParameterException unless template_id || [html, text].any?

      payload = {
        sender: sender,
        to: Array(recipients),
        cc: cc && Array(cc),
        bcc: bcc && Array(bcc),
        subject: subject,
        text_body: text,
        html_body: html,
        custom_headers: format_custom_headers(custom_headers),
        attachments: attachments,
        inlines: inlines,
        template_id: template_id,
        template_data: template_data,
        schedule: schedule,
        fastaccept: fastaccept
      }.compact
      response = HTTParty.post(
        @send_endpoint,
        body: JSON.dump(payload),
        headers: @headers
      )
      Smtp2goResponse.new response
    end

    # Backwards-compatible alias. Prefer #send_email, since #send overrides
    # Ruby's Object#send.
    alias send send_email

    private

    def api_root(region)
      return API_ROOT if region.nil?

      REGION_API_ROOTS.fetch(region.to_sym) { raise Smtp2goRegionException }
    end

    def format_custom_headers(custom_headers)
      return nil if custom_headers.nil?
      return custom_headers unless custom_headers.is_a?(Hash)

      custom_headers.map { |header, value| { header: header.to_s, value: value } }
    end
  end

  # Wraps response object with smtp2go specific data
  class Smtp2goResponse
    attr_reader :rate_limit
    def initialize(response)
      @response = response
      @rate_limit = RateLimit.new @response.headers
    end

    def json
      @json ||= JSON.parse @response.body
    end

    # The API can return 200 even when sending failed, so check the counts.
    # With fastaccept, succeeded/failed are omitted and email_id signals success.
    def success?
      return false unless status_code == 200 && errors.nil?

      if data.key?('succeeded')
        data['succeeded'].to_i.positive? && data['failed'].to_i.zero?
      else
        !email_id.nil?
      end
    end

    def errors
      data['error']
    end

    def error_code
      data['error_code']
    end

    def failures
      data['failures']
    end

    def email_id
      data['email_id']
    end

    def schedule_id
      data['schedule_id']
    end

    def request_id
      json['request_id']
    end

    def status_code
      @response.code
    end

    private

    def data
      json['data'] || {}
    end
  end

  # Rate limiting class to be attached to response
  class RateLimit
    attr_reader :limit, :remaining, :reset
    def initialize(headers)
      @limit = headers['x-ratelimit-limit']
      @remaining = headers['x-ratelimit-remaining']
      @reset = headers['x-ratelimit-reset']
    end
  end
end
