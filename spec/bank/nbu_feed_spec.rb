# frozen_string_literal: true

require_relative "../helper"
require "bank/nbu_feed"

module Bank
  describe NbuFeed do
    describe "saved_data" do
      it "loads historical UAH data" do
        feed = NbuFeed.saved_data

        _(feed.count).must_be(:>, 7000)
      end

      it "parses dates from saved data" do
        feed = NbuFeed.saved_data
        day = feed.first

        _(day[:date]).must_be_kind_of(Date)
      end

      it "parses rates from saved data" do
        feed = NbuFeed.saved_data
        day = feed.first

        _(day[:rates]).must_be_kind_of(Hash)
        _(day[:rates]["UAH"]).must_be_kind_of(Float)
        _(day[:rates]["UAH"]).must_be(:>, 0)
      end

      it "has earliest date from 1998" do
        feed = NbuFeed.saved_data
        first_day = feed.first

        _(first_day[:date].year).must_be(:==, 1998)
        _(first_day[:date].month).must_be(:==, 11)
      end
    end

    describe "API methods" do
      before do
        VCR.insert_cassette("nbu_feed")
      end

      after do
        VCR.eject_cassette
      end

      it "fetches current UAH rate" do
        feed = NbuFeed.current

        _(feed.count).must_be(:==, 1)
      end

      it "parses dates from API" do
        feed = NbuFeed.current
        day = feed.first

        _(day[:date]).must_be_kind_of(Date)
      end

      it "parses rates from API" do
        feed = NbuFeed.current
        day = feed.first

        _(day[:rates]).must_be_kind_of(Hash)
        _(day[:rates]["UAH"]).must_be_kind_of(Float)
        _(day[:rates]["UAH"]).must_be(:>, 0)
      end

      it "fetches rate for specific date" do
        test_date = Date.new(2024, 1, 15)
        feed = NbuFeed.for_date(test_date)
        day = feed.first

        _(day[:date]).must_equal(test_date)
        _(day[:rates]["UAH"]).must_be_kind_of(Float)
      end

      it "fetches rates for date range" do
        start_date = Date.new(2024, 1, 1)
        end_date = Date.new(2024, 1, 15)
        feed = NbuFeed.for_range(start_date, end_date)

        _(feed.count).must_be(:>, 1)
        feed.each do |day|
          _(day[:date]).must_be(:>=, start_date)
          _(day[:date]).must_be(:<=, end_date)
          _(day[:rates]["UAH"]).must_be_kind_of(Float)
        end
      end
    end
  end
end
