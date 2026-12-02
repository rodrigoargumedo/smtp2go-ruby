[![Build Status](https://travis-ci.org/smtp2go-oss/smtp2go-ruby.svg?branch=master)](https://travis-ci.org/smtp2go-oss/smtp2go-ruby)
[![Coverage Status](https://coveralls.io/repos/github/smtp2go-oss/smtp2go-ruby/badge.svg?branch=master)](https://coveralls.io/github/smtp2go-oss/smtp2go-ruby?branch=master)
[![Gem Version](https://badge.fury.io/rb/smtp2go.svg)](https://badge.fury.io/rb/smtp2go)
[![Dependency Status](https://gemnasium.com/badges/github.com/smtp2go-oss/smtp2go-ruby.svg)](https://gemnasium.com/github.com/smtp2go-oss/smtp2go-ruby)
[![Code Climate](https://codeclimate.com/github/smtp2go-oss/smtp2go-ruby/badges/gpa.svg)](https://codeclimate.com/github/smtp2go-oss/smtp2go-ruby)
[![Issue Count](https://codeclimate.com/github/smtp2go-oss/smtp2go-ruby/badges/issue_count.svg)](https://codeclimate.com/github/smtp2go-oss/smtp2go-ruby)
[![license](https://img.shields.io/github/license/smtp2go-oss/smtp2go-ruby.svg)]()

# smtp2go

Library for interfacing with the [smtp2go API](https://developers.smtp2go.com/docs/send-an-email)

We also have a [Ruby on Rails Library ](https://github.com/smtp2go-oss/smtp2go-rails)

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'smtp2go'
```

And then execute:

    $ bundle

Or install it yourself as:

    $ gem install smtp2go

## Usage

Sign up for a free account [here](https://www.smtp2go.com/pricing) and get an API key. At your shell, run:

    $ export SMTP2GO_API_KEY="<your_API_key>"

The API key is sent in the `X-Smtp2go-Api-Key` header.

```ruby
require 'smtp2go'

client = Smtp2go::Smtp2goClient.new            # or Smtp2goClient.new(region: :eu) (:us, :eu, :au)

response = client.send_email(
  sender: 'dave@example.com',
  recipients: ['matt@example.com'],
  subject: 'Test Message',
  text: 'Test message',
  html: '<html><body><h1>Test HTML message</h1></body></html>'
)

response.success?    # => true only if succeeded > 0 and failed == 0
response.email_id    # => "1qXyzA-..."
response.failures    # => []
response.errors      # => nil (error message on failure)
response.error_code  # => nil (e.g. "E_ApiResponseCodes.INVALID_IN_PAYLOAD")
response.request_id  # => "..."
response.status_code # => 200
response.rate_limit  # => #<Smtp2go::RateLimit @limit="250", @remaining="249", @reset="51">
```

### Optional parameters

```ruby
client.send_email(
  sender: 'Dave <dave@example.com>',
  recipients: ['matt@example.com'],
  cc: ['cc@example.com'],
  bcc: ['bcc@example.com'],
  subject: 'Report',
  html: '<p>See attached. <img src="cid:logo.png"/></p>',
  custom_headers: { 'Reply-To' => 'support@example.com' },  # or [{ header: 'Reply-To', value: '...' }]
  attachments: [{ filename: 'report.pdf', fileblob: Base64.strict_encode64(pdf), mimetype: 'application/pdf' }],
  inlines: [{ filename: 'logo.png', url: 'https://example.com/logo.png' }],
  schedule: '2025-09-10 13:15:00 +1200',  # response.schedule_id is returned
  fastaccept: true                        # only email_id is returned
)

# Templates: text/html are not required when template_id is passed
client.send_email(
  sender: 'dave@example.com',
  recipients: ['matt@example.com'],
  template_id: '1234567',
  template_data: { name: 'Matt' }
)
```

Full API documentation can be found [here](https://developers.smtp2go.com/reference/send-standard-email), with Ruby specific docs [here](http://www.rubydoc.info/gems/smtp2go).


## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and tags, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/smtp2go-oss/smtp2go-ruby.


## License

The gem is available as open source under the terms of the [MIT License](http://opensource.org/licenses/MIT).
