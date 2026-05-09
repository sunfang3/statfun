// Descriptive statistics: mean, median, mode, std, min, max, quartiles, skewness, kurtosis

function ensureNumeric(values) {
  const nums = values.map(v => parseFloat(v)).filter(v => !isNaN(v))
  if (nums.length === 0) throw new Error("所选变量不包含数值数据")
  return nums
}

export function descriptiveStats(data, columns) {
  if (!columns || columns.length === 0) throw new Error("请选择至少一个变量")

  const results = {}
  for (const col of columns) {
    const rawValues = data[col]
    if (!rawValues) throw new Error(`变量 '${col}' 不存在`)
    const values = ensureNumeric(rawValues)
    const n = values.length

    const sorted = [...values].sort((a, b) => a - b)
    const mean = values.reduce((s, v) => s + v, 0) / n
    const median = n % 2 === 0 ? (sorted[n / 2 - 1] + sorted[n / 2]) / 2 : sorted[Math.floor(n / 2)]
    const variance = values.reduce((s, v) => s + (v - mean) ** 2, 0) / (n - 1)
    const std = Math.sqrt(variance)
    const min = sorted[0]
    const max = sorted[n - 1]
    const q1 = percentile(sorted, 25)
    const q3 = percentile(sorted, 75)

    results[col] = { n, mean, median, std, variance, min, max, q1, q3, values }
  }
  return results
}

function percentile(sorted, p) {
  const index = (p / 100) * (sorted.length - 1)
  const lower = Math.floor(index)
  const upper = Math.ceil(index)
  if (lower === upper) return sorted[lower]
  return sorted[lower] + (index - lower) * (sorted[upper] - sorted[lower])
}
