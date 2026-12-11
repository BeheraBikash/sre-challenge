provider "google" {
  project = "sre-terraform-challenge"
  region  = "us-central1"
  zone    = "us-central1-a"
}

resource "google_compute_network" "mon" {
  name                    = "monitoring-net"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "mon" {
  name          = "monitoring-subnet"
  network       = google_compute_network.mon.id
  ip_cidr_range = "10.10.0.0/24"
}

# SSH for admin access
resource "google_compute_firewall" "ssh" {
  name    = "allow-ssh"
  network = google_compute_network.mon.name
  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
  source_ranges = ["0.0.0.0/0"]
}

# Only port 80 (NGINX) is public on the Prometheus server
resource "google_compute_firewall" "http" {
  name    = "allow-http-nginx"
  network = google_compute_network.mon.name
  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["prometheus"]
}

# Node Exporter (9100) reachable ONLY from the Prometheus server's internal IP
resource "google_compute_firewall" "exporter" {
  name    = "allow-9100-from-prometheus"
  network = google_compute_network.mon.name
  allow {
    protocol = "tcp"
    ports    = ["9100"]
  }
  source_ranges = ["${google_compute_instance.prometheus.network_interface[0].network_ip}/32"]
  target_tags   = ["node-exporter"]
}

resource "google_compute_instance" "prometheus" {
  name         = "prometheus-server"
  machine_type = "e2-small"
  tags         = ["prometheus"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.mon.id
    access_config {}
  }
}

resource "google_compute_instance" "exporter" {
  name         = "node-exporter"
  machine_type = "e2-micro"
  tags         = ["node-exporter"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.mon.id
    access_config {}
  }
}

output "prometheus_public_ip" {
  value = google_compute_instance.prometheus.network_interface[0].access_config[0].nat_ip
}

output "exporter_internal_ip" {
  value = google_compute_instance.exporter.network_interface[0].network_ip
}
