// One-way ANOVA
import { jStat } from "jstat"

export function oneWayANOVA(data, groupCol, valueCol) {
  if (!groupCol) throw new Error("请选择分组变量")
  if (!valueCol) throw new Error("请选择数值变量")

  const groups = data[groupCol], values = data[valueCol]
  if (!groups || !values) throw new Error("变量不存在")

  const groupMap = {}
  for (let i = 0; i < groups.length; i++) {
    const g = String(groups[i])
    const v = parseFloat(values[i])
    if (isNaN(v)) continue
    if (!groupMap[g]) groupMap[g] = []
    groupMap[g].push(v)
  }

  const groupNames = Object.keys(groupMap)
  if (groupNames.length < 2) throw new Error(`ANOVA 需要至少 2 个组，检测到 ${groupNames.length} 个组`)
  if (groupNames.length > 10) throw new Error(`组数过多 (${groupNames.length})，建议合并组别`)

  const allValues = Object.values(groupMap).flat()
  const grandMean = allValues.reduce((s, v) => s + v, 0) / allValues.length

  // Between-group SS
  let ssBetween = 0
  const groupStats = {}
  for (const g of groupNames) {
    const vals = groupMap[g]
    const mean = vals.reduce((s, v) => s + v, 0) / vals.length
    ssBetween += vals.length * (mean - grandMean) ** 2
    groupStats[g] = { n: vals.length, mean, std: Math.sqrt(vals.reduce((s, v) => s + (v - mean) ** 2, 0) / (vals.length - 1)) }
  }

  // Within-group SS
  let ssWithin = 0
  for (const g of groupNames) {
    const vals = groupMap[g]
    const mean = groupStats[g].mean
    ssWithin += vals.reduce((s, v) => s + (v - mean) ** 2, 0)
  }

  const dfBetween = groupNames.length - 1
  const dfWithin = allValues.length - groupNames.length
  const msBetween = ssBetween / dfBetween
  const msWithin = ssWithin / dfWithin
  const f = msBetween / msWithin
  const p = 1 - jStat.centralF.cdf(f, dfBetween, dfWithin)

  // Eta-squared
  const etaSquared = ssBetween / (ssBetween + ssWithin)

  return {
    test: "单因素方差分析（ANOVA）",
    groups: groupStats,
    grand_mean: grandMean,
    ss_between: ssBetween,
    ss_within: ssWithin,
    df_between: dfBetween,
    df_within: dfWithin,
    ms_between: msBetween,
    ms_within: msWithin,
    statistic: f,
    p_value: p,
    eta_squared: etaSquared,
    significant: p < 0.05
  }
}
