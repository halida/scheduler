require 'test_helper'

class Scheduler::ScheduleTest < ActiveSupport::TestCase

  test "description" do
    desc = Scheduler::Schedule.description("0 0 * * *")
    assert_equal "At 12:00 AM", desc
  end

  test "during" do
    schedules = Scheduler::Schedule.during(
      "0 0 * * *",
      "UTC",
      Time.now,
      Time.now + 7.days,
    )
    assert_equal 7, schedules.length

    # test modify
    time = Time.utc(2021, 1, 1, 10, 0, 0)
    schedules = Scheduler::Schedule.during(
      "0 * * * *",
      "UTC",
      time,
      time + 3.hours,
      modify: 0,
    )
    assert_equal 3, schedules.length
    # modify
    schedules = Scheduler::Schedule.during(
      "0 * * * *",
      "UTC",
      time,
      time + 3.hours,
      modify: 600,
    )
    assert_equal 4, schedules.length
  end

  test "next_runs" do
    # 2024-01-01 is a Monday
    runs = Scheduler::Schedule.next_runs("0 9 * * 1", "UTC", Time.utc(2024, 1, 1))
    assert_equal 5, runs.length
    assert_equal Time.utc(2024, 1, 1, 9), runs.first

    # timezone conversion matches `during`: 09:00 in Shanghai is 01:00 UTC
    runs = Scheduler::Schedule.next_runs("0 9 * * *", "Asia/Shanghai", Time.utc(2024, 1, 1), count: 1)
    assert_equal Time.utc(2024, 1, 1, 1), runs.first

    # modify offsets each run
    runs = Scheduler::Schedule.next_runs("0 * * * *", "UTC", Time.utc(2024, 1, 1, 10, 30), count: 2, modify: 600)
    assert_equal Time.utc(2024, 1, 1, 11, 10), runs.first
    assert_equal Time.utc(2024, 1, 1, 12, 10), runs.second

    assert_raises(ArgumentError) do
      Scheduler::Schedule.next_runs("0 9 * * *", "Bogus/Zone", Time.now)
    end
    assert_raises(StandardError) do
      Scheduler::Schedule.next_runs("not-a-cron-expression", "UTC", Time.now)
    end
  end

end
