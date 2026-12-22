variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "my_ip_cidr" {
  type        = string
  description = "Your public IP as /32 (curl https://checkip.amazonaws.com)"
}

variable "allocated_storage" {
  type    = number
  default = 100 # GiB. Big on purpose, so there is something to shrink.
}

variable "engine_version" {
  type    = string
  default = "17" # change to prod's major version if step 0 says so
}

variable "db_identifier" {
  type        = string
  nullable    = false
  description = "Main identifying name of the database"
}
