require 'spec_helper'

describe Smtp2go::Smtp2goClient do
  before :all do
    @smtp2go_client = get_client
  end

  subject { @smtp2go_client }
  it { should respond_to :send }

  it 'has a version number' do
    expect(Smtp2go::VERSION).not_to be nil
  end

  it 'performs a successful send' do
    VCR.use_cassette('successful_send') do
      response = @smtp2go_client.send_email(**PAYLOAD)
      expect(response.success?).to be true
    end
  end

  it 'performs a failed send' do
    VCR.use_cassette('failed_send') do
      @smtp2go_client.send_email(**PAYLOAD)
    end
  end

  it 'fails if the API key environment variable is not set' do
    ENV['SMTP2GO_API_KEY'] = nil
    expect(ENV['SMTP2GO_API_KEY']).to be_nil
    expect { Smtp2go::Smtp2goClient.new }.to raise_error(
      Smtp2go::Smtp2goAPIKeyException
    )
  end

  it 'attaches version headers to requests' do
    expect(HTTParty).to receive(:post).with(
      any_args, hash_including(headers: hash_including(Smtp2go::HEADERS))
    ).and_return get_response_object
    VCR.use_cassette('successful_send') do
      @smtp2go_client.send_email(**PAYLOAD)
    end
  end

  it 'attaches Content-Type to requests' do
    # Check headers contain Content-Type:
    expect(Smtp2go::HEADERS).to include(
      'Content-Type' => Smtp2go::HEADERS['Content-Type']
    )
    expect(HTTParty).to receive(:post).with(
      any_args, hash_including(headers: hash_including(Smtp2go::HEADERS))
    ).and_return get_response_object
    VCR.use_cassette('successful_send') do
      @smtp2go_client.send_email(**PAYLOAD)
    end
  end

  it 'raises exception if not provided either html or text in the call to send' do
    VCR.use_cassette('successful_send') do
      payload = PAYLOAD.clone
      payload[:html] = nil
      payload[:text] = nil
      expect { @smtp2go_client.send_email(**payload) }.to raise_error(
        Smtp2go::Smtp2goParameterException
      )
    end
  end

  it 'sends an email if html is not passed to send' do
    VCR.use_cassette('successful_send') do
      payload = PAYLOAD.clone
      payload[:html] = nil
      expect(payload[:html]).to be_nil
      response = @smtp2go_client.send_email(**payload)
      expect(response.success?).to be true
    end
  end

  it 'sends an email if text is not passed to send' do
    VCR.use_cassette('successful_send') do
      payload = PAYLOAD.clone
      payload[:text] = nil
      expect(payload[:text]).to be_nil
      response = @smtp2go_client.send_email(**payload)
      expect(response.success?).to be true
    end
  end

  describe 'request payload' do
    def sent_body
      body = nil
      stub_request(:post, Smtp2go::SEND_ENDPOINT).with { |req| body = JSON.parse(req.body) }
        .to_return(status: 200, body: '{"data": {"succeeded": 1, "failed": 0, "failures": []}}')
      yield
      body
    end

    it 'sends the API key in the X-Smtp2go-Api-Key header, not the body' do
      body = sent_body { @smtp2go_client.send_email(**PAYLOAD) }
      expect(body).not_to have_key('api_key')
      expect(a_request(:post, Smtp2go::SEND_ENDPOINT)
        .with(headers: { 'X-Smtp2go-Api-Key' => 'testapikey' })).to have_been_made
    end

    it 'omits optional fields that are not passed' do
      body = sent_body { @smtp2go_client.send_email(**PAYLOAD) }
      expect(body.keys).to contain_exactly('sender', 'to', 'subject', 'text_body', 'html_body')
    end

    it 'sends cc, bcc, attachments, inlines, schedule and fastaccept' do
      attachment = { filename: 'a.txt', fileblob: 'aGk=', mimetype: 'text/plain' }
      body = sent_body do
        @smtp2go_client.send_email(**PAYLOAD, cc: ['c@example.com'], bcc: 'b@example.com',
                                   attachments: [attachment], inlines: [attachment],
                                   schedule: '2025-09-10 13:15:00 +1200', fastaccept: true)
      end
      expect(body).to include(
        'cc' => ['c@example.com'], 'bcc' => ['b@example.com'],
        'attachments' => [attachment.transform_keys(&:to_s)],
        'inlines' => [attachment.transform_keys(&:to_s)],
        'schedule' => '2025-09-10 13:15:00 +1200', 'fastaccept' => true
      )
    end

    it 'converts a custom_headers hash into header/value objects' do
      body = sent_body do
        @smtp2go_client.send_email(**PAYLOAD, custom_headers: { 'Reply-To' => 'r@example.com' })
      end
      expect(body['custom_headers']).to eq [{ 'header' => 'Reply-To', 'value' => 'r@example.com' }]
    end

    it 'allows a template send without text or html' do
      body = sent_body do
        @smtp2go_client.send_email(sender: 'dave@example.com', recipients: ['matt@example.com'],
                                   template_id: '123', template_data: { name: 'Matt' })
      end
      expect(body).to include('template_id' => '123', 'template_data' => { 'name' => 'Matt' })
      expect(body).not_to have_key('text_body')
    end
  end

  describe 'regions' do
    before { ENV['SMTP2GO_API_KEY'] = 'testapikey' }

    it 'uses the regionless endpoint by default' do
      expect(@smtp2go_client.send_endpoint).to eq 'https://api.smtp2go.com/v3/email/send'
    end

    it 'uses a regional endpoint when given' do
      client = Smtp2go::Smtp2goClient.new(region: :eu)
      expect(client.send_endpoint).to eq 'https://eu-api.smtp2go.com/v3/email/send'
    end

    it 'rejects an unknown region' do
      expect { Smtp2go::Smtp2goClient.new(region: :mars) }.to raise_error(Smtp2go::Smtp2goRegionException)
    end
  end
end
