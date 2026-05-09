// t-tests: independent, paired, one-sample
import { jStat } from "jstat"

function ensureGroups(data, groupCol, valueCol) {
  const groups = data[groupCol]
  const values = data[valueCol]
  if (!groups) throw new Error(`分组变量 '${groupCol}' 不存在`)
  if (!values) throw new Error(`数值变量 '${valueCol}' 不存在`)

  const groupMap = {}
  for (let i = 0; i < groups.length; i++) {
    const g = String(groups[i])
    const v = parseFloat(values[i])
    if (isNaN(v)) continue
    if (!groupMap[g]) groupMap[g] = []
    groupMap[g].push(v)
  }

  const groupNames = Object.keys(groupMap)
  if (groupNames.length !== 2) throw new Error(`分组变量需要恰好包含 2 个组，检测到 ${groupNames.length} 个组: ${groupNames.join(", ")}`)
  return [groupMap[groupNames[0]], groupMap[groupNames[1]], groupNames]
}

export function independentTTest(data, groupCol, valueCol) {
  if (!groupCol) throw new Error("请选择分组变量")
  if (!valueCol) throw new Error("请选择数值变量")

  const [g1, g2, names] = ensureGroups(data, groupCol, valueCol)
  const n1 = g1.length, n2 = g2.length
  const mean1 = g1.reduce((s, v) => s + v, 0) / n1
  const mean2 = g2.reduce((s, v) => s + v, 0) / n2

  if (n1 < 2 || n2 < 2) throw new Error("每组至少需要 2 个数据点")

  const var1 = g1.reduce((s, v) => s + (v - mean1) ** 2, 0) / (n1 - 1)
  const var2 = g2.reduce((s, v) => s + (v - mean2) ** 2, 0) / (n2 - 1)

  // Welch's t-test
  const se = Math.sqrt(var1 / n1 + var2 / n2)
  const t = (mean1 - mean2) / se
  const df = (var1 / n1 + var2 / n2) ** 2 / ((var1 / n1) ** 2 / (n1 - 1) + (var2 / n2) ** 2 / (n2 - 1))
  const p = (1 - jStat.studentt.cdf(Math.abs(t), df)) * 2

  // Cohen's d
  const pooledSD = Math.sqrt(((n1 - 1) * var1 + (n2 - 1) * var2) / (n1 + n2 - 2))
  const cohensD = Math.abs(mean1 - mean2) / pooledSD

  return {
    test: "独立样本 t 检验（Welch）",
    group1: { name: names[0], n: n1, mean: mean1, std: Math.sqrt(var1) },
    group2: { name: names[1], n: n2, mean: mean2, std: Math.sqrt(var2) },
    statistic: t,
    df,
    p_value: p,
    cohens_d: cohensD,
    significant: p < 0.05
  }
}

export function pairedTTest(data, col1, col2) {
  if (!col1 || !col2) throw new Error("请选择两个配对变量")

  const vals1 = data[col1], vals2 = data[col2]
  if (!vals1 || !vals2) throw new Error("变量不存在")
  if (vals1.length !== vals2.length) throw new Error("配对变量长度不一致")

  const diffs = []
  for (let i = 0; i < vals1.length; i++) {
    const d = parseFloat(vals1[i]) - parseFloat(vals2[i])
    if (!isNaN(d)) diffs.push(d)
  }

  const n = diffs.length
  if (n < 2) throw new Error("配对数据至少需要 2 对")

  const meanDiff = diffs.reduce((s, d) => s + d, 0) / n
  const varDiff = diffs.reduce((s, d) => s + (d - meanDiff) ** 2, 0) / (n - 1)
  const se = Math.sqrt(varDiff / n)
  const t = meanDiff / se
  const df = n - 1
  const p = (1 - jStat.studentt.cdf(Math.abs(t), df)) * 2

  return {
    test: "配对样本 t 检验",
    mean_difference: meanDiff,
    n,
    statistic: t,
    df,
    p_value: p,
    significant: p < 0.05
  }
}

export function oneSampleTTest(data, column, testValue = 0) {
  if (!column) throw new Error("请选择检验变量")

  const values = data[column].map(v => parseFloat(v)).filter(v => !isNaN(v))
  const n = values.length
  if (n < 2) throw new Error("至少需要 2 个数据点")

  const mean = values.reduce((s, v) => s + v, 0) / n
  const variance = values.reduce((s, v) => s + (v - mean) ** 2, 0) / (n - 1)
  const se = Math.sqrt(variance / n)
  const t = (mean - testValue) / se
  const df = n - 1
  const p = (1 - jStat.studentt.cdf(Math.abs(t), df)) * 2

  return {
    test: "单样本 t 检验",
    test_value: testValue,
    sample_mean: mean,
    n,
    statistic: t,
    df,
    p_value: p,
    significant: p < 0.05
  }
}
