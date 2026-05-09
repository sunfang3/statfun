class DatasetParser
  MAX_PREVIEW_ROWS = 1000
  SUPPORTED_TYPES = %w[text/csv application/csv application/vnd.ms-excel application/vnd.openxmlformats-officedocument.spreadsheetml.sheet].freeze

  def initialize(file)
    @file = file
  end

  def call
    return Result.failure("请选择文件") if @file.nil?
    return Result.failure("不支持的文件格式") unless supported_type?

    content = read_file
    return Result.failure("文件为空") if content.blank?

    rows = parse_content(content)
    return Result.failure("文件无有效数据行") if rows.empty?

    columns_data = build_columnar_data(rows)
    column_meta = infer_column_types(columns_data)

    Result.success(
      column_metadata: column_meta,
      raw_data: columns_data,
      row_count: rows.size
    )
  rescue CSV::MalformedCSVError => e
    Result.failure("文件格式错误：#{e.message}")
  rescue EncodingError => e
    Result.failure("文件编码异常，请保存为 UTF-8 格式")
  rescue => e
    Result.failure("文件解析失败：#{e.message}")
  end

  private

  def supported_type?
    return true if @file.respond_to?(:content_type) && SUPPORTED_TYPES.include?(@file.content_type)
    # Fall back to extension check
    ext = File.extname(@file.original_filename).downcase
    %w[.csv .xls .xlsx].include?(ext)
  end

  def read_file
    if defined?(StringIO) && @file.is_a?(StringIO)
      @file.read.force_encoding("UTF-8")
    elsif @file.respond_to?(:tempfile)
      File.binread(@file.tempfile.path).force_encoding("UTF-8")
    else
      @file.read.force_encoding("UTF-8")
    end
  end

  def parse_content(content)
    ext = File.extname(@file.original_filename).downcase
    if %w[.xls .xlsx].include?(ext)
      parse_excel(@file)
    else
      parse_csv(content)
    end
  end

  def parse_csv(content)
    csv_content = ensure_utf8(content)
    rows = []
    CSV.parse(csv_content, headers: true).each_with_index do |row, i|
      break if i >= MAX_PREVIEW_ROWS
      rows << row.to_h
    end
    rows
  end

  def parse_excel(file)
    require "roo"
    spreadsheet = Roo::Spreadsheet.open(file.tempfile || file)
    sheet = spreadsheet.sheet(0)
    headers = sheet.row(1).map(&:to_s)
    rows = []
    (2..[sheet.last_row, MAX_PREVIEW_ROWS + 1].min).each do |i|
      values = sheet.row(i)
      row = {}
      headers.each_with_index { |h, idx| row[h] = values[idx] }
      rows << row
    end
    rows
  rescue LoadError
    Result.failure("Excel 解析需要安装 roo gem，请运行: gem install roo")
  end

  def ensure_utf8(content)
    # Try UTF-8
    return content if content.valid_encoding?

    # Try GBK (common for Chinese CSV files)
    %w[GBK GB2312].each do |enc|
      begin
        encoded = content.encode("UTF-8", enc)
        return encoded if encoded.valid_encoding?
      rescue EncodingError
        next
      end
    end

    # Last resort: force UTF-8 with replacement chars
    content.encode("UTF-8", invalid: :replace, undef: :replace, replace: "?")
  end

  def build_columnar_data(rows)
    return {} if rows.empty?

    columns = rows.first.keys
    data = {}
    columns.each do |col|
      data[col] = rows.map { |r| r[col] }
    end
    data
  end

  def infer_column_types(columns_data)
    columns_data.map do |name, values|
      types = values.map { |v| classify_value(v) }.uniq
      inferred = if types.include?("numeric")
        "numeric"
      else
        "categorical"
      end
      { "name" => name, "type" => inferred }
    end
  end

  def classify_value(value)
    return "missing" if value.nil? || value.to_s.strip.empty?
    return "numeric" if value.to_s.match?(/\A-?\d+\.?\d*\z/)
    "categorical"
  end

  Result = Struct.new(:success?, :payload, :error, keyword_init: true) do
    def self.success(payload) = new(success?: true, payload: payload)
    def self.failure(error) = new(success?: false, error: error)
  end
end
