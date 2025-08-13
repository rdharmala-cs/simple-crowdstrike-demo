variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

variable "crowdstrike_client_id_secret" {
  description = "Secret Manager secret name for CrowdStrike Client ID"
  type        = string
  default     = "crowdstrike-client-id"
}

variable "crowdstrike_client_secret_secret" {
  description = "Secret Manager secret name for CrowdStrike Client Secret"
  type        = string
  default     = "crowdstrike-client-secret"
}

variable "crowdstrike_cloud" {
  description = "CrowdStrike Cloud (us-1, us-2, eu-1, etc.)"
  type        = string
  default     = "dodo-red"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "demo"
}

variable "TF_VAR_HOST_OVERRIDE" {
  description = "Environment override"
  type        = string
  default     = "api.dodo.crowdstrike.red"
}

