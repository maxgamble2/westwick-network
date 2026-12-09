# Westwick cutover plan

From OPNsense on a flat 10.10.0.0/16 to the RB5009 with one subnet per VLAN. Three phases, possibly weeks apart. After every phase and every step, the house works as it did before.

| Phase | What changes | Rollback |
| --- | --- | --- |
| A | RB5009 replaces OPNsense. Every device keeps its current address. | To OPNsense, until the first device moves |
| B | Groups move to their VLANs, one at a time | Per step: put the port, SSID or VM tag back |
| C | The old /16 is removed; Trusted becomes 10.10.10.0/24 | Re-add the /16 address and DHCP network |

## How the interim works

### VLAN 10 carries the old network and Trusted

The CRS354 already runs the flat network as VLAN 10 (`config/exports/crs354-2026-11-24.rsc`): ether1 to ether48 and sfp-sfpplus4 are untagged 10, and VLAN 10 is tagged to BeepBoop and the CSS610. Trusted is also VLAN 10, so Trusted grows out of the old network instead of being built beside it.

Until Phase C, VLAN 10 is a single flat 10.10.0.0/16:

- The RB5009 holds 10.10.0.1/16 on `vlan10`, the address every device uses as its gateway today.
- One DHCP server, `dhcp-vlan10`, with one network entry: 10.10.0.0/16, gateway 10.10.0.1, DNS 10.10.1.1 (AdGuard, as now), NTP 10.10.0.1, domain gambles.cc.
- Pool 10.10.10.101 to .200. OPNsense's pool is 10.10.10.1 to .254, so phones and laptops already sit in 10.10.10.x; they renew into .101 to .200.
- The 56 current reservations (`config/generated/leases-legacy.rsc`) sit on `dhcp-vlan10`.
- A Trusted device moves by changing its lease address (`config/generated/leases-trusted-moves.rsc`). It stays on VLAN 10 with a /16 mask, so it still reaches unmoved devices directly.

Trusted keeps a /16 mask until Phase C on purpose. With 10.10.10.1/24 beside 10.10.0.1/16 on the same VLAN, a device on the /16 would send straight to a Trusted address while the reply went through the router. The router would see half of each connection and drop it as invalid.

### Reaching devices that have moved

A device still on the /16 believes every 10.10.x.x address is on its own segment, including the new VLAN subnets. Proxy ARP on `vlan10` makes the RB5009 answer for those addresses and route the traffic. It answers only for addresses routed out of another interface, so it never answers for devices still on VLAN 10. This is the one behaviour to bench-test before Phase A.

The new subnets (10.10.20.0 and up) do not overlap any address in use today (10.10.0.x to 10.10.10.x), so nothing collides.

### Firewall rules follow services, not subnets

Every rule that names a service uses an address list. Each move in Phase B changes one list entry, and every rule follows.

| Address list | Phase A | After the move |
| --- | --- | --- |
| `svc-adguard` | 10.10.1.1 | 10.10.20.2 |
| `svc-ha` | 10.10.4.1 | 10.10.20.5, 10.10.40.5 |
| `svc-pbx` | 10.10.5.1 | 10.10.50.2 |
| `svc-plex` | 10.10.1.7 | 10.10.20.4 (where Plex runs is still to confirm) |
| `svc-caddy-public` | 10.10.1.6 | 10.10.30.2 |
| `svc-wings` | 10.10.1.8 | 10.10.30.3 |
| `svc-printers` | 10.10.2.1 to 10.10.2.3 | 10.10.40.91 to .93 |
| `svc-frigate` | its current address | 10.10.20.7 |

During the interim, VLAN 10 (the old network and Trusted) may reach every VLAN, as the flat network does today. Each other VLAN gets its final rules from the moment its first device moves.

Port forwards cannot use address lists, so each `dst-nat` rule's `to-addresses` changes in the same step as its list.

### NAT reflection

OPNsense reflects the public address back inside. Until split DNS is in place, the RB5009 does the same: `dst-nat` matches the static WAN address from any inside interface, and a `masquerade` rule covers reflected connections (marked `reflect` in mangle) so replies come back through the router.

## Phase A: swap the router

### Before the window

1. Fill in the missing MACs and survey which device is on each CRS354 port.
2. Bench-build the RB5009 from `config/rb5009.rsc`, then upgrade it to RouterOS 7.21.3 (the CRS354's version) or later. Check that proxy ARP works across VLANs with a laptop on a test VLAN.
3. Load `leases-legacy.rsc` and the per-VLAN leases.
4. Cable RB5009 sfp-sfpplus1 to CRS354 sfp-sfpplus2 and add sfp-sfpplus2 to the switch bridge as a trunk (all VLANs tagged). Leave the RB5009's `vlan10` address, its DHCP servers and PPPoE disabled, so it never answers beside OPNsense.
5. Set up the WireGuard roaming peers for your phone and laptop. Keys go in the password vault.

### In the window

1. On OPNsense: disable the DHCP server and the LAN interface. Leave the box powered and its config untouched.
2. Move the Trooli cable to RB5009 ether1. The ether1 MAC is already D4:92:5E:9F:11:31.
3. On the RB5009: enable PPPoE, the `vlan10` address 10.10.0.1/16 and `dhcp-vlan10`. Lease time is 10 minutes for the first day.
4. Port forwards carried over, to today's targets:

| Service | Ports | Target |
| --- | --- | --- |
| Caddy | TCP 80, 443 | 10.10.1.6 |
| Minecraft | TCP/UDP 25565 to 25575 | 10.10.1.8 |
| Factorio | UDP 34197 to 34207 | 10.10.1.8 |
| A&A SIP and RTP | UDP 5000 to 5099, 10000 to 20000, from list `aa-sip` | 10.10.5.1 |
| Plex | TCP 32400 | 10.10.1.7 |
| WireGuard | UDP 51820 | RB5009 |

Not carried over: Parsec (UDP 8000 to 8010), NoMachine (4000), OpenVPN (1194), and Stalwart SMTP (TCP 25: OPNsense has the forward but no pass rule, so it does not work today).

### Tests before you call it done

- [ ] PPPoE up with the static address; a speed test from a wired PC.
- [ ] Ten devices from the Status column get their usual addresses, including a Nest Hub, a Shelly and a phone handset.
- [ ] No lease in 10.10.10.2 to .99 after the first day (`/ip dhcp-server lease print where address in 10.10.10.0/24 and dynamic`). Those addresses are for Trusted reservations.
- [ ] Websites through Caddy, from mobile data and from inside (NAT reflection).
- [ ] An outside call in and out through the A&A trunk.
- [ ] Plex from outside, Minecraft and Factorio connect.
- [ ] Home Assistant controls a Shelly, a Nest Hub plays from Music Assistant, the Crestron panels work.
- [ ] Casting to the Shield.
- [ ] From mobile data: phone and laptop over WireGuard roaming reach MAXIM-JONNY and the switch at 10.10.0.2.

### Rollback

Until the first device moves in Phase B: disable the RB5009's `vlan10` address and DHCP, move the Trooli cable back, re-enable OPNsense's LAN and DHCP. Reservations are identical on both, and the RB5009's pool sits inside OPNsense's, so no device needs a new address.

## Phase B: move a group at a time

Each step has the same shape:

1. Check the device's lease or static address in the IP schedule. The first time a VLAN is used, enable its DHCP server (`/ip dhcp-server enable dhcp-vlan40` and so on): VLANs 40 to 80 start disabled.
2. Move it: port PVID, SSID VLAN or VM tag; change any static address on the device.
3. Update its address list and port forward, and any DNS record that names it.
4. Test, then set its Status to Done in the Sheet.

Rollback for a step: put the port, SSID or VM tag back. The device's legacy reservation stays on `dhcp-vlan10` until Phase C, so it returns to its old address.

The order below puts low-risk groups first. Any order works, because rules follow the address lists.

| Step | Group | How devices move | Notes |
| --- | --- | --- | --- |
| B1 | Trusted | Run that device's line from `leases-trusted-moves.rsc`; it takes the new address at renewal or on reconnect | Nothing else changes |
| B2 | Services | Change the VM's tag on BeepBoop to 20 and its static address | Update `svc-ha`, `svc-plex`, `svc-frigate` and the Plex forward. DNS moves to the router's own resolver with adlists instead of moving AdGuard: copy AdGuard's local records into `/ip dns static`, add the adlists, set public upstreams, change the DNS on `dhcp-vlan10` to 10.10.0.1, and point Poppycott's gambles.cc forward at the Westwick router. Retire AdGuard once nothing asks it. Add Home Assistant's second NIC on 40 |
| B3 | DMZ | Build the public Docker host at 10.10.30.2; Wings to 10.10.30.3 | Update `svc-caddy-public`, `svc-wings` and the four forwards. Test from mobile data |
| B4 | IoT | `WESTWICK_IOT` SSID to VLAN 40; wired IoT ports to PVID 40, including the doorbell on ether1; change static devices (Front Porch RPi, DALI, ATIOS, EMS ESP, doorbell, Zebra printer) | First check in the UniFi client list that no IoT device is on the `Westwick` SSID. The U6 Pro's port becomes a trunk: 10 untagged, 40 and 98 tagged. Update `svc-printers` |
| B5 | VoIP | Phone ports to PVID 50 on the CRS354, US-8 and CSS610; PBX VM to tag 50 and 10.10.50.2; change the SNOM paging unit | Update `svc-pbx` and the A&A forward. Test an outside call and paging |
| B6 | Cameras | Camera ports to PVID 60 | Front door camera gets its reservation once its MAC is known |
| B7 | AV | Ports to PVID 70; change the static Crestron, BSS and Extron devices | Load the updated Crestron program in the same visit. Test panels, Home Assistant to the RMC4, casting |
| B8 | AoIP | Dante ports to PVID 80; DVS second NICs cabled | Turn on IGMP snooping on the CRS354 (querier on VLAN 80) and the US-8 first |
| B9 | Guest | `Westwick - Guest` SSID to VLAN 98 | Internet only from then on |
| B10 | Management | Move UniFi app, U6 Pro and US-8 settings first, then the AP port's native VLAN to 99; CSS610, BeepBoop, PDU, UPS, IPMI | The U6 Pro and US-8 use static addresses: change them in UniFi before changing their ports, or set them to DHCP with a reservation |

Trusted devices move first because nothing else changes for them. The switch keeps 10.10.0.2 on VLAN 10 so you can reach it as you do today; it moves to Management in Phase C.

## Phase C: remove the old network

Start when every row in the Sheet is Done and no lease on `dhcp-vlan10` is outside 10.10.10.0/24.

1. The day before, set `dhcp-vlan10` lease time to 10 minutes.
2. On the RB5009, in one change: add 10.10.10.1/24 to `vlan10`, change the DHCP network to 10.10.10.0/24 with gateway 10.10.10.1 and DNS 10.10.10.1, remove 10.10.0.1/16, turn off proxy ARP, and remove the legacy leases.
3. Clients pick up the /24 at their next renewal. Check a PC, a phone and a tablet.
4. CRS354: management address 10.10.99.2/24 on VLAN 99 only, default route via 10.10.99.1, unused ports into the dead VLAN.
5. Unplug OPNsense from sfp-sfpplus4; the new Proxmox host takes sfp-sfpplus3 and sfp-sfpplus4.
6. Lease time back to 1 day. Export all three router and switch configs to the repository.

Rollback: re-add 10.10.0.1/16 and the 10.10.0.0/16 DHCP network.

## Lease times

| When | `dhcp-vlan10` |
| --- | --- |
| First day after Phase A | 10 minutes |
| Phase B | 1 hour, so Trusted moves take effect quickly |
| Day before Phase C | 10 minutes |
| After Phase C | 1 day |
