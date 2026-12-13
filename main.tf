
resource "cato_socket_site" "site" {
  name            = var.site_name
  description     = var.site_description
  site_type       = var.site_type
  connection_type = var.connection_type

  native_range = {
    native_network_range = var.native_network_range
    local_ip             = var.local_ip
    vlan                 = var.native_range_vlan
    mdns_reflector       = var.native_range_mdns_reflector
    translated_subnet    = var.native_range_translated_subnet
    interface_dest_type  = var.interface_dest_type
    lag_min_links        = var.interface_dest_type == "LAN_LAG_MASTER" || var.interface_dest_type == "LAN_LAG_MASTER_AND_VRRP" ? var.lag_min_links : null
    interface_name       = var.interface_name
    interface_index      = var.interface_index
    dhcp_settings        = var.native_range_dhcp_settings
  }

  site_location = var.site_location
}

data "cato_accountSnapshotSite" "site" {
  id = cato_socket_site.site.id
}

locals {
  # Sort WAN interfaces by role in descending order (highest to lowest)
  # This ensures wan_3 is processed before wan_2, which is processed before wan_1
  # Works for any number of interfaces by extracting numeric suffix from role

  # First, create a list with sort keys
  wan_interfaces_with_keys = [
    for interface in var.cato_interfaces : {
      interface = interface
      # Extract numeric suffix from role (e.g., "wan_3" -> 3, "WAN3" -> 3)
      # Pad with zeros for proper string sorting
      sort_key = can(regex("([0-9]+)$", interface.role)) ? format("%05d", tonumber(regex("([0-9]+)$", interface.role)[0])) : "00000"
    }
  ]

  # Sort by sort_key in descending order (reverse of ascending sort)
  sorted_wan_interfaces = [
    for item in reverse(
      sort([
        for item in local.wan_interfaces_with_keys :
        "${item.sort_key}|${jsonencode(item.interface)}"
      ])
    ) : jsondecode(split("|", item)[1])
  ]

  # Create a map with sorted interfaces
  wan_interfaces_with_order = {
    for idx, interface in local.sorted_wan_interfaces :
    interface.interface_index => merge(interface, {
      sort_order = idx
    })
  }
}

# LTE WAN interfaces - must be configured FIRST to free up default roles
# LTE interfaces may start with a default role (e.g., wan_2) that conflicts
# with other interfaces. Configuring LTE first reassigns it to wan_3.
resource "cato_wan_interface" "wan_lte" {
  for_each = {
    for k, v in local.wan_interfaces_with_order : k => v
    if k == "LTE"
  }
  depends_on           = [cato_socket_site.site]
  site_id              = cato_socket_site.site.id
  interface_id         = each.value.interface_index
  name                 = each.value.name
  upstream_bandwidth   = each.value.upstream_bandwidth
  downstream_bandwidth = each.value.downstream_bandwidth
  role                 = each.value.role
  precedence           = each.value.precedence
}

# Non-LTE WAN interfaces - configured AFTER LTE interfaces
resource "cato_wan_interface" "wan" {
  for_each = {
    for k, v in local.wan_interfaces_with_order : k => v
    if k != "LTE"
  }
  depends_on = [
    cato_socket_site.site,
    cato_wan_interface.wan_lte, # Wait for LTE to be configured first
  ]
  site_id              = cato_socket_site.site.id
  interface_id         = each.value.interface_index
  name                 = each.value.name
  upstream_bandwidth   = each.value.upstream_bandwidth
  downstream_bandwidth = each.value.downstream_bandwidth
  role                 = each.value.role
  precedence           = each.value.precedence
}

# Regular LAN interfaces (excluding LAG_LAN_MEMBER interfaces)
module "lan_interfaces" {
  source = "./modules/lan_interface"
  # Index by interface_index for readability in state
  for_each = { for interface in var.lan_interfaces :
    interface.interface_index => interface
  if interface.interface_index != null && interface.dest_type != null && interface.dest_type != "LAN_LAG_MEMBER" }
  depends_on        = [cato_socket_site.site]
  site_id           = cato_socket_site.site.id
  connection_type   = var.connection_type
  interface_id      = each.value.interface_index
  local_ip          = each.value.local_ip
  subnet            = each.value.subnet
  translated_subnet = each.value.translated_subnet
  interface_index   = each.value.interface_index
  name              = each.value.name
  network_ranges    = each.value.network_ranges != null ? each.value.network_ranges : []
  dest_type         = each.value.dest_type
  vrrp_type         = try(each.value.vrrp_type, null)
}

# LAG_LAN_MEMBER interfaces (dependent on regular LAN interfaces being created first)
resource "cato_lan_interface_lag_member" "lag_lan_members" {
  depends_on = [module.lan_interfaces]
  # Index by interface_index for readability in state
  for_each = { for interface in var.lan_interfaces :
    interface.interface_index => interface
  if interface.interface_index != null && interface.dest_type == "LAN_LAG_MEMBER" }
  dest_type    = each.value.dest_type
  interface_id = each.value.interface_index
  name         = each.value.name
  site_id      = cato_socket_site.site.id
}

# Network ranges for the default/native LAN interface
# These are created directly without a separate LAN interface resource
resource "cato_network_range" "default_interface_ranges" {
  for_each = {
    for idx, range in var.default_interface_network_ranges :
    # Index by network range name with index for uniqueness
    "${range.name}_${idx}" => range
  }
  depends_on      = [module.lan_interfaces]
  site_id         = cato_socket_site.site.id
  interface_index = try(each.value.interface_index, null)
  name            = each.value.name
  range_type      = each.value.range_type
  subnet          = each.value.subnet
  local_ip        = try(each.value.local_ip, "") != "" ? each.value.local_ip : null
  gateway         = try(each.value.gateway, "") != "" ? each.value.gateway : null
  # vlan is not allowed on Routed ranges - pass null so the provider omits it
  vlan              = each.value.range_type == "Routed" ? null : each.value.vlan
  translated_subnet = each.value.translated_subnet
  internet_only     = try(each.value.internet_only, false)
  # mDNS reflector is not supported on Routed ranges - pass null so the provider omits it
  mdns_reflector = each.value.range_type == "Routed" ? null : try(each.value.mdns_reflector, false)

  # DHCP settings - handle for all range types when provided
  # Only set dhcp_settings if dhcp_type is not null and not empty
  dhcp_settings = (each.value.dhcp_settings != null && each.value.dhcp_settings.dhcp_type != null && each.value.dhcp_settings.dhcp_type != "") ? {
    dhcp_type              = each.value.dhcp_settings.dhcp_type
    ip_range               = each.value.dhcp_settings.dhcp_type != "DHCP_DISABLED" && each.value.dhcp_settings.ip_range != null && each.value.dhcp_settings.ip_range != "" ? each.value.dhcp_settings.ip_range : null
    relay_group_id         = each.value.dhcp_settings.dhcp_type == "DHCP_RELAY" && each.value.dhcp_settings.relay_group_id != null && each.value.dhcp_settings.relay_group_id != "" ? each.value.dhcp_settings.relay_group_id : null
    relay_group_name       = each.value.dhcp_settings.dhcp_type == "DHCP_RELAY" && each.value.dhcp_settings.relay_group_name != null && each.value.dhcp_settings.relay_group_name != "" ? each.value.dhcp_settings.relay_group_name : null
    dhcp_microsegmentation = each.value.dhcp_settings.dhcp_microsegmentation
  } : null
}

# Wi-Fi SSIDs - one cato_wifi_ssid resource per entry in var.wifi_ssids, keyed by SSID name.
# site and network_interface_id are replace-on-change per the provider schema.
# security.psk is only set when a passkey was supplied for this SSID name in
# var.wifi_ssid_passkeys -- the API never returns the passkey, so brownfield-imported
# PSK SSIDs have no psk block until one is explicitly supplied here.
resource "cato_wifi_ssid" "this" {
  depends_on = [cato_socket_site.site]
  for_each   = { for ssid in var.wifi_ssids : ssid.name => ssid }

  site                      = { id = cato_socket_site.site.id }
  name                      = each.value.name
  network_interface_id      = each.value.network_interface_id
  band                      = each.value.band
  category                  = each.value.category
  enabled                   = try(each.value.enabled, null)
  visible                   = try(each.value.visible, null)
  internet_only             = try(each.value.internet_only, null)
  subnet                    = each.value.subnet
  local_ip                  = each.value.local_ip
  mdns_enabled              = each.value.mdns_enabled
  microsegmentation_enabled = each.value.microsegmentation_enabled

  dhcp = each.value.dhcp == null ? null : {
    dhcp_subnet = try(each.value.dhcp.dhcp_subnet, null)
  }

  security = merge(
    {
      mode                 = each.value.security.mode
      auth_protocol        = each.value.security.auth_protocol
      track_authentication = try(each.value.security.track_authentication, null)
    },
    # Passkey precedence: explicit wifi_ssid_passkeys[name] override wins; else the
    # exported embedded security.psk.passkey (the "CHANGE_ME" placeholder). Set the
    # psk block only when a PSK-mode SSID actually has one (coalesce needs a non-null).
    each.value.security.mode == "PSK" && coalesce(
      try(var.wifi_ssid_passkeys[each.value.name], null),
      try(each.value.security.psk.passkey, null)
      ) != null ? {
      psk = { passkey = coalesce(
        try(var.wifi_ssid_passkeys[each.value.name], null),
        try(each.value.security.psk.passkey, null)
      ) }
    } : {}
  )
}

resource "cato_license" "license" {
  depends_on = [cato_socket_site.site]
  count      = var.license_id == null || var.license_id == "" ? 0 : 1
  site_id    = cato_socket_site.site.id
  license_id = var.license_id
  bw         = var.license_bw == null || var.license_bw == "" ? null : try(tonumber(var.license_bw), null)
}