variable "site_id" {
  description = "Unique identifier of the site."
  type        = string
  default     = null
}

variable "connection_type" {
  description = "Connection type can be SOCKET_AWS1500, SOCKET_AZ1500, SOCKET_ESX1500, SOCKET_X1500, SOCKET_X1600, SOCKET_X1600_LTE, SOCKET_X1700"
  type        = string
}

variable "interface_id" {
  description = "The unique ID of the interface."
  type        = string
  default     = null
}

variable "interface_index" {
  description = "The index of the interface. Accepted values are validated by the cato provider / Cato API (SocketInterfaceIDEnum) rather than here, so new interface ids (e.g. WBR1-4) do not require a module release."
  type        = string
  default     = null
}

variable "name" {
  description = "The name of the interface."
  type        = string
  default     = null
}

variable "dest_type" {
  description = "If dest_type is specified, module will attempt to create the lan_interface, otherwise the module will only create a  the SocketInterface destination type (https://api.catonetworks.com/documentation/#definition-SocketInterfaceDestType)"
  type        = string
  default     = null
}

variable "local_ip" {
  description = "Local IP address of the LAN interface"
  type        = string
  default     = null
}

variable "subnet" {
  description = "Subnet of the LAN interface in CIDR notation"
  type        = string
  default     = null
}

variable "translated_subnet" {
  description = "Translated NAT subnet configuration"
  type        = string
  default     = null
}

variable "vrrp_type" {
  description = "VRRP Type (https://api.catonetworks.com/documentation/#definition-VrrpType)"
  type        = string
  default     = null
}

variable "network_ranges" {
  description = "List of network ranges for the interface."
  type = list(object({
    id                     = optional(string) # Added to support imports
    import_id              = optional(string) # Added to support imports
    name                   = optional(string)
    range_type             = optional(string)
    subnet                 = optional(string)
    local_ip               = optional(string)
    gateway                = optional(string)
    vlan                   = optional(string)
    translated_subnet      = optional(string)
    internet_only          = optional(bool)
    mdns_reflector         = optional(string)
    dhcp_type              = optional(string)
    dhcp_ip_range          = optional(string)
    dhcp_relay_group_id    = optional(string)
    dhcp_relay_group_name  = optional(string)
    dhcp_microsegmentation = optional(string)
  }))
  default = []
}
