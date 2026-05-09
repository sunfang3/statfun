import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dropZone", "input", "fileName", "error", "submit"]

  dragOver(e) {
    e.preventDefault()
    this.dropZoneTarget.classList.add("border-blue-400", "bg-blue-50")
  }

  dragLeave(e) {
    e.preventDefault()
    this.dropZoneTarget.classList.remove("border-blue-400", "bg-blue-50")
  }

  drop(e) {
    e.preventDefault()
    this.dropZoneTarget.classList.remove("border-blue-400", "bg-blue-50")
    const files = e.dataTransfer.files
    if (files.length > 0) {
      this.inputTarget.files = files
      this.showFile(files[0])
    }
  }

  fileSelected(e) {
    const file = e.target.files[0]
    if (file) this.showFile(file)
  }

  showFile(file) {
    const ext = file.name.split(".").pop().toLowerCase()
    const allowed = ["csv", "xls", "xlsx"]
    if (!allowed.includes(ext)) {
      this.errorTarget.classList.remove("hidden")
      this.errorTarget.textContent = "不支持的文件格式，请上传 CSV 或 Excel 文件"
      this.submitTarget.disabled = true
      return
    }

    const maxSize = 50 * 1024 * 1024 // 50MB
    if (file.size > maxSize) {
      this.errorTarget.classList.remove("hidden")
      this.errorTarget.textContent = "文件过大（最大 50MB）"
      this.submitTarget.disabled = true
      return
    }

    this.errorTarget.classList.add("hidden")
    this.fileNameTarget.textContent = `已选择: ${file.name} (${this.formatSize(file.size)})`
    this.submitTarget.disabled = false
  }

  formatSize(bytes) {
    if (bytes < 1024) return bytes + " B"
    if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + " KB"
    return (bytes / (1024 * 1024)).toFixed(1) + " MB"
  }
}
