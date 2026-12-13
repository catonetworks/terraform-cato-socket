# Changelog

## 0.0.1 (2025-04-27)

### Features
- Initial version of AWS physical socket module, support socket, cato or wan interface, lan interface configurations and network_ranges per lan interface. 

## 0.0.2 (2025-04-27)

### Features
- Added optional license resource and inputs used for commercial site deployments

## 0.0.3 (2025-05-19)

### Features
- Update module to support modifying networks for default LAN native range interfaces

## 0.0.5 (2025-09-12)

### Features
- Removed network ranges from local module and use the public https://registry.terraform.io/modules/catonetworks/network-ranges-bulk/cato/latest as a nested module
- Fixed logic in interface mapping to support all attributes and map native_interface and native_range properly
- Updated outputs
- Updated internal module path to use public modules

## 0.0.6 (2025-09-15)

- Added default_interface_network_ranges variable to support network ranges for the default/native LAN interface
- Added default_interface_network_ranges output for created default interface network ranges  
- Added cato_network_range.default_interface_ranges resource for managing default interface ranges
- Enhanced LAN interface filtering to require both interface_index and dest_type to be non-null
- Simplified LAN interface creation logic by removing complex connection type mapping
- Updated dest_type variable description to clarify LAN interface creation behavior
- Made state_code optional in site_location variable
- Updated README documentation with new variable and output information

## 0.0.7 (2025-09-24)

- Updated to support export/import to include logic for DHCP_RELAY and DHCP settings

## 0.0.8 (2025-09-26)

- Updated module path to reference published module. 

## 0.0.9 (2025-10-20)

- Added input validation for local_ip

## 0.0.10 (2025-10-23)

- Incrementing TF version to 1.13 and provider to 0.0.47 to address comples csv parsing string mapping required in newer versions

## 0.0.11 (2026-01-15)

- Updated license var settings to account for empty string, and updated license_bw to account for empty string
- Updated module to support managing resources by id instead of indexed by name or string value

## 0.0.12 (2026-01-16)
- Reverted indexing back to using names to accommodate new creation of records and impoorts of existing sites into terraform

## 0.0.13 (2026-02-23)
- Updated module to support provider version newer than 0.0.58 and added interface_index for default interface for lan for socket

## 0.0.14 (2026-04-14)
- Separate the wan_lte from wan interfaces in order of operations

## 0.0.15 (2026-12-07)
- Added `cato_wifi_ssid` support: new `wifi_ssids` list variable, a sensitive `wifi_ssid_passkeys` map variable (keyed by SSID name), a `cato_wifi_ssid.this` resource keyed by SSID name, and a `wifi_ssids` output. PSK passkeys are never returned by the API and are never exposed in outputs -- they flow in only through `wifi_ssid_passkeys`.
- Fixed `lag_min_links` to only be passed to the provider when `interface_dest_type` is a LAG master (`LAN_LAG_MASTER` or `LAN_LAG_MASTER_AND_VRRP`); otherwise set to `null`.
- Relaxed `interface_index` validation in `modules/lan_interface` to no longer hard-code an allowed-values list (now validated by the provider/API instead), allowing values like `WBR1`.
- Reference the `network-ranges-bulk` child module from the registry (`catonetworks/network-ranges-bulk/cato` `0.0.12`) so this module is consumable from the Terraform Registry (the local `../` dev override is kept commented).

## 0.0.16 (2026-12-13)
- Omit `vlan` on `Routed` network ranges — the provider rejects `vlan` on Routed ranges even when otherwise valid. Mirrors the existing `mdns_reflector`/`dhcp_settings` Routed handling.