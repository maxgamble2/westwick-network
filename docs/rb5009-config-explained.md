# RB5009 config explained

Section numbers match `config/rb5009.rsc`. The file builds the Phase A state described in `docs/cutover-plan.md`: everything in place beside OPNsense, with VLAN 10, its DHCP server and PPPoE switched off until the swap.

Target: RouterOS 7.24.7 long-term or later. The CRS354 runs 7.21.3 today.

## 1. Identity, clock, IPv6, CPU

Identity `westwick-router`, London time, IPv6 off (revisited later with a static /56). The CPU frequency stays on `auto`, which already reports 1400 MHz. Fixing it would need device-mode `routerboard=yes`, which stays locked; only `scheduler` is unlocked (9 December 2026), so timed rollback jobs work.

## 2. Interfaces

- ether1 is the WAN, with OPNsense's spoofed MAC (D4:92:5E:9F:11:31) so Trooli sees the same device.
- ether1's MTU is 1508, so PPPoE can carry 1500-byte packets (section 5). The RB5009's default L2 MTU is 1596, which leaves room.
- sfp-sfpplus1 is the only trunk, to CRS354 sfp-sfpplus2.
- ether8 is a local admin port on VLAN 99.
- ether2 to ether4 are disabled. ether5 to ether7 are spare VLAN 10 access ports (user's call, 9 December 2026). Any one doubles as the fallback for the 10G trunk: a copper cable to any ordinary CRS354 port restores the house network at 1 Gbit if the DAC link fails. ether7 started as a temporary fallback on swap night. If two links are ever connected, RSTP blocks the extra one. Until Phase C they reach almost everything, because the house is one flat VLAN 10; after that, Trusted only. With the full CRS354 config one can become a tagged backup trunk left plugged in.
- There is one VLAN interface per VLAN, named by ID (`vlan10` to `vlan99`).
- Interface lists:
  - `WAN` holds ether1 and `pppoe-trooli`.
  - `LAN` holds every routed VLAN. AoIP is left out on purpose, so no rule that names `LAN` can ever reach it.
  - `MGMT` limits MAC Winbox and neighbour discovery. It includes VLAN 10 until Phase C, because you manage everything from Trusted today.

## 3. Bridge ports and VLANs

The bridge carries every VLAN tagged on sfp-sfpplus1, VLAN 99 untagged on ether8 and VLAN 10 untagged on the spare ports ether5 to ether7 (so VLAN 10 has its own bridge VLAN entry). VLAN filtering stays off until section 16 so a MAC Winbox session survives the build.

## 4. Addresses

Every VLAN gets .1. VLAN 10 is the exception: it gets 10.10.0.1/16, the address every device on the old flat network already uses as its gateway. It is disabled until the swap, so the RB5009 can be cabled beside OPNsense without both answering.

`send-redirects=no` stops the router telling VLAN 10 devices to talk to each other directly when it forwards between two addresses on the same VLAN.

## 5. PPPoE WAN

For best performance the session asks for a full 1500-byte MTU and MRU instead of PPPoE's usual 1492. This is the RFC 4638 mechanism. The PPPoE header is 8 bytes, so the Ethernet frame on ether1 is 1508 bytes; section 2 allows for that.

Trooli does not state whether it supports this. If it does not, the session comes up at 1492, which still works: section 14 clamps TCP to fit either way. Check after connecting with `/interface pppoe-client monitor pppoe-trooli`, and with `/ping 1.1.1.1 size=1500 do-not-fragment`, which only succeeds at 1500.

Trooli assigns its fixed address through PPPoE, so it is never typed in. The `trooli` PPP profile copies the address into the `wan-ip` list each time the session comes up (section 7).

Other choices:
- The default route comes from PPPoE, and peer DNS is ignored.
- The login is never in the file: set it from the password vault.
- FastTrack (section 12) carries established connections past the firewall, which matters most for PPPoE throughput on one core.
- There are no queues on the WAN, so FastTrack applies to all of it.

## 6. DNS and NTP

The router answers DNS for the new VLANs and forwards to AdGuard (`svc-adguard`). VLAN 10 clients are handed 10.10.1.1 directly until AdGuard moves in step B2, exactly as OPNsense does now. The mDNS repeater links VLANs 10 and 70 only, for casting to the Shield. The router is the NTP server for every VLAN, as OPNsense was (10.10.0.1).

## 7. Address lists

Each `svc-*` list holds one service's current address, with its new address in the comment. Every firewall rule that names a service uses its list, so a Phase B move is a single list edit. `admin` holds the two PCs allowed into Management, at their old addresses until step B1. `aa-sip` holds A&A's SIP ranges. `wan-ip` holds Trooli's fixed address, filled in by the PPPoE profile (section 5); port forwards match it, so the same rules serve the internet and NAT reflection.

## 8. DHCP

| Server | Pool | Notes |
| --- | --- | --- |
| `dhcp-vlan10` | 10.10.10.101 to .200 | Network 10.10.0.0/16, gateway 10.10.0.1, DNS 10.10.1.1. Carries the 56 current reservations. Disabled until the swap; 10-minute leases at first |
| 40, 50, 60, 70 | .101 to .200 | Router as gateway, DNS and NTP. Disabled until the VLAN's first device moves in Phase B (decided 9 December 2026), so nothing already on those switch VLANs takes a lease by accident |
| `dhcp-vlan80` | .101 to .200 | Disabled until step B8. No gateway, no DNS, no NTP (`dns-none` and `ntp-none`): AoIP devices get an address and nothing else |
| `dhcp-vlan98` | .101 to .200 | 4-hour leases for guests; router as DNS and NTP |
| `dhcp-vlan99` | .101 to .200 | Management. Router as gateway, DNS and NTP; 1-day leases |

Services and DMZ have no DHCP server; their devices are static. Management has one, as at every site, for setting up and adding gear; its fixed devices keep their static addresses in .2 to .99. Reservations are generated from the IP schedule (`schedule/leases.py`) and imported, never typed by hand. `dns-none=yes` is accepted on 7.24.7. A network with no `ntp-server` does not mean no NTP: RouterOS picks one of its own addresses (the bench test saw 10.10.80.1 handed to Guest), so every network sets `ntp-server` or `ntp-none`.

## 9. WireGuard

One interface, `wg0`, on UDP 51820 carries the Poppycott tunnel (10.0.255.1/30) and the roaming peers (10.10.250.0/24). MTU 1432 fits inside Poppycott's 1492-byte PPPoE. Peers go in by hand with their public keys; private keys never leave their devices.

The Poppycott peer was added on 9 December 2026. It has no endpoint on this side: Poppycott has no fixed address, so it connects in to `westwick.gambles.cc` and its 25-second keepalive holds the tunnel open. Its allowed addresses (10.0.255.2/32 and 10.11.0.0/16) are what this router will accept from it and route to it.

The roaming peers (your phone at 10.10.250.2, the laptop at .3) were added and tested from mobile data on 9 December 2026. WireGuard needs one key per device: a shared key would let only one device connect at a time and could not be revoked for one device alone. To keep that easy, the router makes each device's keys and a ready-made client config (`show-client-config`, or Show Client Config in Winbox, which shows a QR code for the phone app). The trade-off is that the router holds each device's private key. The tunnel is split: only 10.10.0.0/16 and 10.11.0.0/16 go through it, with the router as DNS. The endpoint is `westwick.gambles.cc`, which AdGuard answers with the public address (a rewrite that overrides the `*.gambles.cc` wildcard), so it works away and at home. An input rule accepts WireGuard sent from inside the house to the public address, so a device can keep the tunnel on at home. The `roaming` address list is the whole 10.10.250.0/24, so a new device needs only a peer. Winbox neighbour discovery does not cross the tunnel: connect by address.

Roaming addresses sit inside 10.10.0.0/16, so during the interim a VLAN 10 device replies to your phone through proxy ARP on `vlan10`, like any other moved address.

## 10. Firewall raw

Empty for now. CrowdSec comes later; when it does, its bans are dropped here, before connection tracking, so banned addresses cost the router as little as possible. Check the address-list name `cs-routeros-bouncer` writes to at that point.

## 11. Firewall input

The router accepts:
- WireGuard from the internet
- DNS, DHCP and NTP from the LAN VLANs and the tunnel
- SSH and Winbox from Management, the roaming peers and, until Phase C, VLAN 10
- mDNS (UDP 5353 to 224.0.0.251) from Trusted and AV, because the repeater in section 6 only sees packets the input chain lets in
- the API over TLS from the monitoring host

AoIP may only send DHCP requests. Everything else is dropped.

## 12. Firewall forward

Rules are grouped by source. FastTrack, established and related come first; AoIP is dropped in both directions before any accept rule can match it.

- **12a, interim:** VLAN 10 (the old network and Trusted) reaches everything, as the flat network does today. Home Assistant, Plex and the UniFi app may reach devices that have not moved yet. Every rule here starts with `INTERIM` and is removed in Phase C.
- **12b, Trusted:** internet, Services, PBX web, printers and casting to the Shield. The admin PCs also reach Management at both sites. These rules are shadowed by 12a until Phase C, so they are already tested by the time they matter.
- **12c, roaming:** roaming devices (10.10.250.0/24) act as Trusted plus Management, at both sites.
- **12d, Poppycott:**
  - Poppycott Trusted reaches Services, Home Assistant, Plex and the PBX web interface.
  - Until step B2, Services are still at 10.10.1.x on VLAN 10, so an `INTERIM` rule lets Poppycott Trusted reach that range (the NAS, and the internal Caddy behind the gambles.cc sites).
  - Poppycott VoIP reaches the PBX for SIP (UDP 5060) and RTP.
  - The PBX reaches the Poppycott phone, for incoming calls. Until the PBX moves to VLAN 50 (step B5), the 12a interim rule already allows this.
  - Monitoring reaches Poppycott Management.
  - The Poppycott router (10.0.255.2) reaches the resolver for gambles.cc names.
- **12e, Services:** internet; Home Assistant to the Crestron on CIP (TCP 41794); Plex to the HDHomeRun; Frigate to cameras on RTSP and HTTP; monitoring to Management.
- **12f, DMZ:** internet only. Each published backend gets its own rule as it moves.
- **12g, IoT:** internet, and Home Assistant on MQTT (1883), Slimproto (3483) and the Music Assistant stream (8097). Most Home Assistant traffic goes through Caddy, so the wall dashboards will need the internal Caddy once it exists. A disabled log rule (`IOT-DROP`) sits before the final drop: turn it on during step B4 to see anything else IoT devices need.
- **12h to 12j:** VoIP to the internet and the PBX; AV to the internet and Plex; Guest and Management to the internet only.
- **Cameras:** no rule at all, so cameras have no internet access and reach nothing else.

## 13. NAT

- **Masquerade:** for the internet, plus a second masquerade for reflected connections so replies come back through the router. A mangle rule marks new connections from inside to `wan-ip` as `reflect`, and the masquerade matches that mark (`connection-nat-state` is not accepted in the NAT table). Reflection stays until split DNS is in place.
- **Port forwards:** the ones OPNsense has today, to today's addresses; each comment names its Phase B target.
- **A&A forward:** only accepted from the `aa-sip` ranges, and only from the internet.
- **Dropped:** Parsec, NoMachine, OpenVPN and Stalwart SMTP are not carried over.

## 14. MSS clamping

Clamps TCP to fit the PPPoE and WireGuard MTUs, so connections never depend on ICMP "too big" messages reaching the sender.

## 15. Bridge settings

The bridge only carries VLANs up to the router, so it does not run bridged traffic through the IP firewall.

## 16. Turn on VLAN filtering

After this the router only accepts tagged frames on the bridge, apart from ether8's VLAN 99. Reconnect at 10.10.99.1.

## 17. Hardening

- Services: only SSH and Winbox, from Management, roaming and (until Phase C) the old network. The API over TLS is off until its certificate exists.
- MAC Winbox and neighbour discovery: Management only.
- Off: the 7.24 reverse proxy (TCP 443), bandwidth server, proxy, SOCKS, UPnP and cloud DDNS (`ddns-enabled=auto`, because RouterOS accepts only `auto` or `yes`; `auto` stays off while back-to-home is disabled).
- The SIP helper (`/ip firewall service-port`) is off. It rewrites SIP packets through NAT, OPNsense has nothing like it, and the PBX handles NAT itself.
- Users: a named admin (`westwick`) and a read-only `mktxp` user. Passwords are in the password vault.

## 18. Phase A swap

Commands to run in the window, in order, after OPNsense's LAN and DHCP are off:
1. Enable the VLAN 10 address, proxy ARP, `dhcp-vlan10` and PPPoE.
2. Check the negotiated MTU and that `wan-ip` holds Trooli's address.

The full checklist is in `docs/cutover-plan.md`.

## 19. Phase C

Commands to remove the old network in one session:
- Add 10.10.10.1/24.
- Narrow the DHCP network to Trusted. The command finds it by comment, because `[find address=10.10.0.0/16]` matches nothing on 7.24.7 and would change nothing.
- Remove the /16, proxy ARP, legacy leases and every `INTERIM` rule.
- Limit management to VLAN 99 and the roaming peers.
