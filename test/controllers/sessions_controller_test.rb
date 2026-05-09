require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "new session page renders" do
    get new_session_path
    assert_response :success
    assert_select "h1", "登录"
  end

  test "redirects if already signed in" do
    sign_in users(:student)
    get new_session_path
    assert_redirected_to root_path
  end

  test "login with valid credentials as student" do
    post session_path, params: { email: "student@statfun.test", password: "Secret1*3*5*" }
    assert_redirected_to root_path
    assert_equal "登录成功", flash[:notice]
    assert_equal users(:student).id, session[:user_id]
  end

  test "login with valid credentials as teacher" do
    post session_path, params: { email: "teacher@statfun.test", password: "Secret1*3*5*" }
    assert_redirected_to root_path
    assert_equal users(:teacher).id, session[:user_id]
  end

  test "login with wrong password" do
    post session_path, params: { email: "student@statfun.test", password: "wrong" }
    assert_response :unprocessable_entity
    assert_equal "邮箱或密码错误", flash[:alert]
    assert_nil session[:user_id]
  end

  test "login with non-existent email" do
    post session_path, params: { email: "nobody@test.com", password: "Secret1*3*5*" }
    assert_response :unprocessable_entity
    assert_equal "邮箱或密码错误", flash[:alert]
  end

  test "login with blank fields" do
    post session_path, params: { email: "", password: "" }
    assert_response :unprocessable_entity
    assert_equal "邮箱或密码错误", flash[:alert]
  end

  test "logout clears session" do
    sign_in users(:student)
    assert_equal users(:student).id, session[:user_id]

    delete session_path
    assert_redirected_to new_session_path
    assert_equal "已退出登录", flash[:notice]
    assert_nil session[:user_id]
  end
end
