variable "site_name" {
  type    = string
  default = null
}

variable "site_description" {
  type    = string
  default = null
}

variable "native_network_range" {
  description = "Native network range"
  type        = string
  default     = null
}

variable "local_ip" {
  description = "Native network range local IP"
  type        = string
  default     = null
  validation {
    condition = var.local_ip == null || var.local_ip == "" || can(regex(
      "^(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$",
      var.local_ip
    ))
    error_message = "The local_ip must be a valid IPv4 address (e.g., 192.168.1.1)."
  }
}

variable "native_range_vlan" {
  description = "Native range VLAN"
  type        = number
  default     = null
}

variable "native_range_mdns_reflector" {
  description = "Native range mDNS reflector"
  type        = bool
  default     = false
}

variable "native_range_translated_subnet" {
  description = "Native range translated subnet"
  type        = string
  default     = null
}

variable "native_range_dhcp_settings" {
  description = "Native range DHCP settings"
  type = object({
    dhcp_type              = optional(string)
    ip_range               = optional(string)
    relay_group_id         = optional(string)
    relay_group_name       = optional(string)
    dhcp_microsegmentation = optional(bool)
  })
  default = null
}

variable "interface_dest_type" {
  description = "Native range interface destination type"
  type        = string
  default     = null
}

variable "lag_min_links" {
  description = "Native range interface LAG minimum links"
  type        = number
  default     = null
}

variable "interface_name" {
  description = "Native range interface name"
  type        = string
  default     = null
}

variable "interface_index" {
  description = "Native range interface index (e.g., INT_4 for X1700, LAN1 for X1500). If not specified, uses the default for the connection type."
  type        = string
  default     = null
}

variable "site_location" {
  type = object({
    address      = string
    city         = string
    country_code = string
    state_code   = optional(string)
    timezone     = string
  })
}

variable "site_type" {
  description = "Site type can be BRANCH, CLOUD_DC, DATACENTER, HEADQUARTERS"
  type        = string
  default     = "BRANCH"
}

variable "connection_type" {
  description = "Connection type can be SOCKET_AWS1500, SOCKET_AZ1500, SOCKET_ESX1500, SOCKET_X1500, SOCKET_X1600, SOCKET_X1600_LTE, SOCKET_X1700"
  type        = string
  default     = null
}

variable "cato_interfaces" {
  type = list(object({
    interface_index      = string
    name                 = string
    upstream_bandwidth   = number
    downstream_bandwidth = number
    role                 = string
    precedence           = string
  }))
  default = []
}

variable "lan_interfaces" {
  type = list(object({
    id                = optional(string) # Added to support stable indexing
    interface_index   = optional(string)
    name              = optional(string)
    dest_type         = optional(string) # If dest_type is specified, module will attempt to create the lan_interface, otherwise the module will only create the network_ranges.
    local_ip          = optional(string)
    subnet            = optional(string)
    translated_subnet = optional(string)
    vrrp_type         = optional(string)
    network_ranges = optional(list(object({
      id                     = optional(string) # Added to support imports
      name                   = optional(string)
      range_type             = optional(string)
      subnet                 = optional(string)
      local_ip               = optional(string)
      gateway                = optional(string)
      vlan                   = optional(string)
      translated_subnet      = optional(string)
      internet_only          = optional(bool)
      import_id              = optional(string) # Added to support imports
      mdns_reflector         = optional(string)
      dhcp_type              = optional(string)
      dhcp_ip_range          = optional(string)
      dhcp_relay_group_id    = optional(string)
      dhcp_relay_group_name  = optional(string)
      dhcp_microsegmentation = optional(string)
    })), [])
  }))
  default = []
}

variable "license_id" {
  description = "The license ID for the Cato vSocket of license type CATO_SITE, CATO_SSE_SITE, CATO_PB, CATO_PB_SSE.  Example License ID value: 'abcde123-abcd-1234-abcd-abcde1234567'.  Note that licenses are for commercial accounts, and not supported for trial accounts."
  type        = string
  default     = null
}

variable "license_bw" {
  description = "The license bandwidth number for the cato site, specifying bandwidth ONLY applies for pooled licenses.  For a standard site license that is not pooled, leave this value null. Must be a number greater than 0 and an increment of 10."
  type        = string
  default     = null
}

variable "wifi_ssids" {
  description = "Wi-Fi SSIDs to create on this site, one cato_wifi_ssid resource per entry, keyed by SSID name. Matches the shape catocli exports for cato_wifi_ssid. 'id' is accepted but ignored (Terraform manages the resource ID via state). PSK passkeys are NOT part of this object -- the API never returns them, so they're supplied separately via wifi_ssid_passkeys, keyed by SSID name."
  type = list(object({
    id                        = optional(string)
    name                      = string
    network_interface_id      = string
    band                      = string
    category                  = string
    enabled                   = optional(bool)
    visible                   = optional(bool)
    internet_only             = optional(bool)
    subnet                    = string
    local_ip                  = string
    mdns_enabled              = bool
    microsegmentation_enabled = bool
    dhcp = optional(object({
      dhcp_subnet = optional(string)
    }))
    security = object({
      mode                 = string
      auth_protocol        = string
      track_authentication = optional(bool)
      # Optional embedded passkey. The API never returns the real one, so the
      # export emits security.psk.passkey = "CHANGE_ME" for PSK SSIDs; an explicit
      # wifi_ssid_passkeys[name] entry overrides it. See the psk logic in main.tf.
      psk = optional(object({ passkey = string }))
    })
  }))
  default = []
}

variable "wifi_ssid_passkeys" {
  description = "PSK passkeys for Wi-Fi SSIDs whose security.mode is \"PSK\", keyed by SSID name. The Cato API never returns the passkey, so it cannot be recovered on brownfield import or refresh. Updating (or first-creating) a PSK SSID requires supplying its passkey here; an entry omitted for an existing PSK SSID leaves security.psk unset on apply."
  type        = map(string)
  default     = {}
  sensitive   = true
}

variable "default_interface_network_ranges" {
  description = "Network ranges for the default/native LAN interface (when no separate LAN interface resource is created)"
  type = list(object({
    id                = optional(string) # Network range ID for imports
    name              = string           # Network range name
    range_type        = optional(string) # VLAN, Direct, etc.
    subnet            = string           # Subnet CIDR
    local_ip          = optional(string)
    gateway           = optional(string)
    vlan              = optional(number)
    translated_subnet = optional(string)
    internet_only     = optional(bool)
    mdns_reflector    = optional(bool)
    interface_index   = optional(string) # Interface index for the network range
    dhcp_settings = optional(object({
      dhcp_type              = optional(string)
      ip_range               = optional(string)
      relay_group_id         = optional(string)
      relay_group_name       = optional(string)
      dhcp_microsegmentation = optional(bool)
    }))
  }))
  default = []
}
