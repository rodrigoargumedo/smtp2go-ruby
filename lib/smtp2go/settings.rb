require 'smtp2go/version'

module Smtp2go
  API_ROOT = 'https://api.smtp2go.com/v3/'.freeze
  REGION_API_ROOTS = {
    us: 'https://us-api.smtp2go.com/v3/',
    eu: 'https://eu-api.smtp2go.com/v3/',
    au: 'https://au-api.smtp2go.com/v3/'
  }.freeze
  API_SEND_URL = 'email/send'.freeze
  SEND_ENDPOINT = API_ROOT + API_SEND_URL
  API_KEY_HEADER = 'X-Smtp2go-Api-Key'.freeze
  HEADERS = {
    'Content-Type' => 'application/json',
    'Accept' => 'application/json',
    'X-Smtp2go-Api' => 'smtp2go-ruby',
    'X-Smtp2go-Api-Version' => VERSION
  }.freeze
end
