variable "project_id" {
  description = "Google Cloud project that holds the VM."
  type        = string
}

variable "billing_account_id" {
  description = "Billing account the project is attached to (for the budget alert)."
  type        = string
}

variable "project_number" {
  description = "Project number, which the budget filter needs."
  type        = string
}

variable "vm_name" {
  description = "Name of the VM, and of its Tailscale node."
  type        = string
}

variable "region" {
  type    = string
  default = "us-east1"
}

variable "zone" {
  type    = string
  default = "us-east1-b"
}

variable "budget_usd" {
  description = "Monthly spend that turns the alert to 100%. The VM is meant to cost nothing."
  type        = number
  default     = 1
}
