require "test_helper"

class PhotosHelperTest < ActionView::TestCase
  # Double minimal pour photo.image : le vrai service de stockage en test
  # (:test, sur disque) ignore silencieusement les options Cloudinary comme
  # aspect_ratio/crop au lieu de les refleter dans l'URL generee -- impossible
  # de les verifier en inspectant une vraie URL. On capture plutot les options
  # exactement telles que le helper les transmet.
  class FakePhotoAttachment
    attr_reader :captured_options

    def attached?
      true
    end

    def url(**options)
      @captured_options = options
      "https://example.com/fake.jpg"
    end
  end

  setup do
    category = Category.create!(name: "Concerts")
    subcategory = Subcategory.create!(name: "Jimmy Set", description: "Concert du 12 mars", category: category)
    @photo = Photo.create!(subcategory: subcategory, colspan: 1, position: 0)
  end

  test "returns nil when no image is attached" do
    assert_nil photo_lightbox_url(@photo)
  end

  test "crops to 4:5 when the photo is portrait" do
    @photo.update_columns(width: 1000, height: 2000)
    fake_image = FakePhotoAttachment.new

    stub_photo_image(@photo, fake_image) { photo_lightbox_url(@photo) }

    assert_equal "4:5", fake_image.captured_options[:aspect_ratio]
    assert_equal :fill, fake_image.captured_options[:crop]
  end

  test "does not crop when the photo is landscape (montre la photo entiere dans la lightbox)" do
    @photo.update_columns(width: 2000, height: 1000)
    fake_image = FakePhotoAttachment.new

    stub_photo_image(@photo, fake_image) { photo_lightbox_url(@photo) }

    assert_equal :limit, fake_image.captured_options[:crop]
    assert_nil fake_image.captured_options[:aspect_ratio]
  end

  private

  # Remplace temporairement photo.image par le double -- evite une dependance
  # a minitest/mock (Object#stub n'est pas charge dans ce projet) : methode
  # singleton posee puis retiree, pure logique Ruby.
  def stub_photo_image(photo, fake_image)
    photo.define_singleton_method(:image) { fake_image }
    yield
  ensure
    photo.singleton_class.send(:remove_method, :image)
  end
end
