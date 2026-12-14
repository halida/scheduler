require 'test_helper'

# Routes are drawn lazily in test; execute the reloader once so Devise
# mappings and url helpers exist before sign_in / requests.
Rails.application.routes_reloader.execute

class UiPagesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "ui@example.com", username: "ui", password: "password123")
    sign_in @user

    @application = Application.create!(name: "Web App", description: "Main web application")
    @em = ExecutionMethod.create!(title: "Deploy hook", execution_type: :http, parameters: { site: "https://example.com" })
    @plan = Plan.create!(
      title: "Nightly import", description: "Imports nightly data",
      application: @application, execution_method: @em,
      parameters: { "mode" => "fast" }, waiting: 30,
    )
    @routine = @plan.routines.create!(config: "0 9 * * 1", timezone: "UTC")
    @execution = @plan.executions.create!(status: :succeeded, scheduled_at: Time.current, result: { ok: true }.to_json, log: "done")
  end

  test "dashboard renders stats, search frame and status card" do
    get "/"
    assert_response :success
    assert_select "turbo-frame#dashboard-executions"
    assert_match "Executions today", response.body
    assert_match "Scheduler status", response.body
  end

  test "executions index renders search frame" do
    get "/executions"
    assert_response :success
    assert_select "turbo-frame#executions-list"
    assert_select "form#search-executions"
    assert_select "option[value=list][selected]"
    assert_match "Nightly import", response.body
  end

  test "plans index and show render" do
    get "/plans"
    assert_response :success
    assert_select "turbo-frame#plans-list"
    assert_match "Nightly import", response.body

    get "/plans/#{@plan.id}"
    assert_response :success
    assert_match "Schedules", response.body

    get "/plans/#{@plan.id}/executions"
    assert_response :success
    assert_select "turbo-frame#plan-executions"
  end

  test "applications and execution methods render" do
    get "/applications"
    assert_response :success
    assert_select "turbo-frame#applications-list"

    get "/applications/#{@application.id}"
    assert_response :success
    assert_match "Web App", response.body

    get "/execution_methods"
    assert_response :success
    assert_select "turbo-frame#execution-methods-list"

    get "/execution_methods/#{@em.id}"
    assert_response :success
    assert_match "Deploy hook", response.body
  end

  test "users pages render" do
    get "/users"
    assert_response :success
    assert_match "ui@example.com", response.body

    get "/users/#{@user.id}"
    assert_response :success

    get "/home/profile"
    assert_response :success
    assert_match "User Profile", response.body
  end

  test "execution show renders plan and execution tables" do
    get "/executions/#{@execution.id}"
    assert_response :success
    assert_match "Nightly import", response.body
  end

  test "edit forms render" do
    get "/plans/#{@plan.id}/edit"
    assert_response :success
    assert_match "Parameters (JSON)", response.body

    get "/applications/#{@application.id}/edit"
    assert_response :success

    get "/execution_methods/#{@em.id}/edit"
    assert_response :success

    get "/users/#{@user.id}/edit"
    assert_response :success

    get "/routines/#{@routine.id}/edit"
    assert_response :success
    assert_match "Cron preset", response.body
  end

  test "new forms render" do
    get "/plans/new"
    assert_response :success

    get "/applications/new"
    assert_response :success

    get "/execution_methods/new"
    assert_response :success

    get "/users/new"
    assert_response :success

    get "/routines/new?item[plan_id]=#{@plan.id}"
    assert_response :success
  end

  test "home subpages render" do
    get "/home/controls"
    assert_response :success

    get "/home/info"
    assert_response :success

    get "/home/jobs"
    assert_response :success
    assert_match "Mission Control Jobs", response.body
  end
end
