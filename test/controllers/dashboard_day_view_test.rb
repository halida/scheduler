require "test_helper"

# Routes are drawn lazily in test; execute the reloader once so Devise
# mappings and url helpers exist before sign_in / requests.
Rails.application.routes_reloader.execute

class DashboardDayViewTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  setup do
    @user = User.create!(email: "day@example.com", username: "day", password: "password123", timezone: "UTC")
    sign_in @user
    @application = Application.create!(name: "Web App")
    @em = ExecutionMethod.create!(title: "Deploy hook", execution_type: :http, parameters: { site: "https://example.com" })
  end

  def make_execution(title, status:, scheduled_at:, started_at: nil)
    plan = Plan.create!(title: title, application: @application, execution_method: @em, parameters: {})
    plan.executions.create!(status: status, scheduled_at: scheduled_at, started_at: started_at)
  end

  test "today view shows now marker in timeline position, next chip and overdue summary" do
    travel_to Time.zone.parse("2026-06-15 12:23:30") do
      past = make_execution("Past job", status: :succeeded, scheduled_at: Time.zone.parse("2026-06-15 12:10:00"))
      overdue = make_execution("Overdue job", status: :init, scheduled_at: Time.zone.parse("2026-06-15 12:15:00"))
      nxt = make_execution("Next job", status: :init, scheduled_at: Time.zone.parse("2026-06-15 12:25:00"))

      get "/"
      assert_response :success

      # Summary strip: overdue takes priority, next is shown after it.
      assert_select ".card .now-marker", { count: 0 }
      assert_match "Overdue job", response.body
      assert_match "8m 30s overdue", response.body
      assert_match "Next job", response.body
      assert_match "in 1m 30s", response.body

      # Only the next pending execution gets the highlighted chip class.
      assert_select "a.next-chip[href=?]", execution_path(nxt)
      assert_select "a.next-chip", { count: 1 }

      # The NOW marker sits between the past chip and the next chip
      # inside the current hour row.
      doc = Nokogiri::HTML(response.body)
      row = doc.at_css("tr.current-hour")
      assert row, "expected a highlighted current-hour row"
      chips = row.at_css(".d-flex").element_children.map do |el|
        el["href"] || el.text.strip[0, 40]
      end
      marker_index = chips.index { |c| c.include?("Now 12:23:30") }
      assert marker_index, "expected now marker in current hour row, got: #{chips.inspect}"
      past_index = chips.index { |c| c.include?(execution_path(past)) }
      next_index = chips.index { |c| c.include?(execution_path(nxt)) }
      assert past_index && past_index < marker_index, "past chip should precede the now marker"
      assert next_index && marker_index < next_index, "now marker should precede the next chip"

      # Countdown labels carry the target epoch for the Stimulus ticker.
      assert_select "[data-countdown-at][data-countdown-pending='true']", { minimum: 1 }
    end
  end

  test "today view without overdue names the next execution with its countdown" do
    travel_to Time.zone.parse("2026-06-15 09:00:00") do
      make_execution("Morning job", status: :succeeded, scheduled_at: Time.zone.parse("2026-06-15 08:00:00"))
      nxt = make_execution("Soon job", status: :init, scheduled_at: Time.zone.parse("2026-06-15 09:02:00"))

      get "/"
      assert_response :success
      assert_match "Next:", response.body
      assert_match "Soon job", response.body
      assert_match "in 2m 00s", response.body
      assert_select "a.next-chip[href=?]", execution_path(nxt)
      assert_select ".now-marker", { minimum: 1 }
    end
  end

  test "today view with nothing upcoming says so instead of a countdown" do
    travel_to Time.zone.parse("2026-06-15 18:00:00") do
      make_execution("Done job", status: :succeeded, scheduled_at: Time.zone.parse("2026-06-15 08:00:00"))

      get "/"
      assert_response :success
      assert_match "No upcoming executions today.", response.body
    end
  end
end
