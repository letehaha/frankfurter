# frozen_string_literal: true

require "json"
require_relative "http_client"

module Bank
  class NbuFeed
    include Enumerable

    # More details and endpoints: https://bank.gov.ua/en/open-data/api-dev
    NBU_API_URL = "https://bank.gov.ua/NBUStatService/v1/statdirectory/exchange"
    NBU_BATCH_URL = "https://bank.gov.ua/NBU_Exchange/exchange_site"

    class << self
      include HttpClient

      def current
        date_str = Date.today.strftime("%Y%m%d")
        fetch_for_date(date_str)
      end

      def for_date(date)
        date_str = date.strftime("%Y%m%d")
        fetch_for_date(date_str)
      end

      def for_range(start_date, end_date)
        start_str = start_date.strftime("%Y%m%d")
        end_str = end_date.strftime("%Y%m%d")
        fetch_for_range(start_str, end_str)
      end

      def saved_data
        json = File.read(File.join(__dir__, "nbu-uah-hist.json"))
        new(json, :saved)
      end

      private

      def fetch_for_date(date_str)
        uri = URI("#{NBU_API_URL}?date=#{date_str}&json")
        json = fetch_with_ssl(uri)
        new(json, :api)
      end

      def fetch_for_range(start_str, end_str)
        uri = URI("#{NBU_BATCH_URL}?start=#{start_str}&end=#{end_str}&valcode=eur&sort=exchangedate&order=asc&json")
        json = fetch_with_ssl(uri)
        new(json, :batch)
      end
    end

    def initialize(json, source)
      @data = JSON.parse(json)
      @source = source
    end

    def each
      if @source == :saved
        # Saved data format: [{"date": "YYYY-MM-DD", "rate": 48.9085}, ...]
        # Rate is EUR/UAH (how much UAH per 1 EUR)
        @data.each do |entry|
          yield(
            date: Date.parse(entry["date"]),
            rates: { "UAH" => entry["rate"] }
          )
        end
      elsif @source == :batch
        # Batch API format: [{"exchangedate": "15.01.2022", "rate": 32.3434}, ...]
        @data.each do |entry|
          date_str = entry["exchangedate"]
          date = Date.strptime(date_str, "%d.%m.%Y")
          eur_uah_rate = entry["rate"].to_f

          yield(
            date: date,
            rates: { "UAH" => eur_uah_rate }
          )
        end
      else
        # Single-date API format: [{"r030": 978, "txt": "Євро", "rate": 48.9085, "cc": "EUR", ...}, ...]
        # Find EUR rate
        eur_entry = @data.find { |entry| entry["cc"] == "EUR" }
        return unless eur_entry

        # Get the date from the exchangedate field: "DD.MM.YYYY"
        date_str = eur_entry["exchangedate"]
        date = Date.strptime(date_str, "%d.%m.%Y")

        # EUR rate is UAH per EUR (1 EUR = X UAH), use directly
        eur_uah_rate = eur_entry["rate"].to_f

        yield(
          date: date,
          rates: { "UAH" => eur_uah_rate }
        )
      end
    end
  end
end
