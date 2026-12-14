require 'test_helper'

class HasParametersTest < ActiveSupport::TestCase

  test "parameters_text returns stored parameters after reload" do
    em = ExecutionMethod.create!(title: "EM", execution_type: :no)
    plan = Plan.create!(title: "P", execution_method: em, parameters: { "mode" => "fast" })

    reloaded = Plan.find(plan.id)
    assert_equal({ "mode" => "fast" }, JSON.parse(reloaded.parameters_text))
  end

  test "parameters_text returns submitted text and persists symbolized keys" do
    em = ExecutionMethod.create!(title: "EM", execution_type: :no)
    plan = Plan.create!(title: "P", execution_method: em, parameters_text: '{"a": 1}')

    assert_equal({ "a" => 1 }, JSON.parse(plan.parameters_text))
    assert_equal({ a: 1 }, Plan.find(plan.id).parameters)
  end

  test "parameters_text is blank for a new record without parameters" do
    assert_nil Plan.new.parameters_text
  end

  test "invalid JSON text adds a validation error" do
    plan = Plan.new(parameters_text: "{not json")
    plan.valid?
    assert plan.errors[:parameters_text].present?
  end

end
