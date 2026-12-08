terraform {
  required_providers {
    cato = {
      source  = "catonetworks/cato"
      # Minimum bound, not an exact pin — lets the root module select a newer
      # build (e.g. the local 1.5.0-prerelease.3 catocli-profile-auth build)
      # without a constraint conflict.
      version = ">= 1.5.0-prerelease.3"
    }
  }
  required_version = ">= 1.5"
}