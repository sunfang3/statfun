require "test_helper"

class DatasetTest < ActiveSupport::TestCase
  test "valid dataset belongs to user" do
    dataset = Dataset.new(
      user: users(:student),
      name: "test.csv",
      status: :ready,
      row_count: 3,
      column_metadata: [{ "name" => "age", "type" => "numeric" }],
      raw_data: { "age" => [21, 22, 23] }
    )
    assert dataset.valid?
  end

  test "invalid without name" do
    dataset = Dataset.new(user: users(:student), status: :ready)
    assert_not dataset.valid?
    assert_includes dataset.errors[:name], "不能为空字符"
  end

  test "invalid without user" do
    dataset = Dataset.new(name: "test.csv", status: :ready)
    assert_not dataset.valid?
    assert_includes dataset.errors[:user], "必须存在"
  end

  test "status enum values" do
    assert_equal 0, Dataset.statuses[:pending]
    assert_equal 1, Dataset.statuses[:ready]
    assert_equal 2, Dataset.statuses[:error]
  end

  test "default status is pending" do
    dataset = Dataset.create!(user: users(:student), name: "test.csv")
    assert dataset.pending?
  end

  test "columns returns column names from metadata" do
    dataset = Dataset.new(
      column_metadata: [
        { "name" => "age", "type" => "numeric" },
        { "name" => "gender", "type" => "categorical" }
      ]
    )
    assert_equal ["age", "gender"], dataset.columns
  end

  test "columns returns empty array for nil metadata" do
    dataset = Dataset.new
    assert_equal [], dataset.columns
  end

  test "column_type returns type for given column" do
    dataset = Dataset.new(
      column_metadata: [{ "name" => "age", "type" => "numeric" }]
    )
    assert_equal "numeric", dataset.column_type("age")
    assert_nil dataset.column_type("nonexistent")
  end

  test "values_for returns array for column" do
    dataset = Dataset.new(
      raw_data: { "age" => [21, 22, 23] }
    )
    assert_equal [21, 22, 23], dataset.values_for("age")
    assert_equal [], dataset.values_for("nonexistent")
  end

  test "preview returns first N rows as array of hashes" do
    dataset = Dataset.new(
      row_count: 3,
      column_metadata: [
        { "name" => "age", "type" => "numeric" },
        { "name" => "name", "type" => "categorical" }
      ],
      raw_data: {
        "age" => [21, 22, 23],
        "name" => ["A", "B", "C"]
      }
    )
    preview = dataset.preview(2)
    assert_equal 2, preview.size
    assert_equal({ "age" => 21, "name" => "A" }, preview[0])
    assert_equal({ "age" => 22, "name" => "B" }, preview[1])
  end

  test "preview returns empty array when no metadata" do
    dataset = Dataset.new
    assert_equal [], dataset.preview
  end

  test "built_in scope" do
    Dataset.create!(user: users(:teacher), name: "builtin", built_in: true)
    Dataset.create!(user: users(:student), name: "uploaded", built_in: false)

    assert_equal 1, Dataset.built_in.count
    assert_equal 1, Dataset.user_uploaded.count
  end

  test "validates column_metadata and raw_data when ready" do
    dataset = Dataset.new(user: users(:student), name: "test", status: :ready)
    assert_not dataset.valid?
    assert_includes dataset.errors[:column_metadata], "不能为空字符"
  end
end
