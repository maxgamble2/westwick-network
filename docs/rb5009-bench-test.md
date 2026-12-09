# RB5009 bench test, 9 December 2026

Audit and test of `westwick-router` (RouterOS 7.24.7) before it joins the network. The router was air-gapped, with one laptop on ether8. For the test the laptop received every VLAN tagged on ether8, the Phase A swap state was switched on (10.10.0.1/16, proxy ARP, `dhcp-vlan10`), and a temporary VLAN 900 in the `WAN` list stood in for the internet, with the laptop as the far end. Every temporary item was removed afterwards and the export compared with the one taken before: the only differences are the fixes below.

## Results

| Area | Test | Result |
| --- | --- | --- |
| DHCP | A lease on every VLAN | Pass. VLAN 10 gave the laptop its legacy reservation (10.10.3.3) with the /16, gateway 10.10.0.1, DNS 10.10.1.1 and 10-minute lease. VLANs 40 to 99 gave pool addresses with the router as gateway, DNS and NTP. Services and DMZ offer nothing |
| DHCP | AoIP gets an address and nothing else | Failed, fixed. RouterOS added an NTP server by itself; `ntp-none=yes` stops it |
| Proxy ARP | VLAN 10 host asks for addresses in moved subnets | Pass. The router answers for 10.10.20.x to 10.10.99.x and 10.10.250.x, and stays silent for addresses still on the flat network (10.10.1.1, 10.10.4.1, unused addresses) |
| Firewall, forward | 49 probes from every VLAN, read from the rule counters | Pass. Each was decided by the intended rule. Cameras and AoIP reach nothing; Guest, DMZ and Management reach the internet only; IoT reaches Home Assistant on MQTT, Slimproto and the Music Assistant stream only |
| Port forwards | Caddy, Minecraft, Factorio and Plex from the stand-in internet | Pass. Direct connections from the WAN to inside addresses are dropped |
| NAT reflection | Inside hosts to the WAN address, counters and one real TCP connection | Pass. Data flowed both ways and the server saw the client as 10.10.0.1. Works from every VLAN except AoIP |
| Router services | SSH, Winbox, DNS, NTP and API ports from every network | Pass. SSH and Winbox from VLAN 10 and Management only; DNS and NTP from every VLAN except AoIP; nothing open to the WAN except ping and WireGuard |
| mDNS repeater | Queries and answers between Trusted and AV | Failed, fixed. The input chain dropped UDP 5353 before the repeater saw it. With the two new input rules it repeats both ways, and not to IoT or Guest |
| Throughput, 1 Gbit port | One TCP stream through firewall, two NAT translations and FastTrack, on ether8 | 926 Mbit/s, the limit of the port. Busiest core 18.5 percent, total about a third of one core. FastTrack carried the stream |
| Throughput, 2.5 Gbit port | The same path with the laptop on ether1, set up as a temporary trunk | 2,257 to 2,279 Mbit/s in both directions, with one stream and with four: the limit of the 2.5 Gbit link. One stream held the busiest core at 45 to 56 percent; four streams spread across cores. No errors on the port |
| PPPoE | The real `pppoe-trooli` client against a temporary PPPoE server on ether2, through a patch cable from ether1 | Pass. The session came up with the spoofed WAN MAC, MTU and MRU negotiated at 1500, and 1500-byte packets with DF set crossed the link. The on-up script filled `wan-ip`, kept one entry across a reconnect and followed a changed address. The default route and the PPPoE MSS rule became active |
| Phase A and C commands | Every `find` in sections 18 and 19 | One failed, fixed. `[find address=10.10.0.0/16]` matches nothing, so Phase C would not have narrowed the DHCP network. It now finds by comment |

## Checked against the live network

Read-only, from the laptop's Wi-Fi.

- OPNsense hands out gateway 10.10.0.1, DNS 10.10.1.1, NTP 10.10.0.1, domain gambles.cc and a 2-hour lease. The RB5009 matches, apart from a second search domain (`westwick`) and the iVentoy PXE options, which are not carried over.
- AdGuard does not forward to OPNsense's resolver (TTL comparison, three trials), so the RB5009 forwarding 10.10.0.1 to AdGuard cannot loop. AdGuard's "private reverse DNS" setting was not visible: check it does not point at 10.10.0.1.
- AdGuard answers `*.gambles.cc` with 10.10.1.6, so split DNS already exists inside. That rewrite must be copied when DNS moves to the router (step B2).
- OPNsense runs no UPnP or NAT-PMP, so nothing depends on them.
- No device answers in 10.10.20.x to 10.10.99.x or 10.10.250.x today, so proxy ARP cannot collide with anything.
- Ten dynamic clients sat in 10.10.10.x; two of them are outside the new pool (.101 to .200) and will be given a new address at their first renewal.

## Changed as a result

- Input rules for mDNS from VLAN 10 and VLAN 70 (both routers).
- `ntp-none=yes` on AoIP; `ntp-server` set on Guest (both routers for Guest).
- SIP helper off on the RB5009. RouterOS enables it by default; OPNsense has none.
- Phase C DHCP command finds the network by comment.

## Not tested

The router went into service later the same night: see `rb5009-swap-night.md`. Trooli grants the 1500-byte MTU and the 10G DAC link carries the LAN (after a slow start).

- PPPoE against Trooli itself: whether Trooli grants the 1500-byte MTU (it works at 1492 if not), and the real login.
- Throughput over PPPoE. Without PPPoE the router fills the 2.5 Gbit port with about half of one core; PPPoE adds work per packet on one core, so the 2 Gbps line needs a speed test on swap night.
- WireGuard roaming: no phone or laptop peers yet. The Poppycott peer was added and tested on 9 December 2026, with Poppycott on the Westwick LAN (see `docs/pc-hap-config-explained.md`).
- The 10G DAC link to the CRS354.
- Rules that match a source address list of live devices (`svc-ha`, `svc-plex`, `admin`, `roaming`), because the laptop must not take a live address.

## Expect on swap night

- Devices keep their addresses, and their leases renew against the RB5009 within an hour.
- The gateway's MAC address changes. Most devices notice within a minute; one that does not needs its network link reset.
- The router's NTP server answers as unsynchronised until it has reached uk.pool.ntp.org, which needs PPPoE and AdGuard up.
- Both bridges run RSTP at the default priority. The CRS354's MAC is lower, so it stays root.
