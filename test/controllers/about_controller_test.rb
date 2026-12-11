require "test_helper"

class AboutControllerTest < ActionDispatch::IntegrationTest
  test "show displays the biography" do
    AboutPage.instance.update!(biography: "Photographe passionné depuis 10 ans.")

    get about_path

    assert_response :success
    assert_select "body", text: /Photographe passionné depuis 10 ans/
  end

  test "show works even when no biography has been entered yet" do
    get about_path

    assert_response :success
  end

  test "show renders rich text formatting from the biography instead of escaping it" do
    AboutPage.instance.update!(biography: "<p><strong>Texte en gras</strong></p>")

    get about_path

    assert_response :success
    assert_select ".bio-content strong", text: "Texte en gras"
  end

  test "show marks the contact form's message field as required" do
    get about_path
    assert_select "textarea[name='contact[message]'][required]"
  end
end
