// Chi-square test of independence
import { jStat } from "jstat"

export function chiSquareTest(data, col1, col2) {
  if (!col1 || !col2) throw new Error("请选择两个分类变量")

  const vals1 = data[col1], vals2 = data[col2]
  if (!vals1 || !vals2) throw new Error("变量不存在")
  if (vals1.length !== vals2.length) throw new Error("两个变量长度不一致")

  // Build contingency table
  const rowLabels = [...new Set(vals1.map(String))]
  const colLabels = [...new Set(vals2.map(String))]
  if (rowLabels.length < 2 || colLabels.length < 2) throw new Error("每个变量至少需要 2 个不同的类别")

  const observed = {}
  const rowTotals = {}
  const colTotals = {}
  for (const r of rowLabels) { observed[r] = {}; rowTotals[r] = 0 }
  for (const c of colLabels) colTotals[c] = 0

  const N = vals1.length
  for (let i = 0; i < N; i++) {
    const r = String(vals1[i]), c = String(vals2[i])
    observed[r][c] = (observed[r][c] || 0) + 1
    rowTotals[r]++
    colTotals[c]++
  }

  // Chi-square statistic
  let chi2 = 0
  const expected = {}
  for (const r of rowLabels) {
    expected[r] = {}
    for (const c of colLabels) {
      const e = (rowTotals[r] * colTotals[c]) / N
      expected[r][c] = e
      if (e > 0) {
        const o = observed[r][c] || 0
        chi2 += (o - e) ** 2 / e
      }
    }
  }

  const df = (rowLabels.length - 1) * (colLabels.length - 1)
  const p = 1 - jStat.chisquare.cdf(chi2, df)

  // Cramer's V
  const cramersV = Math.sqrt(chi2 / (N * Math.min(rowLabels.length - 1, colLabels.length - 1)))

  return {
    test: "卡方独立性检验",
    rows: rowLabels,
    columns: colLabels,
    observed,
    expected,
    row_totals: rowTotals,
    col_totals: colTotals,
    statistic: chi2,
    df,
    p_value: p,
    cramers_v: cramersV,
    significant: p < 0.05
  }
}
