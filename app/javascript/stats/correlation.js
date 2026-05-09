// Pearson and Spearman correlation
import { jStat } from "jstat"

function pairedNumeric(data, col1, col2) {
  const vals1 = data[col1], vals2 = data[col2]
  if (!vals1 || !vals2) throw new Error("变量不存在")

  const pairs = []
  for (let i = 0; i < vals1.length; i++) {
    const x = parseFloat(vals1[i]), y = parseFloat(vals2[i])
    if (!isNaN(x) && !isNaN(y)) pairs.push([x, y])
  }
  if (pairs.length < 3) throw new Error("至少有 3 对有效数值数据才能计算相关系数")
  return pairs
}

export function pearsonCorrelation(data, col1, col2) {
  if (!col1 || !col2) throw new Error("请选择两个数值变量")

  const pairs = pairedNumeric(data, col1, col2)
  const n = pairs.length
  const xs = pairs.map(p => p[0]), ys = pairs.map(p => p[1])

  const meanX = xs.reduce((s, v) => s + v, 0) / n
  const meanY = ys.reduce((s, v) => s + v, 0) / n

  let cov = 0, ssX = 0, ssY = 0
  for (let i = 0; i < n; i++) {
    const dx = xs[i] - meanX, dy = ys[i] - meanY
    cov += dx * dy
    ssX += dx * dx
    ssY += dy * dy
  }

  const r = cov / (Math.sqrt(ssX) * Math.sqrt(ssY))
  const t = r * Math.sqrt((n - 2) / (1 - r * r))
  const df = n - 2
  const p = (1 - jStat.studentt.cdf(Math.abs(t), df)) * 2

  return {
    test: "Pearson 相关分析",
    correlation: r,
    n,
    statistic: t,
    df,
    p_value: p,
    significant: p < 0.05,
    strength: Math.abs(r) > 0.7 ? "强" : Math.abs(r) > 0.4 ? "中等" : "弱"
  }
}

function rank(values) {
  const indexed = values.map((v, i) => ({ v, i }))
  indexed.sort((a, b) => a.v - b.v)
  const ranks = new Array(values.length)
  let i = 0
  while (i < indexed.length) {
    let j = i
    while (j < indexed.length && indexed[j].v === indexed[i].v) j++
    const avgRank = (i + j - 1) / 2 + 1
    for (let k = i; k < j; k++) ranks[indexed[k].i] = avgRank
    i = j
  }
  return ranks
}

export function spearmanCorrelation(data, col1, col2) {
  if (!col1 || !col2) throw new Error("请选择两个变量")

  const pairs = pairedNumeric(data, col1, col2)
  const n = pairs.length
  const rankX = rank(pairs.map(p => p[0]))
  const rankY = rank(pairs.map(p => p[1]))

  const meanRX = rankX.reduce((s, v) => s + v, 0) / n
  const meanRY = rankY.reduce((s, v) => s + v, 0) / n

  let cov = 0, ssX = 0, ssY = 0
  for (let i = 0; i < n; i++) {
    const dx = rankX[i] - meanRX, dy = rankY[i] - meanRY
    cov += dx * dy
    ssX += dx * dx
    ssY += dy * dy
  }

  const rho = cov / (Math.sqrt(ssX) * Math.sqrt(ssY))
  const t = rho * Math.sqrt((n - 2) / (1 - rho * rho))
  const df = n - 2
  const p = (1 - jStat.studentt.cdf(Math.abs(t), df)) * 2

  return {
    test: "Spearman 秩相关分析",
    correlation: rho,
    n,
    statistic: t,
    df,
    p_value: p,
    significant: p < 0.05,
    strength: Math.abs(rho) > 0.7 ? "强" : Math.abs(rho) > 0.4 ? "中等" : "弱"
  }
}
