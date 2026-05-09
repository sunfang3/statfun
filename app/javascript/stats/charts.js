// Chart generation for statistical visualization
import { Chart } from "chart.js"

export function histogram(canvas, values, label = "频率") {
  const nums = values.map(v => parseFloat(v)).filter(v => !isNaN(v))
  const min = Math.min(...nums), max = Math.max(...nums)
  const bins = Math.ceil(Math.sqrt(nums.length))
  const binWidth = (max - min) / bins
  const counts = new Array(bins).fill(0)
  const labels = []

  for (let i = 0; i < bins; i++) {
    const low = min + i * binWidth
    labels.push(low.toFixed(1))
    for (const v of nums) {
      if (v >= low && (i === bins - 1 ? v <= max : v < low + binWidth)) counts[i]++
    }
  }

  return new Chart(canvas, {
    type: "bar",
    data: { labels, datasets: [{ label, data: counts, backgroundColor: "rgba(59, 130, 246, 0.6)" }] },
    options: {
      responsive: true,
      plugins: { legend: { display: false } },
      scales: { y: { title: { display: true, text: "频数" } } }
    }
  })
}

export function boxplot(canvas, groups, valueCol) {
  // groups: [{ name: "A", values: [...] }, ...]
  const labels = groups.map(g => g.name)
  const datasets = groups.map((g, i) => {
    const sorted = [...g.values].sort((a, b) => a - b)
    const n = sorted.length
    return {
      label: g.name,
      data: [{
        x: i,
        min: sorted[0],
        q1: percentile(sorted, 25),
        median: percentile(sorted, 50),
        q3: percentile(sorted, 75),
        max: sorted[n - 1]
      }]
    }
  })

  return new Chart(canvas, {
    type: "bar",
    data: {
      labels,
      datasets: [{
        label: "箱线图",
        data: groups.map((g, i) => {
          const sorted = [...g.values].sort((a, b) => a - b)
          return {
            x: i,
            min: sorted[0],
            q1: percentile(sorted, 25),
            median: percentile(sorted, 50),
            q3: percentile(sorted, 75),
            max: sorted[sorted.length - 1]
          }
        }),
        backgroundColor: "rgba(59, 130, 246, 0.3)",
        borderColor: "rgba(59, 130, 246, 1)",
        borderWidth: 1
      }]
    },
    options: {
      responsive: true,
      plugins: { legend: { display: false } },
      scales: {
        x: { type: "category" },
        y: { title: { display: true, text: "值" } }
      }
    }
  })
}

export function scatter(canvas, xs, ys, xLabel = "X", yLabel = "Y") {
  const points = []
  for (let i = 0; i < xs.length; i++) {
    const x = parseFloat(xs[i]), y = parseFloat(ys[i])
    if (!isNaN(x) && !isNaN(y)) points.push({ x, y })
  }

  return new Chart(canvas, {
    type: "scatter",
    data: {
      datasets: [{
        label: `${xLabel} vs ${yLabel}`,
        data: points,
        backgroundColor: "rgba(59, 130, 246, 0.5)"
      }]
    },
    options: {
      responsive: true,
      scales: {
        x: { title: { display: true, text: xLabel } },
        y: { title: { display: true, text: yLabel } }
      }
    }
  })
}

function percentile(sorted, p) {
  const index = (p / 100) * (sorted.length - 1)
  const lower = Math.floor(index)
  const upper = Math.ceil(index)
  if (lower === upper) return sorted[lower]
  return sorted[lower] + (index - lower) * (sorted[upper] - sorted[lower])
}
