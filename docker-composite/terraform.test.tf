
terraform {
  required_version = "= 1.17.2"

  required_providers {
    aws = {
      version = "= 6.73.0"
    }
    external = {
      version = "= 2.4.2"
    }
    local = {
      version = "= 2.9.1"
    }
    null = {
      # Not pre-installed: this alone should cause an install
      version = "~> 3.2.4"
    }
    time = {
      version = "= 0.14.2"
    }
  }
}
