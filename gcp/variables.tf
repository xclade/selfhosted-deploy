variable "project_id" {
  type        = string
  description = "GCP Project ID"
}

variable "region" {
  type        = string
  default     = "us-central1"
  description = "GCP deployment region (e.g. me-central1, europe-west3, us-central1)"
}

variable "service_name" {
  type        = string
  default     = "xclade-store"
}

variable "store_name" {
  type        = string
  default     = "Xclade Enterprise Store"
}

variable "pairing_token" {
  type        = string
  sensitive   = true
  description = "Single-use XCLADE_PAIRING_TOKEN from app.xclade.com"
}

variable "xclade_api_url" {
  type        = string
  default     = "https://api.xclade.com"
}

variable "external_api_url" {
  type        = string
  default     = ""
}

variable "container_image" {
  type        = string
  default     = "public.ecr.aws/h2v5j9c0/xclade/store-enterprise:v3.0.0"
}

variable "db_tier" {
  type        = string
  default     = "db-custom-2-4096"
}
