terraform {
  # sam-platform runs 1.2.6 and appdemo runs 1.9.5, so nothing here may use
  # optional() with defaults (1.3+). The old ">= 0.12.0" claim was never true.
  required_version = ">= 1.0.0"
}
