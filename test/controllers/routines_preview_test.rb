require 'test_helper'

# Devise mappings are registered when routes draw; draw them once at load
# time so sign_in works before the first request in this process.
Rails.application.routes_reloader.execute

class RoutinesPreviewTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "preview@example.com", username: "preview", password: "password123")
  end

  def sign_in_test_user
    sign_in @user
  end

  test "preview returns description and next runs" do
    sign_in_test_user
    post "/routines/preview",
      params: { config: "0 9 * * 1", timezone: "UTC", modify: 0 }, as: :json

    assert_response :success
    json = JSON.parse(response.body)
    assert json["description"].present?
    assert_equal 5, json["next_runs"].length
    assert json["next_runs"].all? { |t| t.include?("09:00:00") }
  end

  test "preview reports invalid cron config as error" do
    sign_in_test_user
    post "/routines/preview",
      params: { config: "bogus", timezone: "UTC", modify: 0 }, as: :json

    assert_response :success
    json = JSON.parse(response.body)
    assert json["error"].present?
  end

  test "preview requires login" do
    post "/routines/preview",
      params: { config: "0 9 * * 1", timezone: "UTC", modify: 0 }, as: :json
    assert_response :unauthorized
  end
end
