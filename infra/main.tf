locals {
  services = [
    "compute.googleapis.com",
    "iam.googleapis.com",
    "cloudresourcemanager.googleapis.com", # project IAM bindings
    "iap.googleapis.com",
    "billingbudgets.googleapis.com",
    "recommender.googleapis.com", # cost, idle-resource and security recommendations
  ]
}

resource "google_project_service" "enabled" {
  for_each = toset(local.services)

  service            = each.value
  disable_on_destroy = false
}

# The VM only writes logs and metrics, so it gets those two roles instead of the
# default compute account's Editor role.
resource "google_service_account" "vm" {
  account_id   = "${var.vm_name}-vm"
  display_name = "${var.vm_name} VM"

  depends_on = [google_project_service.enabled]
}

resource "google_project_iam_member" "vm" {
  for_each = toset(["roles/logging.logWriter", "roles/monitoring.metricWriter"])

  project = var.project_id
  role    = each.value
  member  = google_service_account.vm.member
}

# No inbound rule from the internet: SSH only through Identity-Aware Proxy.
resource "google_compute_firewall" "iap_ssh" {
  name      = "allow-iap-ssh"
  network   = "default"
  direction = "INGRESS"

  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  depends_on = [google_project_service.enabled]
}

resource "google_compute_instance" "vm" {
  name         = var.vm_name
  machine_type = "e2-micro" # the always-free size, in us-east1
  zone         = var.zone

  # Secure Boot and the service account only change while the VM is stopped.
  allow_stopping_for_update = true

  # The check history in data/ lives on the boot disk, which is deleted with the VM.
  # To tear down on purpose, set this to false and apply first.
  deletion_protection = true

  boot_disk {
    auto_delete = true

    initialize_params {
      image = "debian-cloud/debian-13"
      size  = 30
      type  = "pd-standard" # standard persistent disk, free up to 30 GB
    }
  }

  network_interface {
    network = "default"

    # An external IPv4 is needed to reach GitHub and the image registry (no NAT).
    # Nothing listens on it: the firewall allows only IAP, and Tailscale serves the dashboard.
    access_config {}
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  service_account {
    email  = google_service_account.vm.email
    scopes = ["cloud-platform"]
  }

  # Not metadata_startup_script: that argument is not read back on import, so it
  # would force the adopted VM to be replaced.
  metadata = {
    startup-script     = file("${path.module}/startup.sh")
    tailscale-hostname = var.vm_name
  }

  lifecycle {
    # The disk and image were made before this config; do not rebuild for drift in them.
    ignore_changes = [boot_disk[0].initialize_params]
  }

  depends_on = [google_project_service.enabled, google_project_iam_member.vm]
}

# Alert at 50% and 100% of the budget. Spend should be zero.
resource "google_billing_budget" "any_spend" {
  billing_account = var.billing_account_id
  display_name    = "Okapi: any spend"

  budget_filter {
    projects               = ["projects/${var.project_number}"]
    calendar_period        = "MONTH"
    credit_types_treatment = "INCLUDE_ALL_CREDITS"
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = tostring(var.budget_usd)
    }
  }

  threshold_rules {
    threshold_percent = 0.5
  }

  threshold_rules {
    threshold_percent = 1.0
  }

  depends_on = [google_project_service.enabled]
}
