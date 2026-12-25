# OpenTofu runs in three places: this folder's Dockerfile, the laptop and the
# deploy workflow. An exact version makes any other one refuse to run.
# Not `required_version`: in .tf files, OpenTofu 1.13 leaves that to Terraform.
# https://opentofu.org/docs/v1.13/language/settings/
language {
  compatible_with {
    opentofu = "1.13.13"
  }
}
