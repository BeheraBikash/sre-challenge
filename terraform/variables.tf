variable "project_id" { default = "sre-terraform-challenge" }
variable "region"     { default = "us-central1" }
variable "bucket_name" {
  description = "Must be globally unique"
  default     = "beherabikash-sre-challenge-site"
}
