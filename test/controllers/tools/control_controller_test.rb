require "test_helper"

class Tools::ControlControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get tools_control_index_url
    assert_response :success
  end
end
