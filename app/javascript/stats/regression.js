// Simple and multiple linear regression
import { jStat } from "jstat"

export function linearRegression(data, predictors, outcome) {
  if (!predictors || predictors.length === 0) throw new Error("请选择至少一个自变量")
  if (!outcome) throw new Error("请选择因变量")

  const allCols = [...predictors, outcome]
  for (const col of allCols) {
    if (!data[col]) throw new Error(`变量 '${col}' 不存在`)
  }

  // Build complete-case matrix
  const n = data[outcome].length
  const rows = []
  for (let i = 0; i < n; i++) {
    const y = parseFloat(data[outcome][i])
    if (isNaN(y)) continue
    const xs = predictors.map(p => parseFloat(data[p][i]))
    if (xs.some(x => isNaN(x))) continue
    rows.push({ y, xs })
  }

  const N = rows.length
  if (N < predictors.length + 2) throw new Error(`回归分析需要至少 ${predictors.length + 2} 行有效数据，当前只有 ${N} 行`)

  // OLS via matrix algebra: β = (X'X)^-1 X'y
  const X = rows.map(r => [1, ...r.xs])  // add intercept
  const y = rows.map(r => r.y)

  const Xt = transpose(X)
  const XtX = multiply(Xt, X)
  const XtX_inv = invert(XtX)
  if (!XtX_inv) throw new Error("自变量矩阵不可逆，可能存在多重共线性")

  const XtY = multiplyVec(Xt, y)
  const beta = XtX_inv.map(row => row.reduce((s, v, j) => s + v * XtY[j], 0))

  // Predicted values and residuals
  const yHat = rows.map(r => beta[0] + r.xs.reduce((s, x, j) => s + beta[j + 1] * x, 0))
  const residuals = rows.map((r, i) => r.y - yHat[i])

  const ssTotal = y.reduce((s, yi) => s + (yi - mean(y)) ** 2, 0)
  const ssResidual = residuals.reduce((s, e) => s + e * e, 0)
  const ssRegression = ssTotal - ssResidual
  const rSquared = 1 - ssResidual / ssTotal
  const adjRSquared = 1 - (1 - rSquared) * (N - 1) / (N - predictors.length - 1)

  // Standard errors and t-tests for coefficients
  const mse = ssResidual / (N - predictors.length - 1)
  const se = []
  for (let j = 0; j < beta.length; j++) {
    se.push(Math.sqrt(mse * XtX_inv[j][j]))
  }

  const coefficients = [{
    name: "(截距)",
    estimate: beta[0],
    std_error: se[0],
    t_value: beta[0] / se[0],
    p_value: (1 - jStat.studentt.cdf(Math.abs(beta[0] / se[0]), N - predictors.length - 1)) * 2
  }]
  for (let j = 0; j < predictors.length; j++) {
    const t = beta[j + 1] / se[j + 1]
    coefficients.push({
      name: predictors[j],
      estimate: beta[j + 1],
      std_error: se[j + 1],
      t_value: t,
      p_value: (1 - jStat.studentt.cdf(Math.abs(t), N - predictors.length - 1)) * 2
    })
  }

  // F-test
  const fStat = (ssRegression / predictors.length) / mse
  const fP = 1 - jStat.centralF.cdf(fStat, predictors.length, N - predictors.length - 1)

  return {
    test: `线性回归分析`,
    predictors,
    outcome,
    n: N,
    coefficients,
    r_squared: rSquared,
    adj_r_squared: adjRSquared,
    f_statistic: fStat,
    f_df1: predictors.length,
    f_df2: N - predictors.length - 1,
    f_p_value: fP,
    significant: fP < 0.05
  }
}

function mean(arr) { return arr.reduce((s, v) => s + v, 0) / arr.length }

function transpose(m) {
  const rows = m.length, cols = m[0].length
  const result = []
  for (let j = 0; j < cols; j++) {
    result[j] = []
    for (let i = 0; i < rows; i++) result[j][i] = m[i][j]
  }
  return result
}

function multiply(a, b) {
  const result = []
  for (let i = 0; i < a.length; i++) {
    result[i] = []
    for (let j = 0; j < b[0].length; j++) {
      let sum = 0
      for (let k = 0; k < a[0].length; k++) sum += a[i][k] * b[k][j]
      result[i][j] = sum
    }
  }
  return result
}

function multiplyVec(a, v) {
  return a.map(row => row.reduce((s, val, j) => s + val * v[j], 0))
}

function invert(matrix) {
  const n = matrix.length
  const aug = matrix.map((row, i) => [...row, ...Array(n).fill(0).map((_, j) => i === j ? 1 : 0)])

  for (let i = 0; i < n; i++) {
    let maxRow = i
    for (let k = i + 1; k < n; k++) {
      if (Math.abs(aug[k][i]) > Math.abs(aug[maxRow][i])) maxRow = k
    }
    [aug[i], aug[maxRow]] = [aug[maxRow], aug[i]]

    if (Math.abs(aug[i][i]) < 1e-10) return null

    const pivot = aug[i][i]
    for (let j = 0; j < 2 * n; j++) aug[i][j] /= pivot

    for (let k = 0; k < n; k++) {
      if (k === i) continue
      const factor = aug[k][i]
      for (let j = 0; j < 2 * n; j++) aug[k][j] -= factor * aug[i][j]
    }
  }

  return aug.map(row => row.slice(n))
}
