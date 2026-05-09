// StatsEngine: dispatches to specific analysis functions based on method type.
// All functions expect columnar data: { colName: [values...], ... }
// Returns { success: true, results: {...} } or { success: false, error: "..." }

import { descriptiveStats } from "stats/descriptive"
import { independentTTest, pairedTTest, oneSampleTTest } from "stats/ttest"
import { chiSquareTest } from "stats/chisquare"
import { pearsonCorrelation, spearmanCorrelation } from "stats/correlation"
import { linearRegression } from "stats/regression"
import { oneWayANOVA } from "stats/anova"

export function compute(method, data, params = {}) {
  try {
    switch (method) {
      case "descriptive":
        return { success: true, results: descriptiveStats(data, params.columns) }
      case "ttest_independent":
        return { success: true, results: independentTTest(data, params.groupCol, params.valueCol) }
      case "ttest_paired":
        return { success: true, results: pairedTTest(data, params.col1, params.col2) }
      case "ttest_one_sample":
        return { success: true, results: oneSampleTTest(data, params.column, params.testValue || 0) }
      case "chisquare":
        return { success: true, results: chiSquareTest(data, params.col1, params.col2) }
      case "correlation_pearson":
        return { success: true, results: pearsonCorrelation(data, params.col1, params.col2) }
      case "correlation_spearman":
        return { success: true, results: spearmanCorrelation(data, params.col1, params.col2) }
      case "regression":
        return { success: true, results: linearRegression(data, params.predictors, params.outcome) }
      case "anova":
        return { success: true, results: oneWayANOVA(data, params.groupCol, params.valueCol) }
      default:
        return { success: false, error: `不支持的分析方法: ${method}` }
    }
  } catch (e) {
    return { success: false, error: e.message || "分析计算出错" }
  }
}
