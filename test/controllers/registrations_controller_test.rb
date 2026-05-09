require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "new registration page renders" do
    get new_registration_path
    assert_response :success
    assert_select "h1", "注册"
  end

  test "redirects if already signed in" do
    sign_in users(:student)
    get new_registration_path
    assert_redirected_to root_path
  end

  test "register as student with valid data" do
    assert_difference "User.count", 1 do
      post registration_path, params: {
        user: {
          email: "newstudent@test.com",
          name: "新同学",
          password: "Secret1*3*5*",
          password_confirmation: "Secret1*3*5*",
          role: "student"
        }
      }
    end

    assert_redirected_to root_path
    assert_equal "注册成功", flash[:notice]
    assert User.last.student?
  end

  test "register as teacher with valid data" do
    post registration_path, params: {
      user: {
        email: "newteacher@test.com",
        name: "新老师",
        password: "Secret1*3*5*",
        password_confirmation: "Secret1*3*5*",
        role: "teacher"
      }
    }

    assert_redirected_to root_path
    assert User.last.teacher?
  end

  test "register auto-login after signup" do
    post registration_path, params: {
      user: {
        email: "autologin@test.com",
        name: "自动登录",
        password: "Secret1*3*5*",
        password_confirmation: "Secret1*3*5*",
        role: "student"
      }
    }

    assert_equal User.last.id, session[:user_id]
  end

  test "register with duplicate email fails" do
    assert_no_difference "User.count" do
      post registration_path, params: {
        user: {
          email: "student@statfun.test",
          name: "重复",
          password: "Secret1*3*5*",
          password_confirmation: "Secret1*3*5*",
          role: "student"
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes flash[:alert], "邮箱"
  end

  test "register with blank name fails" do
    assert_no_difference "User.count" do
      post registration_path, params: {
        user: {
          email: "noname@test.com",
          name: "",
          password: "Secret1*3*5*",
          password_confirmation: "Secret1*3*5*",
          role: "student"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "register with short password fails" do
    assert_no_difference "User.count" do
      post registration_path, params: {
        user: {
          email: "shortpw@test.com",
          name: "短密码",
          password: "12345",
          password_confirmation: "12345",
          role: "student"
        }
      }
    end

    assert_response :unprocessable_entity
  end
end
