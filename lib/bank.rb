# frozen_string_literal: true

require "bank/feed"
require "bank/nbu_feed"
require "currency"

module Bank
  class << self
    def fetch_all!
      ecb_data = normalize_data(Feed.historical.to_a)
      Currency.dataset.insert_conflict.multi_insert(ecb_data)

      sync_nbu_for_ecb_dates(ecb_data)
    end

    def fetch_ninety_days!
      ecb_data = normalize_data(Feed.ninety_days.to_a)
      Currency.dataset.insert_conflict.multi_insert(ecb_data)

      sync_nbu_for_ecb_dates(ecb_data)
    end

    def fetch_current!
      ecb_data = normalize_data(Feed.current.to_a)
      Currency.dataset.insert_conflict.multi_insert(ecb_data) if ecb_data.any?

      return if ecb_data.empty?

      # Fetch current UAH data from NBU for the same date as ECB
      ecb_date = ecb_data.first[:date]
      nbu_data = normalize_data(NbuFeed.for_date(ecb_date).to_a)
      Currency.dataset.insert_conflict.multi_insert(nbu_data) if nbu_data.any?
    end

    def replace_all!
      ecb_data = normalize_data(Feed.historical.to_a)
      Currency.dataset.delete
      Currency.multi_insert(ecb_data)

      sync_nbu_for_ecb_dates(ecb_data)
    end

    def seed_with_saved_data!
      # Load ECB data first
      ecb_data = normalize_data(Feed.saved_data.to_a)
      Currency.dataset.delete
      Currency.multi_insert(ecb_data)

      # Get dates where ECB data exists
      ecb_dates = ecb_data.map { |record| record[:date] }.uniq

      # Filter UAH data to only include dates where ECB data exists
      nbu_data = normalize_data(NbuFeed.saved_data.to_a)
      filtered_nbu_data = nbu_data.select { |record| ecb_dates.include?(record[:date]) }

      Currency.multi_insert(filtered_nbu_data) unless filtered_nbu_data.empty?
    end

    private

    def sync_nbu_for_ecb_dates(ecb_data)
      return if ecb_data.empty?

      dates = ecb_data.map { |record| record[:date] }
      min_date = dates.min
      max_date = dates.max

      nbu_data = normalize_data(NbuFeed.for_range(min_date, max_date).to_a)
      Currency.dataset.insert_conflict.multi_insert(nbu_data) if nbu_data.any?
    end

    def normalize_data(days)
      days.flat_map do |day|
        day[:rates].map do |iso_code, rate|
          {
            date: day[:date],
            iso_code: iso_code,
            rate: rate,
          }
        end
      end
    end
  end
end
