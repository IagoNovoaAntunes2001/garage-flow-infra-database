variable "aws_region" {
  description = "Selected Region confirmed in AWS Settings"
  type        = string
  default     = ""
}

variable "approved_project_account_id" {
  description = "AWS account ID inside the approved Garage Flow project; used only to block the wrong project"
  type        = string
  default     = ""
}

variable "enable_database" {
  description = "Explicit opt-in after platform state and cost/plan approval"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_database || (
      var.aws_region != "" && can(regex("^[0-9]{12}$", var.approved_project_account_id)) &&
      var.vpc_id != "" &&
      length(var.private_subnet_ids) >= 2 && var.node_security_group_id != "" &&
      var.final_snapshot_identifier != "" && var.postgres_version != ""
    )
    error_message = "Supply the approved project account ID, Region, platform network, PostgreSQL version and final snapshot ID first."
  }
}

variable "vpc_id" {
  type    = string
  default = ""
}

variable "private_subnet_ids" {
  type    = list(string)
  default = []
}

variable "node_security_group_id" {
  description = "EKS node security group from the platform state"
  type        = string
  default     = ""
}

variable "postgres_version" {
  description = "PostgreSQL 16 minor version checked in the selected Region before enabling"
  type        = string
  default     = ""
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "db_multi_az" {
  description = "Single-AZ by default for the demonstration; production requires separate cost/HA review"
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  type    = number
  default = 7
  validation {
    condition     = var.db_backup_retention_days >= 1 && var.db_backup_retention_days <= 35
    error_message = "Keep automated backups for between 1 and 35 days."
  }
}

variable "final_snapshot_identifier" {
  description = "Unique final snapshot identifier, reviewed before any replacement/removal"
  type        = string
  default     = ""
}

variable "project" {
  description = "Project tag applied to all resources"
  type        = string
  default     = "garage-flow"
}

variable "service" {
  description = "Service/repository tag applied to resources owned here"
  type        = string
  default     = "garage-flow-infra-database"
}

variable "environment" {
  description = "Logical environment or shared partition represented by this configuration"
  type        = string
  default     = "shared"

  validation {
    condition     = contains(["homologacao", "producao", "shared"], var.environment)
    error_message = "Environment must be homologacao, producao or shared."
  }
}

variable "owner" {
  description = "Owner tag approved for all Garage Flow resources"
  type        = string
  default     = "garage-flow-team"
}

variable "cost_center" {
  description = "Cost-center tag approved for all Garage Flow resources"
  type        = string
  default     = "fiap-soat"
}
