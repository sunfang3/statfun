module SessionTestHelper
  def sign_in(user)
    post session_path, params: { email: user.email, password: "Secret1*3*5*" }
  end

  def sign_out
    delete session_path
  end

  def signed_cookie
    cookies.signed
  end
end
