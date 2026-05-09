require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "valid user with all required fields" do
    user = User.new(email: "test@example.com", name: "测试", password: "Secret1*3*5*", role: :student)
    assert user.valid?
  end

  test "invalid without email" do
    user = User.new(name: "测试", password: "Secret1*3*5*", role: :student)
    assert_not user.valid?
    assert_includes user.errors[:email], "不能为空字符"
  end

  test "invalid with duplicate email" do
    user = User.new(email: "teacher@statfun.test", name: "测试", password: "Secret1*3*5*", role: :student)
    assert_not user.valid?
    assert_includes user.errors[:email], "已经被使用"
  end

  test "invalid without name" do
    user = User.new(email: "test@example.com", password: "Secret1*3*5*", role: :student)
    assert_not user.valid?
    assert_includes user.errors[:name], "不能为空字符"
  end

  test "invalid with short password" do
    user = User.new(email: "test@example.com", name: "测试", password: "12345", role: :student)
    assert_not user.valid?
    assert_includes user.errors[:password], "过短（最短为 6 个字符）"
  end

  test "normalizes email to lowercase" do
    user = User.new(email: "TEST@Example.COM", name: "测试", password: "Secret1*3*5*", role: :student)
    user.valid?
    assert_equal "test@example.com", user.email
  end

  test "role enum values" do
    assert_equal 0, User.roles[:student]
    assert_equal 1, User.roles[:teacher]
  end

  test "teacher? returns true for teacher role" do
    assert users(:teacher).teacher?
    assert_not users(:teacher).student?
  end

  test "student? returns true for student role" do
    assert users(:student).student?
    assert_not users(:student).teacher?
  end

  test "authenticate with correct password" do
    assert users(:teacher).authenticate("Secret1*3*5*")
  end

  test "authenticate fails with wrong password" do
    assert_not users(:teacher).authenticate("wrong")
  end
end
