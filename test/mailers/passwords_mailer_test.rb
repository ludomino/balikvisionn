require "test_helper"

class PasswordsMailerTest < ActionMailer::TestCase
  test "reset sends an email to the user's address" do
    user = users(:one)

    email = PasswordsMailer.reset(user).deliver_now

    assert_emails 1
    assert_equal [user.email_address], email.to
    assert_equal "Reset your password", email.subject
  end
end
