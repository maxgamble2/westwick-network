# Poppycott hAP ax S config explained

Section numbers match `config/pc-hap.rsc`. Target: RouterOS 7.24.7 long-term or later, the same as the RB5009.

The hAP ax S was used before with an earlier config: the internet worked but speeds dropped. That config was read, backed up outside the repo and the router reset on 9 December 2026, then upgraded to 7.24.7 (RouterOS and boot firmware). The likely causes of the speed drops, all fixed here:

- **Shaping:** every VLAN was capped at 63 down and 18 up through queues that held 10 packets, so bursts were dropped and speeds came in uneven and under the cap. One first-in, first-out queue was shared by every device on the main network.
- **Wi-Fi:** 5 GHz could land on DFS channels (it was on 5700 MHz), and fast roaming (802.11r over DS) was on with a single access point.
- **No FastTrack.**

Its WAN settings (EE's generic login, CHAP, untagged on ether1) worked and are kept.

## 1. Identity, clock, IPv6

Identity `poppycott-router` (matching `westwick-router`), London time, IPv6 off as at Westwick.

## 2. Interfaces

| Port | Use |
| --- | --- |
| ether1 | Openreach ONT. PPPoE runs untagged |
| ether2 | Admin port, VLAN 99 |
| ether3 | TV once wired, VLAN 70 |
| ether4 | Spare Trusted port, VLAN 10 |
| ether5 | Phone, VLAN 50. PoE out on: the phone is powered from it, and ether5 is the only PoE-out port |
| sfp1 | Spare, disabled |

ether1 has MTU 1508 so PPPoE can carry full 1500-byte packets (section 5). VLANs 40 and 60 exist with nothing on them, ready for IoT and cameras.

## 3. Wi-Fi

Two SSIDs on both radios (confirmed 9 December 2026):

- **Poppycott:** Trusted, WPA2 and WPA3. The TV joins this until it is wired.
- **Poppycott - Guest:** VLAN 98, client isolation, internet only.

5 GHz runs at up to 80 MHz and skips DFS channels. A radar detection on a DFS channel forces a channel change and a gap in service, which is one possible cause of the speed drops seen with the old config. 2.4 GHz is fixed at 20 MHz. On this unit `wifi1` is the 2.4 GHz radio and `wifi2` the 5 GHz one (checked with `/interface wifi radio print`). Fast roaming stays off: there is one access point. The `Poppycott` passphrase stays the same as before, so existing devices rejoin without being set up again.

## 4. Bridge ports and VLANs

Each wired port and SSID is an untagged member of one VLAN. VLAN filtering stays off until section 14 so a MAC Winbox session survives the build.

## 5. PPPoE WAN

EE full fibre runs on BT's network. As EE documents for full fibre, and as the old config ran: PPPoE untagged on ether1 (no VLAN 101), CHAP, and EE's generic login, the same for every customer (username `bthomehub@btbroadband.com`; password in the vault). DNS stays local (section 8) instead of EE's. The session asks for a 1500-byte MTU and MRU (RFC 4638) and falls back to 1492, the old config's value, if EE does not offer it; either works, because section 12 clamps TCP.

## 6 and 7. Addresses and DHCP

Gateway .1 on every VLAN, pools .101 to .200 (Management included, for setup and new gear; fixed devices stay at .2 to .99), router as DNS and NTP. Guest is handed public DNS (1.1.1.1 and 9.9.9.9) instead: the router sends gambles.cc names to Westwick's AdGuard, which answers with internal addresses guests cannot reach, so public DNS gives them the public addresses. The phone (10.11.50.11) and TV (10.11.70.11) get reservations once their MACs are known.

## 8. DNS and NTP

Internet names resolve locally (1.1.1.1 and 9.9.9.9), so Poppycott keeps working when the tunnel is down. Names under gambles.cc go over the tunnel to Westwick's resolver; the address changes in step B2. The exception is `westwick.gambles.cc`, the tunnel endpoint: it always comes from public DNS, because the tunnel cannot carry the query that opens it, and AdGuard would answer with an internal address. Static DNS entries match in order, so it is listed first.

The mDNS repeater links Trusted, AV and Guest, so guests can find and cast to the TV. It links every listed VLAN with every other, so a guest device can see the names Trusted devices announce, but the firewall stops it connecting to them.

## 9. WireGuard

Poppycott dials out to `westwick.gambles.cc` (Westwick's fixed Trooli address); nothing is open to the internet here. All of 10.0.0.0/8 routes into the tunnel, so a third site needs no change at Poppycott. MTU 1432, as at Westwick. Westwick's public key is in the config (a public key is not a secret). A 25-second keepalive holds the tunnel open so Westwick admin can reach Poppycott. Westwick needs a matching peer for this router (allowed 10.0.255.2/32 and 10.11.0.0/16).

### What crosses between the sites

The tunnel is routed, not bridged, so broadcast and multicast never cross: no mDNS, SSDP or ARP. Home Assistant at Westwick discovers devices that way, so Poppycott devices do not appear in it unless one connects to it on purpose (the companion app, say). Internet traffic leaves Poppycott through EE, never through Westwick. Only these cross:

- Trusted devices reaching an address at Westwick, which is something a person asked for.
- Calls between the phone and the PBX (under 100 kbit/s each).
- DNS queries for gambles.cc names (small).
- Admin and monitoring from Westwick to Poppycott Management.
- The tunnel keepalive (a few bytes every 25 seconds).

AdGuard answers gambles.cc names with Caddy's internal address, so a Poppycott laptop opening a gambles.cc site reaches it through the tunnel instead of over the internet. The data comes from Westwick either way, so the line carries no more.

## 10. Address lists

`westwick-admin` holds the Westwick devices allowed to manage this router: the roaming phone and laptop, Westwick Management, the monitoring host, MAXIM-JONNY at both its addresses, and the MAXIM-PHOENIX laptop: its Ethernet at both addresses and its Wi-Fi at 10.10.10.16 (a reservation). `westwick-pbx` holds the PBX at its current and future address.

## 11. Firewall

- **Input:** DNS, DHCP and NTP from the LAN; mDNS from Trusted, AV and Guest for the repeater; SSH and Winbox from VLAN 99 and from `westwick-admin` over the tunnel; the API over TLS from the same list, for monitoring later (the service stays off until then).
- **Forward:**
  - Trusted reaches the internet and the tunnel. Westwick's firewall decides what Poppycott may reach there.
  - VoIP reaches the internet and the Westwick PBX, at its current and future address. The PBX can open connections to the phone, so incoming call audio is not dropped while the phone has not yet sent any.
  - Guest reaches the internet and the AV VLAN, so guests can cast to the TV once it is wired. While the TV is on Wi-Fi it is on Trusted, and guests cannot cast to it.
  - IoT, AV and Management reach the internet only.
  - Cameras reach nothing.
  - Westwick admin and monitoring reach Management.
- **FastTrack:** on for everything except VoIP, so call traffic always passes through its queue.

## 12. MSS clamping and VoIP marking

TCP is clamped to fit the PPPoE and tunnel MTUs. Connections from VLAN 50 are marked `voip`.

## 13. Queues

The upload is 20 Mbps, so a large upload (a Plex stream to Westwick, a backup) could delay calls.

- **Line:** CAKE on the PPPoE upload, just under the line rate, keeps the queue in the router instead of the ONT and shares the line fairly between the tunnel and internet traffic.
- **Tunnel:** inside the tunnel, calls go first.

The limits (18 and 17 Mbps) are placeholders: VERIFY with a speed test and set them a little under the measured upload.

## 14. Turn on VLAN filtering

After this, reconnect on ether2 at 10.11.99.1.

## 15. Hardening

The same as the RB5009: SSH and Winbox only, limited to Poppycott Management and Westwick; MAC Winbox and neighbour discovery on Management only; unused services off.

## 16. Secrets and go-live

The PPPoE password and Wi-Fi passphrases come from the password vault; `Poppycott` keeps its old passphrase so devices rejoin. Westwick gets a peer for this router. Then enable PPPoE.

## Tests

- [ ] `/interface pppoe-client monitor pppoe-ee once` shows the session up, and the MTU (1500 or 1492).
- [ ] A speed test on Ethernet near 70 down and 20 up; set the queue limits from it.
- [ ] A speed test on 5 GHz Wi-Fi in the room with the TV.
- [ ] The tunnel is up (`/interface wireguard peers print` shows a recent handshake); 10.10.0.1 answers a ping.
- [ ] A gambles.cc name resolves from a Poppycott laptop.
- [ ] The phone registers to the PBX; a call while a large upload runs stays clear.
- [ ] A guest device gets internet and cannot reach a Trusted device or anything at Westwick.

## Bench test, 9 December 2026

Built on the router from this file plus the secrets: a reset with no defaults, with the config run automatically after the reset. Admin is the built-in `admin` account for now (password in the vault). The config applied without errors. A temporary test section of mine failed (it tried to remove a built-in bridge VLAN entry) and was finished by hand; the router now matches this file exactly (export in `config/exports/poppycott-router-2026-12-09.rsc`). PPPoE is enabled, waiting for the ONT.

| Test | Result |
| --- | --- |
| DHCP on all seven VLANs | Pass. Right gateway, DNS, NTP and domain on each; Guest gets 1.1.1.1 and 9.9.9.9 and 4-hour leases |
| Router access | Pass. SSH and Winbox only from Management; blocked from Trusted, Guest, AV, IoT and Cameras. Web, Telnet, FTP, API, API-SSL and the reverse proxy are off |
| DNS and NTP from each VLAN | Pass |
| Forwarding, 23 probes | Pass. Trusted reaches every VLAN and Westwick; Guest reaches AV (casting) and nothing else local or at Westwick; VoIP reaches only the PBX at both addresses; IoT, AV, Cameras and Management reach nothing local or at Westwick |
| mDNS repeater | Pass. Repeated between Trusted, AV and Guest both ways; not to IoT, Cameras or Management |
| DNS forwarding | Pass. `westwick.gambles.cc` goes only to public DNS; other gambles.cc names go to Westwick's resolver; other names never go to Westwick |
| Wi-Fi | Both SSIDs up on both radios; 2.4 GHz on channel 1, 5 GHz on channel 161 at 80 MHz (no DFS) |
| PoE on ether5 | On, waiting for a device |

Not tested on the bench: PPPoE against EE, internet access from each VLAN (no WAN), the tunnel (Westwick has no peer for this router yet), Wi-Fi with a client, the phone, CAKE and speed.

