class Scheduler::Schedule
  class << self

    def parse(schedule)
      CronParser.new(schedule)
    end

    def description(schedule)
      Cronex::ExpressionDescriptor.new(schedule).description
    end

    # Next `count` run times at or after `from`, applying the same
    # timezone conversion and modify offset as `during`.
    def next_runs(schedule, timezone, from, count: 5, modify: 0)
      tz = ActiveSupport::TimeZone.new(timezone.to_s)
      raise ArgumentError, "unknown timezone: #{timezone}" unless tz

      parser = self.parse(schedule)
      ts = "%Y-%m-%d %H:%M:%S"
      next_t = tz.at(from)
      next_t -= modify.to_i.seconds if modify.to_i != 0

      out = []
      count.times do
        next_t = parser.next(next_t)
        run_t = tz.strptime(next_t.strftime(ts), ts)
        out << (modify.to_i != 0 ? run_t + modify.to_i.seconds : run_t)
      end
      out
    end

    def during(schedule, timezone, from, to, opt={})
      cron_parser = self.parse(schedule)
      out = []
      next_t = from

      tz = ActiveSupport::TimeZone.new(timezone)
      # convert time to timezone format
      next_t = tz.at(next_t)
      next_t -= opt[:modify].seconds if opt[:modify]

      ts = "%Y-%m-%d %H:%M:%S"
      # limit max count
      (1..1000).each do |i|
        # cron don't care about timezone
        next_t = cron_parser.next(next_t)
        # force convert timezone by value
        next_t = tz.strptime(next_t.strftime(ts), ts)

        break if next_t > to
        out_t = next_t
        out_t += opt[:modify].seconds if opt[:modify]
        out << out_t
      end
      out
    end

  end
end
