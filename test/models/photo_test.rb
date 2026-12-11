require "test_helper"

# TDD : décrit le modèle Photo avant qu'il n'existe
class PhotoTest < ActiveSupport::TestCase
  setup do
    @category = Category.create!(name: "Concerts")
    @subcategory = Subcategory.create!(name: "Jimmy Set", description: "Concert du 12 mars", category: @category)
  end

  test "valid with colspan 1, 2 or 3" do
    [1, 2, 3].each do |value|
      photo = Photo.new(subcategory: @subcategory, colspan: value, position: 0)
      assert photo.valid?, "colspan #{value} devrait être valide"
    end
  end

  test "invalid with colspan outside 1..3" do
    [0, 4, -1].each do |value|
      photo = Photo.new(subcategory: @subcategory, colspan: value, position: 0)
      assert_not photo.valid?, "colspan #{value} ne devrait pas être valide"
    end
  end

  test "invalid without a subcategory" do
    photo = Photo.new(colspan: 1, position: 0)
    assert_not photo.valid?
  end

    test "acceptable_upload? rejects a non-image file" do
    file = fixture_file_upload("fake.txt", "text/plain")
    assert_not Photo.acceptable_upload?(file)
  end

  test "acceptable_upload? accepts a real image within size limit" do
    file = fixture_file_upload("test_photo.png", "image/png")
    assert Photo.acceptable_upload?(file)
  end

  test "acceptable_upload? rejects a file larger than the max size" do
    # fichier réel (type valide) dont on force la taille déclarée au-delà du seuil, pour isoler le check de taille
    oversized = fixture_file_upload("test_photo.png", "image/png")
    oversized.define_singleton_method(:size) { 21.megabytes }

    assert_not Photo.acceptable_upload?(oversized)
  end

  test "acceptable_upload? rejects a file larger than Cloudinary's own 10MB limit" do
    # Cloudinary refuse tout fichier > 10 Mo (confirmé par l'erreur réelle) ; notre check doit refléter cette vraie limite
    oversized = fixture_file_upload("test_photo.png", "image/png")
    oversized.define_singleton_method(:size) { 15.megabytes }

    assert_not Photo.acceptable_upload?(oversized)
  end

  test "destroying a photo purges its attached blob" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 1, position: 0)
    photo.image.attach(
      io: File.open(Rails.root.join("test/fixtures/files/test_photo.png")),
      filename: "test_photo.png",
      content_type: "image/png"
    )
    blob = photo.image.blob

    perform_enqueued_jobs do
      photo.destroy
    end

    assert_not ActiveStorage::Blob.exists?(blob.id)
  end

  test "title is optional" do
    photo = Photo.new(subcategory: @subcategory, colspan: 1, position: 0)
    assert photo.valid?
    assert_nil photo.title
  end

  test "can be created with a title" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 1, position: 0, title: "Set de clôture")
    assert_equal "Set de clôture", photo.title
  end

  test "landscape? is true when width is greater than height" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 1, position: 0)
    photo.update_columns(width: 2000, height: 1000)
    assert photo.landscape?
  end

  test "landscape? is false when height is greater than or equal to width" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 1, position: 0)
    photo.update_columns(width: 1000, height: 2000)
    assert_not photo.landscape?
  end

  test "mosaic_crop_ratio returns 8:5 for colspan 2 when landscape" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 2, position: 0)
    photo.update_columns(width: 2000, height: 1000)
    assert_equal "8:5", photo.mosaic_crop_ratio(2)
  end

  test "mosaic_crop_ratio returns 12:5 for colspan 3 when landscape" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 3, position: 0)
    photo.update_columns(width: 2000, height: 1000)
    assert_equal "12:5", photo.mosaic_crop_ratio(3)
  end

  test "mosaic_crop_ratio stays 4:5 for colspan 1 even when landscape" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 1, position: 0)
    photo.update_columns(width: 2000, height: 1000)
    assert_equal "4:5", photo.mosaic_crop_ratio(1)
  end

  test "mosaic_crop_ratio stays 4:5 when not landscape, regardless of colspan" do
    photo = Photo.create!(subcategory: @subcategory, colspan: 3, position: 0)
    photo.update_columns(width: 1000, height: 2000)
    assert_equal "4:5", photo.mosaic_crop_ratio(3)
  end
end
