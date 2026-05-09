require "test_helper"

class DatasetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:student)
  end

  test "index page requires authentication" do
    sign_out
    get datasets_path
    assert_redirected_to new_session_path
  end

  test "index page renders" do
    get datasets_path
    assert_response :success
    assert_select "h1", "我的数据"
  end

  test "new page renders" do
    get new_dataset_path
    assert_response :success
    assert_select "h1", "上传数据"
  end

  test "create with valid CSV file" do
    csv_file = fixture_file_upload("test.csv", "text/csv")

    assert_difference "Dataset.count", 1 do
      post datasets_path, params: { dataset: { file: csv_file } }
    end

    dataset = Dataset.last
    assert_redirected_to dataset_path(dataset)
    assert_equal "数据导入成功", flash[:notice]
    assert_equal "test", dataset.name
    assert dataset.ready?
  end

  test "create with no file" do
    post datasets_path, params: { dataset: { file: nil } }

    assert_redirected_to new_dataset_path
    assert_equal "请选择文件", flash[:alert]
  end

  test "create with unsupported file type" do
    png_file = fixture_file_upload("image.png", "image/png")

    assert_no_difference "Dataset.count" do
      post datasets_path, params: { dataset: { file: png_file } }
    end

    assert_response :unprocessable_entity
    assert_equal "不支持的文件格式", flash[:alert]
  end

  test "show page renders" do
    dataset = Dataset.create!(
      user: users(:student),
      name: "mydata.csv",
      status: :ready,
      row_count: 2,
      column_metadata: [{ "name" => "x", "type" => "numeric" }],
      raw_data: { "x" => [1, 2] }
    )

    get dataset_path(dataset)
    assert_response :success
    assert_select "h1", "mydata.csv"
  end

  test "show page only accessible to owner" do
    other_dataset = Dataset.create!(
      user: users(:teacher),
      name: "teacher_data.csv",
      status: :ready,
      row_count: 1,
      column_metadata: [{ "name" => "x", "type" => "numeric" }],
      raw_data: { "x" => [1] }
    )

    get dataset_path(other_dataset)
    assert_response :not_found
  end

  test "destroy removes dataset" do
    dataset = Dataset.create!(
      user: users(:student),
      name: "todelete.csv",
      status: :ready,
      row_count: 1,
      column_metadata: [{ "name" => "x", "type" => "numeric" }],
      raw_data: { "x" => [1] }
    )

    assert_difference "Dataset.count", -1 do
      delete dataset_path(dataset)
    end

    assert_redirected_to datasets_path
    assert_equal "数据已删除", flash[:notice]
  end
end
