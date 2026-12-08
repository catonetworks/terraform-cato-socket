# CATO SOCKET Terraform module

Terraform module which creates a Socket Site in the Cato Management Application (CMA), and supports bulk configuring socket interfaces and network ranges. 

## NOTE
- For help with finding exact sytax to match site location for city, state_name, country_name and timezone, please refer to the [cato_siteLocation data source](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/data-sources/siteLocation).
- For help with finding a license id to assign, please refer to the [cato_licensingInfo data source](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/data-sources/licensingInfo).


## Usage

<details>
<summary>Module example managing lan interfaces in native Terraform</summary>

The following example shows how to create a physical socket site, and configure WAN or Cato destined interfaces, as well as one or multiple LAN interfaces passing in an array of network_ranges per LAN interface.

```hcl
terraform {
  required_providers {
    cato = {
      source  = "catonetworks/cato"
      version = ">= 1.5.0-prerelease.1"
    }
  }
  required_version = ">= 1.5"
}

provider "cato" {
  baseurl    = var.baseurl
  token      = var.token
  account_id = var.cato_account_id
}

module "socket-site" {
  source               = "catonetworks/socket/cato"
  site_name            = "Cato-X1600-Site"
  site_description     = "Cato-X1600"
  native_network_range = "10.11.3.0/24"
  local_ip             = "10.11.3.5"
  site_type            = "BRANCH"
  connection_type      = "SOCKET_X1600"
  site_location = {
    address        = "555 That Way"
    city           = "New York City"
    country_code   = "US"
    state_code     = "US-NY"
    timezone       = "America/New_York"
  }
  cato_interfaces = [
    {
      interface_id         = "INT_4"
      name                 = "Interface wan 4"
      upstream_bandwidth   = 100
      downstream_bandwidth = 100
      role                 = "wan_2"
      precedence           = "ACTIVE"
    }
  ]
  lan_interfaces = [
    {
      name              = "Interface lan 6"
      interface_id      = "INT_6"
      dest_type         = "LAN"
      subnet            = "192.168.198.0/25"
      local_ip          = "192.168.198.6"
      translated_subnet = null
      network_ranges = [
        {
          name              = "Routed_Range"
          range_type        = "VLAN"
          subnet            = "192.168.199.0/25"
          local_ip          = "192.168.199.6"
          gateway           = null
          vlan              = 10
          translated_subnet = null
          dhcp_settings     = null
        }
      ]
    },
    {
      name              = "Interface lan 7"
      interface_id      = "INT_7"
      dest_type         = "LAN"
      subnet            = "192.168.187.0/25"
      local_ip          = "192.168.187.6"
      translated_subnet = null
      network_ranges = [
        {
          name              = "VLAN_TF2"
          range_type        = "VLAN"
          subnet            = "192.168.188.0/25"
          local_ip          = "192.168.188.6"
          gateway           = null
          vlan              = 11
          translated_subnet = null
          dhcp_settings     = {
            dhcp_type = "DHCP_RANGE"
            ip_range = "192.168.188.10 - 192.168.188.100"
          }
        },
        {
          name              = "VLAN_TF3"
          range_type        = "VLAN"
          subnet            = "192.168.189.0/25"
          local_ip          = "192.168.189.6"
          gateway           = null
          vlan              = 12
          translated_subnet = null
          dhcp_settings     = null
        },
        {
          name              = "RoutedFW"
          range_type        = "Routed"
          subnet            = "172.22.123.0/25"
          local_ip          = null
          gateway           = "192.168.187.7"
          vlan              = null
          translated_subnet = null
          dhcp_settings     = null
        }
      ]
    }
  ]
}

output "Socket_Site_Information" { 
    value = module.socket-site.site
}

output "Socket_WAN_Interface_Information" { 
    value = module.socket-site.wan_interfaces
}

output "Socket_Network_Range_Information" {
  value = length(module.socket-site.lan_interfaces) > 0 ? flatten([
    for iface_key, iface_value in module.socket-site.lan_interfaces : [
      for subnet, net_info in iface_value.network_ranges : [
        for net_type in ["with_dhcp", "no_dhcp"] : [
          for range in net_info[net_type] : {
            interface_id     = length(iface_value.interface) > 0 ? iface_value.interface[0].interface_id : iface_key
            interface_name   = length(iface_value.interface) > 0 ? iface_value.interface[0].name : iface_key
            subnet           = range.subnet
            local_ip         = range.local_ip
            gateway          = range.gateway
            vlan             = range.vlan
            network_range_id = range.id
            dhcp_enabled     = net_type == "with_dhcp"
            dhcp_settings    = range.dhcp_settings
            range_type       = range.range_type
          }
        ]
      ]
    ]
  ]) : []
}
```
</details>

<details>
<summary>Module example adding a guest Wi-Fi SSID</summary>

Wi-Fi SSIDs are configured via the `wifi_ssids` variable, one `cato_wifi_ssid` resource per
entry, keyed by SSID name. The Cato API currently only supports the `GUEST` category, and
`network_interface_id` must be an unused Wi-Fi interface on the site (e.g. `WBR1`). `site`
and `network_interface_id` changes force replacement of the SSID.

PSK passkeys are **not** part of `wifi_ssids` -- the API never returns them, so they can't be
captured by `catocli export` or recovered on brownfield import. Supply them separately via the
sensitive `wifi_ssid_passkeys` variable, keyed by SSID name. Creating or updating a PSK SSID
requires an entry here; omitting one leaves `security.psk` unset.

```hcl
module "socket-site" {
  source               = "catonetworks/socket/cato"
  site_name            = "Cato-X1600-Site"
  native_network_range = "10.11.3.0/24"
  local_ip             = "10.11.3.5"
  site_type            = "BRANCH"
  connection_type      = "SOCKET_X1600"
  site_location = {
    address      = "555 That Way"
    city         = "New York City"
    country_code = "US"
    state_code   = "US-NY"
    timezone     = "America/New_York"
  }

  wifi_ssids = [
    {
      name                      = "Guest Wi-Fi"
      network_interface_id      = "WBR1"
      band                      = "BOTH"
      category                  = "GUEST"
      enabled                   = true
      visible                   = true
      internet_only             = false
      subnet                    = "10.20.3.0/24"
      local_ip                  = "10.20.3.1"
      mdns_enabled              = false
      microsegmentation_enabled = false
      dhcp = {
        dhcp_subnet = "10.20.3.128/25"
      }
      security = {
        mode          = "PSK"
        auth_protocol = "WPA3"
      }
    }
  ]

  # Only needed for SSIDs with security.mode == "PSK"
  wifi_ssid_passkeys = {
    "Guest Wi-Fi" = var.guest_wifi_passkey
  }
}

variable "guest_wifi_passkey" {
  description = "PSK for the Guest Wi-Fi SSID, 8 to 63 characters without whitespace."
  type        = string
  sensitive   = true
}

output "Socket_Wifi_SSID_Information" {
  value = module.socket-site.wifi_ssids
}
```
</details>

## NOTE  

To manage sites in bulk from either json or csv, pleaes refer to the [Cato Socket Bulk Sites](registry.terraform.io/modules/catonetworks/socket-bulk-sites/cato/latest) module.


## Site Location Reference

For more information on site_location syntax, use the [Cato CLI](https://github.com/catonetworks/cato-cli) to lookup values.

```bash
$ pip3 install catocli
$ export TF_VAR_CATO_TOKEN="your-api-token-here"
$ export TF_VAR_CATO_ACCOUNT_ID="your-account-id"
$ catocli query siteLocation -h
$ catocli query siteLocation '{"filters":[{"search": "San Diego","field":"city","operation":"exact"}]}' -p
```

## Authors

Module is maintained by [Cato Networks](https://github.com/catonetworks) with help from [these awesome contributors](https://github.com/catonetworks/terraform-cato-socket/graphs/contributors).

## License

Apache 2 Licensed. See [LICENSE](https://github.com/catonetworks/terraform-cato-socket/tree/master/LICENSE) for full details.


<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5 |
| <a name="requirement_cato"></a> [cato](#requirement\_cato) | >= 1.5.0-prerelease.3 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_cato"></a> [cato](#provider\_cato) | >= 1.5.0-prerelease.3 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_lan_interfaces"></a> [lan\_interfaces](#module\_lan\_interfaces) | ./modules/lan_interface | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [cato_lan_interface_lag_member.lag_lan_members](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/lan_interface_lag_member) | resource |
| [cato_license.license](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/license) | resource |
| [cato_network_range.default_interface_ranges](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/network_range) | resource |
| [cato_socket_site.site](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/socket_site) | resource |
| [cato_wan_interface.wan](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/wan_interface) | resource |
| [cato_wan_interface.wan_lte](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/wan_interface) | resource |
| [cato_wifi_ssid.this](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/resources/wifi_ssid) | resource |
| [cato_accountSnapshotSite.site](https://registry.terraform.io/providers/catonetworks/cato/1.5.0-prerelease.1/docs/data-sources/accountSnapshotSite) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_cato_interfaces"></a> [cato\_interfaces](#input\_cato\_interfaces) | n/a | <pre>list(object({<br/>    interface_index      = string<br/>    name                 = string<br/>    upstream_bandwidth   = number<br/>    downstream_bandwidth = number<br/>    role                 = string<br/>    precedence           = string<br/>  }))</pre> | `[]` | no |
| <a name="input_connection_type"></a> [connection\_type](#input\_connection\_type) | Connection type can be SOCKET\_AWS1500, SOCKET\_AZ1500, SOCKET\_ESX1500, SOCKET\_X1500, SOCKET\_X1600, SOCKET\_X1600\_LTE, SOCKET\_X1700 | `string` | `null` | no |
| <a name="input_default_interface_network_ranges"></a> [default\_interface\_network\_ranges](#input\_default\_interface\_network\_ranges) | Network ranges for the default/native LAN interface (when no separate LAN interface resource is created) | <pre>list(object({<br/>    id                = optional(string) # Network range ID for imports<br/>    name              = string           # Network range name<br/>    range_type        = optional(string) # VLAN, Direct, etc.<br/>    subnet            = string           # Subnet CIDR<br/>    local_ip          = optional(string)<br/>    gateway           = optional(string)<br/>    vlan              = optional(number)<br/>    translated_subnet = optional(string)<br/>    internet_only     = optional(bool)<br/>    mdns_reflector    = optional(bool)<br/>    interface_index   = optional(string) # Interface index for the network range<br/>    dhcp_settings = optional(object({<br/>      dhcp_type              = optional(string)<br/>      ip_range               = optional(string)<br/>      relay_group_id         = optional(string)<br/>      relay_group_name       = optional(string)<br/>      dhcp_microsegmentation = optional(bool)<br/>    }))<br/>  }))</pre> | `[]` | no |
| <a name="input_interface_dest_type"></a> [interface\_dest\_type](#input\_interface\_dest\_type) | Native range interface destination type | `string` | `null` | no |
| <a name="input_interface_index"></a> [interface\_index](#input\_interface\_index) | Native range interface index (e.g., INT\_4 for X1700, LAN1 for X1500). If not specified, uses the default for the connection type. | `string` | `null` | no |
| <a name="input_interface_name"></a> [interface\_name](#input\_interface\_name) | Native range interface name | `string` | `null` | no |
| <a name="input_lag_min_links"></a> [lag\_min\_links](#input\_lag\_min\_links) | Native range interface LAG minimum links | `number` | `null` | no |
| <a name="input_lan_interfaces"></a> [lan\_interfaces](#input\_lan\_interfaces) | n/a | <pre>list(object({<br/>    id                = optional(string) # Added to support stable indexing<br/>    interface_index   = optional(string)<br/>    name              = optional(string)<br/>    dest_type         = optional(string) # If dest_type is specified, module will attempt to create the lan_interface, otherwise the module will only create the network_ranges.<br/>    local_ip          = optional(string)<br/>    subnet            = optional(string)<br/>    translated_subnet = optional(string)<br/>    vrrp_type         = optional(string)<br/>    network_ranges = optional(list(object({<br/>      id                     = optional(string) # Added to support imports<br/>      name                   = optional(string)<br/>      range_type             = optional(string)<br/>      subnet                 = optional(string)<br/>      local_ip               = optional(string)<br/>      gateway                = optional(string)<br/>      vlan                   = optional(string)<br/>      translated_subnet      = optional(string)<br/>      internet_only          = optional(bool)<br/>      import_id              = optional(string) # Added to support imports<br/>      mdns_reflector         = optional(string)<br/>      dhcp_type              = optional(string)<br/>      dhcp_ip_range          = optional(string)<br/>      dhcp_relay_group_id    = optional(string)<br/>      dhcp_relay_group_name  = optional(string)<br/>      dhcp_microsegmentation = optional(string)<br/>    })), [])<br/>  }))</pre> | `[]` | no |
| <a name="input_license_bw"></a> [license\_bw](#input\_license\_bw) | The license bandwidth number for the cato site, specifying bandwidth ONLY applies for pooled licenses.  For a standard site license that is not pooled, leave this value null. Must be a number greater than 0 and an increment of 10. | `string` | `null` | no |
| <a name="input_license_id"></a> [license\_id](#input\_license\_id) | The license ID for the Cato vSocket of license type CATO\_SITE, CATO\_SSE\_SITE, CATO\_PB, CATO\_PB\_SSE.  Example License ID value: 'abcde123-abcd-1234-abcd-abcde1234567'.  Note that licenses are for commercial accounts, and not supported for trial accounts. | `string` | `null` | no |
| <a name="input_local_ip"></a> [local\_ip](#input\_local\_ip) | Native network range local IP | `string` | `null` | no |
| <a name="input_native_network_range"></a> [native\_network\_range](#input\_native\_network\_range) | Native network range | `string` | `null` | no |
| <a name="input_native_range_dhcp_settings"></a> [native\_range\_dhcp\_settings](#input\_native\_range\_dhcp\_settings) | Native range DHCP settings | <pre>object({<br/>    dhcp_type              = optional(string)<br/>    ip_range               = optional(string)<br/>    relay_group_id         = optional(string)<br/>    relay_group_name       = optional(string)<br/>    dhcp_microsegmentation = optional(bool)<br/>  })</pre> | `null` | no |
| <a name="input_native_range_mdns_reflector"></a> [native\_range\_mdns\_reflector](#input\_native\_range\_mdns\_reflector) | Native range mDNS reflector | `bool` | `false` | no |
| <a name="input_native_range_translated_subnet"></a> [native\_range\_translated\_subnet](#input\_native\_range\_translated\_subnet) | Native range translated subnet | `string` | `null` | no |
| <a name="input_native_range_vlan"></a> [native\_range\_vlan](#input\_native\_range\_vlan) | Native range VLAN | `number` | `null` | no |
| <a name="input_site_description"></a> [site\_description](#input\_site\_description) | n/a | `string` | `null` | no |
| <a name="input_site_location"></a> [site\_location](#input\_site\_location) | n/a | <pre>object({<br/>    address      = string<br/>    city         = string<br/>    country_code = string<br/>    state_code   = optional(string)<br/>    timezone     = string<br/>  })</pre> | n/a | yes |
| <a name="input_site_name"></a> [site\_name](#input\_site\_name) | n/a | `string` | `null` | no |
| <a name="input_site_type"></a> [site\_type](#input\_site\_type) | Site type can be BRANCH, CLOUD\_DC, DATACENTER, HEADQUARTERS | `string` | `"BRANCH"` | no |
| <a name="input_wifi_ssid_passkeys"></a> [wifi\_ssid\_passkeys](#input\_wifi\_ssid\_passkeys) | PSK passkeys for Wi-Fi SSIDs whose security.mode is "PSK", keyed by SSID name. The Cato API never returns the passkey, so it cannot be recovered on brownfield import or refresh. Updating (or first-creating) a PSK SSID requires supplying its passkey here; an entry omitted for an existing PSK SSID leaves security.psk unset on apply. | `map(string)` | `{}` | no |
| <a name="input_wifi_ssids"></a> [wifi\_ssids](#input\_wifi\_ssids) | Wi-Fi SSIDs to create on this site, one cato\_wifi\_ssid resource per entry, keyed by SSID name. Matches the shape catocli exports for cato\_wifi\_ssid. 'id' is accepted but ignored (Terraform manages the resource ID via state). PSK passkeys are NOT part of this object -- the API never returns them, so they're supplied separately via wifi\_ssid\_passkeys, keyed by SSID name. | <pre>list(object({<br/>    id                        = optional(string)<br/>    name                      = string<br/>    network_interface_id      = string<br/>    band                      = string<br/>    category                  = string<br/>    enabled                   = optional(bool)<br/>    visible                   = optional(bool)<br/>    internet_only             = optional(bool)<br/>    subnet                    = string<br/>    local_ip                  = string<br/>    mdns_enabled              = bool<br/>    microsegmentation_enabled = bool<br/>    dhcp = optional(object({<br/>      dhcp_subnet = optional(string)<br/>    }))<br/>    security = object({<br/>      mode                 = string<br/>      auth_protocol        = string<br/>      track_authentication = optional(bool)<br/>    })<br/>  }))</pre> | `[]` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_cato_license_site"></a> [cato\_license\_site](#output\_cato\_license\_site) | n/a |
| <a name="output_default_interface_network_ranges"></a> [default\_interface\_network\_ranges](#output\_default\_interface\_network\_ranges) | Network ranges created for the default/native LAN interface |
| <a name="output_lan_interfaces"></a> [lan\_interfaces](#output\_lan\_interfaces) | n/a |
| <a name="output_site"></a> [site](#output\_site) | n/a |
| <a name="output_site_id"></a> [site\_id](#output\_site\_id) | ID of the created socket site |
| <a name="output_site_location"></a> [site\_location](#output\_site\_location) | Location of the socket site |
| <a name="output_site_name"></a> [site\_name](#output\_site\_name) | Name of the socket site |
| <a name="output_wan_interfaces"></a> [wan\_interfaces](#output\_wan\_interfaces) | n/a |
| <a name="output_wifi_ssids"></a> [wifi\_ssids](#output\_wifi\_ssids) | Map of Wi-Fi SSID name to the created cato\_wifi\_ssid resource ID |
<!-- END_TF_DOCS -->