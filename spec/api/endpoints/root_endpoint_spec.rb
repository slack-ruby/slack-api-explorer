require 'spec_helper'

describe Api::Endpoints::RootEndpoint do
  include Api::Test::EndpointTest

  it 'hypermedia root' do
    get '/api'
    expect(last_response.status).to eq 200
    links = JSON.parse(last_response.body)['_links']
    expect(links.keys.sort).to eq(%w(self status team teams).sort)
  end

  it 'follows all links' do
    get '/api'
    expect(last_response.status).to eq 200
    links = JSON.parse(last_response.body)['_links']
    links.each_pair do |_key, h|
      href = h['href']
      next if href.include?('{') # templated link

      get href.gsub('http://example.org', '')
      expect(last_response.status).to eq 200
      expect(JSON.parse(last_response.body)).not_to eq({})
    end
  end

  it 'rewrites encoded HAL links to make them clickable' do
    get '/api/teams/%7B?cursor,size%7D'
    expect(last_response.status).to eq 302
    expect(last_response.headers['Location']).to eq '/api/teams/'
  end

  context 'with an unsupported method' do
    it 'returns a quiet 405 with an Allow header' do
      expect(Api::Middleware.logger).not_to receive(:error)
      post '/api'
      expect(last_response.status).to eq 405
      expect(last_response.headers['Allow']).to include 'GET'
      expect(JSON.parse(last_response.body)).to eq('type' => 'method_not_allowed', 'message' => 'Method not allowed.')
    end

    it 'does not report 405 errors to New Relic' do
      config = YAML.safe_load_file(File.expand_path('../../../config/newrelic.yml', __dir__), aliases: true)
      expect(config['common']['error_collector']['ignore_classes']).to include 'Grape::Exceptions::MethodNotAllowed'
    end
  end
end
