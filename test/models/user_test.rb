require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "a new user starts today" do
    assert_equal Date.current, User.new.start_date
  end

  test "the start date can be set to an earlier day" do
    user = User.new(start_date: "2001-12-01")
    assert_equal Date.new(2001, 12, 1), user.start_date
  end

  test "a user needs a start date" do
    user = users(:one)
    user.start_date = nil
    assert_not user.valid?
    assert user.errors.added?(:start_date, :blank)
  end

  test "years of service count whole years" do
    user = User.new(start_date: Date.new(2001, 12, 1))
    assert_equal 24, user.years_of_service(Date.new(2026, 11, 30))
    assert_equal 25, user.years_of_service(Date.new(2026, 12, 1))
    assert_equal 0, User.new(start_date: Date.new(2027, 1, 1)).years_of_service(Date.new(2026, 12, 1))
  end

  test "years of service work for a start on 29 February" do
    user = User.new(start_date: Date.new(2004, 2, 29))
    assert_equal 21, user.years_of_service(Date.new(2026, 2, 28))
    assert_equal 22, user.years_of_service(Date.new(2026, 3, 1))
  end
end
