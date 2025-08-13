# Configure Google provider
provider "google" {
  project = var.project_id
  region  = var.region
}

# Retrieve CrowdStrike credentials from Secret Manager
data "google_secret_manager_secret_version" "crowdstrike-client-id" {
  secret = var.crowdstrike_client_id_secret
}

data "google_secret_manager_secret_version" "crowdstrike-client-secret" {
  secret = var.crowdstrike_client_secret_secret
}

# Configure CrowdStrike provider
provider "crowdstrike" {
  client_id     = data.google_secret_manager_secret_version.crowdstrike-client-id.secret_data
  client_secret = data.google_secret_manager_secret_version.crowdstrike-client-secret.secret_data
  cloud         = var.crowdstrike_cloud
}


# Use CrowdStrike provider to get existing host group
resource "crowdstrike_host_group" "existing_groups" {
  description = "Made with terraform"
  name        = "existing groups"
  type        = "static"
  hostnames   = ["host3", "host4"]
}

# Create a simple CrowdStrike host group
resource "crowdstrike_host_group" "demo_group" {
  name        = "gcp-infrastructure-manager-demo2-${var.environment}"
  description = "Demo1 host group created by GCP Infrastructure Manager using CrowdStrike provider"
  type  = "static"
  hostnames   = ["host1", "host2"]
}

resource "crowdstrike_host_group" "dynamic" {
  assignment_rule = "tags:'SensorGroupingTags/molecule'+os_version:'Debian GNU 11'"
  description     = "Made with terraform"
  name            = "Dynamic Host Group1"
  type            = "dynamic"
}

# Create a GCS bucket to store the CrowdStrike information
resource "google_storage_bucket" "crowdstrike_demo" {
  name     = "${var.project_id}-crowdstrike-demo1-${var.environment}"
  location = var.region
  
  uniform_bucket_level_access = true
  
  labels = {
    environment = var.environment
    created_by  = "infrastructure-manager"
    demo        = "crowdstrike-provider"
  }
}

# Store CrowdStrike information in GCS
resource "google_storage_bucket_object" "crowdstrike_info" {
  name    = "crowdstrike-info/demo-${var.environment}.json"
  bucket  = google_storage_bucket.crowdstrike_demo.name
  
  content = jsonencode({
    timestamp                = timestamp()
    environment             = var.environment
    crowdstrike_cloud       = var.crowdstrike_cloud
    created_host_group = {
      id          = crowdstrike_host_group.demo_group.id
      name        = crowdstrike_host_group.demo_group.name
      description = crowdstrike_host_group.demo_group.description
      type        = crowdstrike_host_group.demo_group.type
    }
    message = "This demonstrates GCP Infrastructure Manager working with CrowdStrike provider!"
  })
  
  content_type = "application/json"
}

# Create a simple GCP VM that could be monitored by CrowdStrike
resource "google_compute_network" "demo_vpc" {
  name                    = "crowdstrike-demo1-vpc-${var.environment}"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "demo_subnet" {
  name          = "crowdstrike-demo1-subnet-${var.environment}"
  ip_cidr_range = "10.0.1.0/24"
  region        = var.region
  network       = google_compute_network.demo_vpc.id
}

resource "google_compute_instance" "demo_vm" {
  name         = "crowdstrike-demo1-vm-${var.environment}"
  machine_type = "e2-micro"
  zone         = "${var.region}-a"

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    network    = google_compute_network.demo_vpc.name
    subnetwork = google_compute_subnetwork.demo_subnet.name
    
    access_config {
      // Ephemeral public IP
    }
  }

  metadata = {
    startup-script = <<-EOT
      #!/bin/bash
      echo "VM created for CrowdStrike demo" > /tmp/crowdstrike-demo1.txt
      echo "Host Group: ${crowdstrike_host_group.demo_group.name}" >> /tmp/crowdstrike-demo1.txt
      echo "Host Group ID: ${crowdstrike_host_group.demo_group.id}" >> /tmp/crowdstrike-demo1.txt
      echo "Host Group Dynamic: ${crowdstrike_host_group.dynamic.id}" >> /tmp/crowdstrike-demo1.txt
      echo "Created by Infrastructure Manager with CrowdStrike provider" >> /tmp/crowdstrike-demo1.txt
    EOT
  }

  tags = ["crowdstrike-demo1"]
  
  labels = {
    environment           = var.environment
    crowdstrike_host_group = replace(crowdstrike_host_group.demo_group.name, "-", "_")
    created_by            = "infrastructure_manager"
    demo                  = "crowdstrike_provider"
  }
}
