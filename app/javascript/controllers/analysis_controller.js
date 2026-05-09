import { Controller } from "@hotwired/stimulus"
import { compute } from "stats/engine"

export default class extends Controller {
  static targets = ["method", "column", "groupCol", "groupColSelector", "columnSelector", "runBtn", "error", "params"]

  connect() {
    this.methodTarget.addEventListener("change", () => this.updateUI())
  }

  updateUI() {
    const method = this.methodTarget.value
    this.errorTarget.classList.add("hidden")

    // Hide all optional selectors
    this.groupColSelectorTarget.classList.add("hidden")

    // Show group column selector for group-based methods
    const groupMethods = ["ttest_independent", "anova"]
    if (groupMethods.includes(method)) {
      this.groupColSelectorTarget.classList.remove("hidden")
      this.populateGroupCols()
    }
  }

  populateGroupCols() {
    const categorical = Array.from(this.columnTargets)
      .filter(cb => cb.dataset.type === "categorical" || cb.dataset.type === "text")
      .map(cb => cb.value)

    this.groupColTarget.innerHTML = categorical
      .map(c => `<option value="${c}">${c}</option>`)
      .join("")
  }

  async run() {
    const method = this.methodTarget.value
    if (!method) {
      this.showError("请选择分析方法")
      return
    }

    const selectedColumns = this.columnTargets
      .filter(cb => cb.checked)
      .map(cb => cb.value)

    if (selectedColumns.length === 0) {
      this.showError("请选择至少一个变量")
      return
    }

    let rawData
    try {
      rawData = JSON.parse(this.paramsTarget.dataset.dataset)
    } catch {
      this.showError("数据集解析失败")
      return
    }

    const groupCol = this.groupColTarget.value
    const params = { columns: selectedColumns }
    if (groupCol) params.groupCol = groupCol

    // Map params based on method type
    switch (method) {
      case "descriptive":
        params.columns = selectedColumns
        break
      case "ttest_independent":
        params.groupCol = groupCol
        params.valueCol = selectedColumns.find(c => c !== groupCol)
        break
      case "ttest_paired":
        if (selectedColumns.length < 2) { this.showError("请选择两个配对变量"); return }
        params.col1 = selectedColumns[0]
        params.col2 = selectedColumns[1]
        break
      case "ttest_one_sample":
        params.column = selectedColumns[0]
        break
      case "chisquare":
      case "correlation_pearson":
      case "correlation_spearman":
        if (selectedColumns.length < 2) { this.showError("请选择两个变量"); return }
        params.col1 = selectedColumns[0]
        params.col2 = selectedColumns[1]
        break
      case "regression":
        params.outcome = selectedColumns[0]
        params.predictors = selectedColumns.slice(1)
        if (params.predictors.length === 0) { this.showError("请选择因变量和至少一个自变量"); return }
        break
      case "anova":
        params.groupCol = groupCol
        params.valueCol = selectedColumns.find(c => c !== groupCol)
        break
    }

    this.runBtnTarget.disabled = true
    this.runBtnTarget.textContent = "计算中..."

    const result = compute(method, rawData, params)

    if (!result.success) {
      this.showError(result.error)
      this.runBtnTarget.disabled = false
      this.runBtnTarget.textContent = "运行分析"
      return
    }

    // Submit results to server
    const formData = new FormData()
    formData.append("analysis_type", method)
    formData.append("column_selections", JSON.stringify(params))
    formData.append("results_json", JSON.stringify(result.results))

    try {
      const datasetId = document.getElementById("dataset_id").value
      const response = await fetch(`/datasets/${datasetId}/analyses`, {
        method: "POST",
        headers: { "X-CSRF-Token": document.querySelector("[name='csrf-token']").content, "Accept": "text/vnd.turbo-stream.html" },
        body: formData
      })

      if (!response.ok) {
        const errorData = await response.json()
        this.showError(errorData.error || "分析保存失败")
      }
    } catch (e) {
      this.showError("网络错误，请重试")
    }

    this.runBtnTarget.disabled = false
    this.runBtnTarget.textContent = "运行分析"
  }

  showError(msg) {
    this.errorTarget.textContent = msg
    this.errorTarget.classList.remove("hidden")
  }
}
