import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["step1", "step2"]

  next() {
    this.step1Target.classList.add("hidden")
    this.step2Target.classList.remove("hidden")
  }
}
