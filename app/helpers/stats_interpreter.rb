module StatsInterpreter
  # Generate a 1-3 sentence plain-language interpretation of analysis results.
  # Called from views to add human-readable summary above statistical tables.

  def interpret(results)
    return "" unless results.is_a?(Hash)

    case
    when results.key?("significant") && results["p_value"]
      interpret_significance_test(results)
    when results.values.first.is_a?(Hash) && results.values.first.key?("mean")
      interpret_descriptive(results)
    else
      ""
    end
  end

  private

  def interpret_significance_test(results)
    sig = results["significant"]
    p_val = results["p_value"]
    method = results["test"] || "统计分析"

    base = case method
    when /t 检验/ then interpret_ttest(results)
    when /卡方/ then interpret_chisquare(results)
    when /相关/ then interpret_correlation(results)
    when /回归/ then interpret_regression(results)
    when /方差/ then interpret_anova(results)
    else generic_interpretation(results)
    end

    base
  end

  def interpret_descriptive(results)
    cols = results.keys
    parts = cols.map do |col|
      s = results[col]
      "#{col}（n=#{s["n"]}，均值=#{fmt(s["mean"])}，标准差=#{fmt(s["std"])}）"
    end
    "数据共包含 #{cols.size} 个变量。#{parts.join("；")}。"
  end

  def interpret_ttest(results)
    sig = results["significant"]
    p = results["p_value"]
    method = results["test"]

    if sig
      "#{method}结果表明存在显著差异（t=#{fmt(results["statistic"])}，#{fmt_p(p)}）。"
    else
      "#{method}结果表明不存在显著差异（t=#{fmt(results["statistic"])}，#{fmt_p(p)}）。"
    end
  end

  def interpret_chisquare(results)
    sig = results["significant"]
    p = results["p_value"]

    if sig
      "卡方检验结果表明两个分类变量之间存在显著关联（χ²=#{fmt(results["statistic"])}，#{fmt_p(p)}）。"
    else
      "卡方检验结果表明两个分类变量之间不存在显著关联（χ²=#{fmt(results["statistic"])}，#{fmt_p(p)}）。"
    end
  end

  def interpret_correlation(results)
    sig = results["significant"]
    r = results["correlation"]
    strength = results["strength"] || ""
    p = results["p_value"]
    dir = r >= 0 ? "正" : "负"
    method = results["test"]

    if sig
      "#{method}结果表明两变量呈显著#{dir}相关（r=#{fmt(r)}，#{fmt_p(p)}），相关强度为#{strength}。"
    else
      "#{method}结果表明两变量之间不存在显著相关关系（r=#{fmt(r)}，#{fmt_p(p)}）。"
    end
  end

  def interpret_regression(results)
    sig = results["significant"]
    r2 = results["r_squared"]
    p = results["p_value"]
    preds = Array(results["predictors"]).join("、")
    outcome = results["outcome"]

    if sig
      "回归模型显著（F=#{fmt(results["f_statistic"])}，#{fmt_p(p)}），R²=#{fmt(r2)}。自变量 #{preds} 对因变量 #{outcome} 具有显著预测作用。"
    else
      "回归模型不显著（F=#{fmt(results["f_statistic"])}，#{fmt_p(p)}），R²=#{fmt(r2)}。"
    end
  end

  def interpret_anova(results)
    sig = results["significant"]
    p = results["p_value"]
    f = results["statistic"]

    if sig
      "单因素方差分析结果表明不同组别之间存在显著差异（F=#{fmt(f)}，#{fmt_p(p)}，η²=#{fmt(results["eta_squared"])}）。"
    else
      "单因素方差分析结果表明不同组别之间不存在显著差异（F=#{fmt(f)}，#{fmt_p(p)}）。"
    end
  end

  def generic_interpretation(results)
    sig = results["significant"]
    p = results["p_value"]
    sig ? "分析结果表明存在显著差异（#{fmt_p(p)}）。" : "分析结果表明差异不显著（#{fmt_p(p)}）。"
  end

  def fmt(value, precision = 3)
    return "—" if value.nil?
    num = value.is_a?(Float) ? value.round(precision) : value
    num.to_s.sub(/\.?0+$/, "")
  end

  def fmt_p(value)
    return "—" if value.nil?
    value < 0.001 ? "p < 0.001" : "p = #{fmt(value)}"
  end
end
