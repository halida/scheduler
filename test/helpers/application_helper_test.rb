require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "format_interval renders seconds, minutes and hours" do
    assert_equal "0s", format_interval(0)
    assert_equal "45s", format_interval(45)
    assert_equal "1m 05s", format_interval(65)
    assert_equal "59m 59s", format_interval(3599)
    assert_equal "1h 05m", format_interval(3900)
    assert_equal "25h 00m", format_interval(90_000)
  end

  test "relative_schedule_label shows future times as countdown" do
    now = Time.zone.parse("2026-06-15 12:00:00")
    assert_equal "in 45s", relative_schedule_label(now + 45, now)
    assert_equal "in 2m 05s", relative_schedule_label(now + 125, now)
    assert_equal "in 1h 00m", relative_schedule_label(now + 3600, now)
  end

  test "relative_schedule_label distinguishes overdue pending from done past times" do
    now = Time.zone.parse("2026-06-15 12:00:00")
    assert_equal "5m 00s overdue", relative_schedule_label(now - 300, now, pending: true)
    assert_equal "5m 00s ago", relative_schedule_label(now - 300, now)
  end

  test "relative_schedule_label returns nil for nil target" do
    assert_nil relative_schedule_label(nil, Time.current)
  end

  test "now_marker shows hour and minute only, without seconds" do
    html = now_marker(Time.zone.parse("2026-06-15 12:23:30"))
    assert_includes html, "Now 12:23"
    assert_not_includes html, "12:23:30"
  end
end
