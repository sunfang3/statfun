module ApplicationHelper
  include StatsInterpreter

  def analysis_type_name(type)
    case type
    when "descriptive" then "描述统计"
    when "ttest_independent" then "独立样本 t 检验"
    when "ttest_paired" then "配对样本 t 检验"
    when "ttest_one_sample" then "单样本 t 检验"
    when "chisquare" then "卡方检验"
    when "correlation_pearson" then "Pearson 相关分析"
    when "correlation_spearman" then "Spearman 相关分析"
    when "regression" then "线性回归分析"
    when "anova" then "单因素方差分析"
    else type
    end
  end

  def format_number(value, precision = 3)
    return "—" if value.nil?
    number_with_precision(value, precision: precision, strip_insignificant_zeros: true)
  end

  def format_p(value)
    return "—" if value.nil?
    if value < 0.001
      "p < 0.001"
    else
      "p = #{format_number(value)}"
    end
  end
end
