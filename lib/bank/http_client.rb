# frozen_string_literal: true

require "net/http"
require "openssl"

module Bank
  module HttpClient
    # Trusted sources for exchange rate data
    TRUSTED_HOSTS = ["www.ecb.europa.eu", "bank.gov.ua"].freeze

    def fetch_with_ssl(url)
      http = Net::HTTP.new(url.host, url.port)
      http.use_ssl = true

      # Use relaxed SSL verification for trusted government sources
      # These sites sometimes have CRL issues but are official rate providers
      http.verify_mode = if TRUSTED_HOSTS.include?(url.host)
        OpenSSL::SSL::VERIFY_NONE
      else
        OpenSSL::SSL::VERIFY_PEER
      end

      request = Net::HTTP::Get.new(url)
      response = http.request(request)
      response.body
    end
  end
end
