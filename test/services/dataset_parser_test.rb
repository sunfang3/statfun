require "test_helper"

class DatasetParserTest < ActiveSupport::TestCase
  test "parses valid CSV with numeric and categorical columns" do
    csv_content = "name,age,score\nAlice,21,85\nBob,22,90\nCarol,20,78"
    file = mock_upload("test.csv", "text/csv", csv_content)

    result = DatasetParser.new(file).call

    assert result.success?
    assert_equal 3, result.payload[:row_count]
    assert_equal 3, result.payload[:column_metadata].size
    assert_equal "numeric", result.payload[:column_metadata].find { |c| c["name"] == "age" }.dig("type")
    assert_equal "categorical", result.payload[:column_metadata].find { |c| c["name"] == "name" }.dig("type")
    assert_equal [21, 22, 20], result.payload[:raw_data]["age"].map(&:to_i)
  end

  test "parses CSV with Chinese column names" do
    csv_content = "姓名,年龄,成绩\n张三,21,85\n李四,22,90"
    file = mock_upload("data.csv", "text/csv", csv_content)

    result = DatasetParser.new(file).call

    assert result.success?
    assert_includes result.payload[:column_metadata].map { |c| c["name"] }, "姓名"
    assert_equal ["张三", "李四"], result.payload[:raw_data]["姓名"]
  end

  test "rejects nil file" do
    result = DatasetParser.new(nil).call

    assert_not result.success?
    assert_equal "请选择文件", result.error
  end

  test "rejects empty CSV" do
    file = mock_upload("empty.csv", "text/csv", "")
    result = DatasetParser.new(file).call

    assert_not result.success?
    assert_equal "文件为空", result.error
  end

  test "rejects unsupported file type" do
    file = mock_upload("image.png", "image/png", "binarydata")
    result = DatasetParser.new(file).call

    assert_not result.success?
    assert_equal "不支持的文件格式", result.error
  end

  test "handles CSV with missing values" do
    csv_content = "name,age,score\nAlice,21,\nBob,,90\n,22,78"
    file = mock_upload("missing.csv", "text/csv", csv_content)

    result = DatasetParser.new(file).call

    assert result.success?
    assert_equal [nil, "90", "78"], result.payload[:raw_data]["score"]
  end

  test "classifies negative numbers as numeric" do
    csv_content = "value\n-5\n0\n3.14\n-2.7"
    file = mock_upload("numbers.csv", "text/csv", csv_content)

    result = DatasetParser.new(file).call

    assert result.success?
    assert_equal "numeric", result.payload[:column_metadata].first["type"]
  end

  test "handles CSV with only headers and no data rows" do
    csv_content = "name,age\n"
    file = mock_upload("headeronly.csv", "text/csv", csv_content)

    result = DatasetParser.new(file).call

    assert_not result.success?
    assert_equal "文件无有效数据行", result.error
  end

  private

  def mock_upload(filename, content_type, content)
    tempfile = Tempfile.new(["test", File.extname(filename)])
    tempfile.write(content)
    tempfile.rewind

    uploaded = ActionDispatch::Http::UploadedFile.new(
      tempfile: tempfile,
      filename: filename,
      type: content_type
    )
    uploaded
  end
end
