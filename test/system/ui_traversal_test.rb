require "application_system_test_case"

Rails.application.routes_reloader.execute


Capybara.default_max_wait_time = 10

class UiTraversalTest < ApplicationSystemTestCase
  # Headless Chrome's CDP session reset fails with Chrome 159 +
  # Capybara 3.40; Firefox driver works cleanly.
  driven_by :selenium, using: :headless_firefox, screen_size: [ 1400, 1400 ]
  include Devise::Test::IntegrationHelpers

  setup do
    # Window size persists across tests in the same driver session; always
    # start from the desktop size (the navbar test resizes to mobile width).
    page.driver.browser.manage.window.resize_to(1400, 1000)
    @user = User.create!(email: "trav#{SecureRandom.hex(4)}@example.com", username: "trav", password: "password123")
    sign_in @user
    @other_user = User.create!(email: "locked#{SecureRandom.hex(4)}@example.com", username: "lockedguy", password: "password123", status: "locked")

    @application = Application.create!(name: "Web App", description: "Main web application")
    @em_http = ExecutionMethod.create!(title: "Deploy hook", execution_type: :http, parameters: { site: "https://example.com" })
    @em_ruby = ExecutionMethod.create!(title: "Ruby job", execution_type: :ruby, parameters: { code: "puts 1" })
    @plan = Plan.create!(
      title: "Nightly import", description: "Imports nightly data",
      application: @application, execution_method: @em_http,
      parameters: { "mode" => "fast" }, waiting: 30,
    )
    @plan2 = Plan.create!(title: "Other report", execution_method: @em_ruby)
    @routine = @plan.routines.create!(config: "0 9 * * 1", timezone: "UTC")
    # Anchor seeds at today noon (user timezone) so dashboard "today"
    # stats and by-hour chips are deterministic at any run time.
    today_noon = Date.today.in_time_zone(@user.timezone) + 12.hours
    @execution_ok = @plan.executions.create!(
      status: :succeeded, scheduled_at: today_noon, started_at: today_noon + 1.minute,
      finished_at: today_noon + 2.minutes, token: "tok-ok-123",
      result: { ok: true }.to_json, log: "done log line",
    )
    @execution_err = @plan.executions.create!(
      status: :error, scheduled_at: today_noon - 1.hour, started_at: today_noon - 59.minutes,
      finished_at: today_noon - 58.minutes, result: { ok: false }.to_json, log: "boom log line",
    )
    @execution_calling = @plan.executions.create!(status: :calling, scheduled_at: today_noon + 1.hour, token: "tok-call-456")
  end


  # Bootstrap ignores hide() calls during the 300ms fade transition, so
  # wait briefly after opening before clicking the close button.
  def close_modal
    sleep 0.6
    within "#dataModal" do
      find(".btn-close").click
    end
    assert_no_selector "#dataModal.show"
  end

  def shot(name)
    FileUtils.mkdir_p(Rails.root.join("tmp/capybara/traversal"))
    save_screenshot(Rails.root.join("tmp/capybara/traversal/#{name}.png").to_s)
  end

  test "dashboard loads with stats and by-hour executions" do
    visit root_path
    assert_selector "h1", text: "Dashboard"
    assert_text "Executions today"
    assert_text "Errors / timeouts today"
    assert_text "Scheduler status"
    # seeded today: 3 executions, 1 active (calling), 1 error
    within ".card", text: "Executions today" do
      assert_text "3"
    end
    shot "dashboard"

    # click an execution chip -> execution show
    find("a[href='/executions/#{@execution_ok.id}']").click
    assert_current_path "/executions/#{@execution_ok.id}"
    assert_text "Nightly import"
  end

  test "executions index: search, filter, modal, popover, dropdown" do
    visit "/executions"
    assert_selector "form#search-executions"
    assert_text "Nightly import"
    shot "executions_index"

    # status pills present
    assert_text "succeeded", count: 1
    assert_text "error", count: 1
    assert_text "calling", count: 1

    # keyword auto-submit filters Other report in, then no-match empty state
    fill_in "Search plans", with: "ZZZnomatch"
    assert_text "No executions found"

    fill_in "Search plans", with: "Nightly"
    assert_text "Nightly import"

    # status checkbox filters to errors only
    check "Error"
    assert_text "error"
    assert_no_text "succeeded"
    uncheck "Error"
    assert_text "succeeded"

    # display-as switch to day view
    select "One day", from: "Display as"
    assert_text "All Detail"
    select "List", from: "Display as"
    assert_text "Nightly import"

    # Result modal (succeeded execution row)
    row = find("tr", text: "##{@execution_ok.id}")
    within(row) { click_link "Result" }
    assert_selector "#dataModal.show"
    within "#dataModal" do
      assert_text '"ok": true'
    end
    close_modal

    # Log modal
    row = find("tr", text: "##{@execution_ok.id}")
    within(row) { click_link "Log" }
    assert_selector "#dataModal.show"
    within "#dataModal" do
      assert_text "done log line"
    end
    close_modal

    # Token popover (first Token button belongs to the succeeded execution)
    first("button", text: "Token").click
    assert_selector ".popover", text: "tok-ok-123"
    shot "executions_popover"

    # Ops dropdown
    find_all("button", text: "Actions").first.click
    assert_selector ".dropdown-menu.show", text: "Delete"
  end

  test "plans index, show tabs, parameters modal" do
    visit "/plans"
    assert_text "Nightly import"
    assert_text "Other report"
    shot "plans_index"

    fill_in "Search by title", with: "Nightly"
    assert_text "Nightly import"
    assert_no_text "Other report"

    click_link "Nightly import"
    assert_current_path "/plans/#{@plan.id}"
    assert_selector ".nav-tabs .nav-link.active", text: "Schedules"
    assert_text "At 9:00 AM, only on Monday"

    within(".nav-tabs") { click_link "Executions" }
    assert_current_path "/plans/#{@plan.id}/executions"
    assert_selector ".nav-tabs .nav-link.active", text: "Executions"
    assert_text "Nightly import"

    visit "/plans/#{@plan.id}"
    click_link "Parameters"
    assert_selector "#dataModal.show"
    within "#dataModal" do
      assert_text "fast"
    end
    close_modal
    shot "plan_show"
  end

  test "routine edit: cron preview, preset, invalid config" do
    visit "/routines/#{@routine.id}/edit"
    assert_field "Config", with: "0 9 * * 1"
    assert_text "Next runs:"
    assert_text "Monday"
    shot "routine_edit"

    select "Every hour", from: "Cron preset"
    assert_field "Config", with: "0 * * * *"
    assert_text "Next runs:"

    fill_in "Config", with: "bogus-cron"
    assert_selector ".alert-danger", wait: 10
  end

  test "plan edit: JSON validation hint and format button" do
    visit "/plans/#{@plan.id}/edit"
    assert_field "Parameters (JSON)", with: /"mode": "fast"/m

    fill_in "Parameters (JSON)", with: "{not json"
    assert_text "Invalid JSON:"

    fill_in "Parameters (JSON)", with: '{"a":1}'
    assert_text "Valid JSON."

    click_button "Format JSON"
    assert_field "Parameters (JSON)", with: /"a": 1/
    shot "plan_edit"
  end

  test "applications, execution methods, users pages" do
    visit "/applications"
    assert_text "Web App"
    fill_in "Search by name", with: "ZZZ"
    assert_no_text "Web App"
    visit "/applications/#{@application.id}"
    assert_text "Web App"
    assert_text "Nightly import"

    visit "/execution_methods"
    assert_text "Deploy hook"
    fill_in "Search by title", with: "Ruby"
    assert_text "Ruby job"
    assert_no_text "Deploy hook"
    visit "/execution_methods/#{@em_http.id}"
    assert_text "Deploy hook"

    visit "/users"
    assert_text "lockedguy"
    assert_text "locked"
    visit "/users/#{@other_user.id}"
    assert_text "lockedguy"
    shot "users"
  end

  test "new and edit forms render for every resource" do
    visit "/plans/new"
    assert_selector "form"
    visit "/plans/#{@plan.id}/edit"
    assert_selector "form"

    visit "/applications/new"
    assert_selector "form"
    visit "/applications/#{@application.id}/edit"
    assert_selector "form"

    visit "/execution_methods/new"
    assert_selector "form"
    visit "/execution_methods/#{@em_ruby.id}/edit"
    assert_selector "form"

    visit "/users/new"
    assert_selector "form"
    visit "/users/#{@user.id}/edit"
    assert_selector "form"

    visit "/routines/new?item[plan_id]=#{@plan.id}"
    assert_selector "form"
    assert_text "Cron preset"
  end

  test "profile via user menu, theme toggle, home subpages" do
    visit root_path
    find("a.dropdown-toggle", text: @user.username).click
    assert_selector ".dropdown-menu.show", text: "Profile"
    click_link "Profile"
    assert_current_path "/home/profile"
    assert_text "User Profile"

    visit root_path
    before = evaluate_script("document.documentElement.dataset.bsTheme")
    find("button[aria-label='Toggle color theme']").click
    after = evaluate_script("document.documentElement.dataset.bsTheme")
    assert_not_equal before, after

    visit "/home/controls"
    assert_selector "h1", text: "Controls"
    accept_confirm { click_link "Ok" }
    assert_current_path "/home/controls"
    assert_selector ".alert-success", text: /ok/i

    visit "/home/info"
    assert_selector "h1", text: "Information"

    visit "/home/jobs"
    assert_selector "h1", text: "Jobs"
    assert_selector "iframe.jobs-frame"
  end

  test "execution show page" do
    visit "/executions/#{@execution_err.id}"
    assert_text "Nightly import"
    assert_text "error"
    click_link "Result"
    assert_selector "#dataModal.show"
    within "#dataModal" do
      assert_text '"ok": false'
    end
    shot "execution_show"
  end

  test "ops dropdown on plan detail is not clipped by responsive table" do
    visit "/plans/#{@plan.id}"
    find_all("button", text: "Actions").first.click
    assert_selector ".dropdown-menu.show"

    # The menu must be the topmost element at its own center point:
    # if .table-responsive's overflow clips it, elementFromPoint there
    # returns whatever is underneath instead of the menu.
    visible = evaluate_script(%q{
      (() => {
        const m = document.querySelector('.dropdown-menu.show')
        if (!m) return false
        const r = m.getBoundingClientRect()
        const el = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2)
        return !!(el && el.closest('.dropdown-menu') === m)
      })()
    })
    assert visible, "dropdown menu is clipped by its container"
    assert_selector ".dropdown-menu.show", text: "Delete"
    assert_selector ".dropdown-menu.show hr.dropdown-divider"
    assert_no_text '{:class=>' 
    shot "plan_detail_dropdown"
  end

  # Asserts the open dropdown menu is truly visible: its center point must
  # hit the menu itself (not clipped by an overflow ancestor) and its rect
  # must lie within the viewport.
  def assert_menu_fully_visible(label)
    assert_selector ".dropdown-menu.show", wait: 5
    state = evaluate_script(<<~JS)
      (() => {
        const m = document.querySelector('.dropdown-menu.show');
        if (!m) return { exists: false };
        const r = m.getBoundingClientRect();
        const hit = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
        return {
          exists: true,
          centerHit: !!(hit && hit.closest('.dropdown-menu') === m),
          top: r.top, bottom: r.bottom, left: r.left, right: r.right,
          vh: window.innerHeight, vw: window.innerWidth,
          pos: getComputedStyle(m).position
        };
      })()
    JS
    puts "DROPDOWN[#{label}]: #{state.inspect}"
    $stdout.flush
    assert state["exists"], "#{label}: menu did not open"
    assert state["centerHit"], "#{label}: menu center is clipped (#{state.inspect})"
    assert state["top"] >= -1 && state["bottom"] <= state["vh"] + 1, "#{label}: menu outside viewport vertically (#{state.inspect})"
    assert state["left"] >= -1 && state["right"] <= state["vw"] + 1, "#{label}: menu outside viewport horizontally (#{state.inspect})"
  end

  test "ops dropdowns fully visible on every list and detail page" do
    pages = {
      "dashboard_list" => "/?display_as=list",
      "executions_index" => "/executions",
      "plans_index" => "/plans",
      "plan_detail" => "/plans/#{@plan.id}",
      "applications_index" => "/applications",
      "application_detail" => "/applications/#{@application.id}",
      "execution_methods_index" => "/execution_methods",
      "execution_method_detail" => "/execution_methods/#{@em_http.id}",
      "users_index" => "/users",
      "user_detail" => "/users/#{@other_user.id}",
      "execution_detail" => "/executions/#{@execution_ok.id}",
    }
    pages.each do |label, path|
      visit path
      buttons = find_all("button", text: "Actions")
      if buttons.empty?
        puts "DROPDOWN[#{label}]: no Actions button on page"
        next
      end
      buttons.first.click
      assert_menu_fully_visible(label)
      assert_selector ".dropdown-menu.show hr.dropdown-divider"
      shot "dropdown_#{label}"
      find("body").send_keys(:escape)
    end
  end

  test "navbar user dropdown visible on desktop and mobile" do
    visit root_path
    page.driver.browser.manage.window.resize_to(1400, 1000)
    find("a.dropdown-toggle", text: @user.username).click
    assert_menu_fully_visible("navbar_desktop")
    shot "dropdown_navbar_desktop"

    page.driver.browser.manage.window.resize_to(390, 844)
    visit root_path
    find(".navbar-toggler").click
    assert_selector ".navbar-collapse.show"
    find("a.dropdown-toggle", text: @user.username).click
    assert_menu_fully_visible("navbar_mobile")
    shot "dropdown_navbar_mobile"
  end

  test "ops dropdown near viewport bottom stays in viewport" do
    visit "/plans"
    evaluate_script(<<~JS)
      (() => {
        const b = document.querySelector('.table-responsive [data-bs-toggle="dropdown"]');
        window.scrollTo(0, b.getBoundingClientRect().top + window.scrollY - window.innerHeight + 140);
      })()
    JS
    find_all("button", text: "Actions").first.click
    assert_menu_fully_visible("plans_bottom")
    shot "dropdown_plans_bottom"
  end

  test "ops dropdown after in-frame search reload" do
    visit "/executions"
    fill_in "Search plans", with: "Nightly"
    assert_text "Nightly import"
    find_all("button", text: "Actions").first.click
    assert_menu_fully_visible("executions_after_search")
    shot "dropdown_after_search"
  end
end
