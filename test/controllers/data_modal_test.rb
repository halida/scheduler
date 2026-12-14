require 'test_helper'

# Devise mappings are registered when routes draw; draw them once at load
# time so sign_in works before the first request in this process.
Rails.application.routes_reloader.execute

class DataModalTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in User.create!(email: "modal@example.com", username: "modal", password: "password123")
    em = ExecutionMethod.create!(title: "EM", execution_type: :no)
    @plan = Plan.create!(title: "Modal Plan", execution_method: em, parameters: { "color" => "blue" })
    @execution = @plan.executions.create!(
      status: :succeeded,
      result: { ok: true }.to_json,
      log: "hello log line",
    )
  end

  test "execution result fragment renders inside modal frame without layout" do
    get result_execution_path(@execution)
    assert_response :success
    assert_select "turbo-frame#data-modal-frame"
    assert_match "ok", response.body
    assert_match "true", response.body
  end

  test "execution log fragment renders log text" do
    get log_execution_path(@execution)
    assert_response :success
    assert_match "hello log line", response.body
  end

  test "plan parameters fragment renders parameter table" do
    get parameters_plan_path(@plan)
    assert_response :success
    assert_match "color", response.body
    assert_match "blue", response.body
  end
end
