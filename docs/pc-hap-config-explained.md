# Poppycott hAP ax S config explained

Section numbers match `config/pc-hap.rsc`. Target: RouterOS 7.24.7 long-term or later, the same as the RB5009.

The hAP ax S was used before with an earlier config: the internet worked but speeds dropped. That config has not been reviewed yet. Export it before the reset; once it is read, its PPPoE and Wi-Fi settings can be compared with this file.

## 1. Identity, clock, IPv6

Identity `pc-hap`, London time, IPv6 off as at Westwick.

## 2. Interfaces

| Port | Use |
| --- | --- |
| ether1 | Openreach ONT. PPPoE runs on VLAN 101 (`vlan101-ee`) |
| ether2 | Phone (wired), VLAN 50 |
| ether3 | TV once wired, VLAN 70 |
| ether4 | Spare Trusted port, VLAN 10 |
| ether5 | Admin port, VLAN 99. PoE out off |
| sfp1 | Spare, disabled |

ether1 and VLAN 101 have MTU 1508 so PPPoE can carry full 1500-byte packets (section 5). VLANs 40 and 60 exist with nothing on them, ready for IoT and cameras.

## 3. Wi-Fi

Two SSIDs on both radios (confirmed 9 December 2026):

- **Poppycott:** Trusted, WPA2 and WPA3. The TV joins this until it is wired.
- **Poppycott - Guest:** VLAN 98, client isolation, internet only.

5 GHz runs at up to 80 MHz and skips DFS channels. A radar detection on a DFS channel forces a channel change and a gap in service, which is one possible cause of the speed drops seen with the old config. 2.4 GHz is fixed at 20 MHz. VERIFY which radio is 5 GHz with `/interface wifi radio print` before pasting.

## 4. Bridge ports and VLANs

Each wired port and SSID is an untagged member of one VLAN. VLAN filtering stays off until section 14 so a MAC Winbox session survives the build.

## 5. PPPoE WAN

EE over Openreach FTTP: PPPoE on VLAN 101. The session asks for a 1500-byte MTU and MRU (RFC 4638) and falls back to 1492 if EE does not offer it; either works, because section 12 clamps TCP. The login comes from the password vault (section 16).

## 6 and 7. Addresses and DHCP

Gateway .1 on every VLAN, pools .101 to .200 (Management included, for setup and new gear; fixed devices stay at .2 to .99), router as DNS and NTP. The phone (10.11.50.11) and TV (10.11.70.11) get reservations once their MACs are known.

## 8. DNS and NTP

Internet names resolve locally (1.1.1.1 and 9.9.9.9), so Poppycott keeps working when the tunnel is down. Names under gambles.cc go over the tunnel to Westwick's resolver; the address changes in step B2. The mDNS repeater links Trusted and AV, as at Westwick.

## 9. WireGuard

Poppycott dials out to Westwick's static address; nothing listens here, so there is no inbound port. All of 10.0.0.0/8 routes into the tunnel, so a third site needs no change at Poppycott. MTU 1432, as at Westwick. The peer goes in with Westwick's public key from the vault.

## 10. Address lists

`westwick-admin` holds the Westwick devices allowed to manage this router: the roaming phone and laptop, Westwick Management, the monitoring host and MAXIM-JONNY at both its addresses.

## 11. Firewall

- **Input:** DNS, DHCP and NTP from the LAN; mDNS from Trusted and AV for the repeater; SSH and Winbox from VLAN 99 and from `westwick-admin` over the tunnel; the API over TLS from the same list for monitoring later.
- **Forward:**
  - Trusted reaches the internet and the tunnel. Westwick's firewall decides what Poppycott may reach there.
  - VoIP reaches the internet and the Westwick PBX, at its current and future address.
  - IoT, AV, Guest and Management reach the internet only.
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

After this, reconnect on ether5 at 10.11.99.1.

## 15. Hardening

The same as the RB5009: SSH and Winbox only, limited to Poppycott Management and Westwick; MAC Winbox and neighbour discovery on Management only; unused services off.

## 16. Secrets and go-live

PPPoE login, Wi-Fi passphrases and the WireGuard peer come from the password vault. Then enable PPPoE.

## Tests

- [ ] `/interface pppoe-client monitor pppoe-ee once` shows the session up, and the MTU (1500 or 1492).
- [ ] A speed test on Ethernet near 70 down and 20 up; set the queue limits from it.
- [ ] A speed test on 5 GHz Wi-Fi in the room with the TV.
- [ ] The tunnel is up (`/interface wireguard peers print` shows a recent handshake); 10.10.0.1 answers a ping.
- [ ] A gambles.cc name resolves from a Poppycott laptop.
- [ ] The phone registers to the PBX; a call while a large upload runs stays clear.
- [ ] A guest device gets internet and cannot reach a Trusted device or anything at Westwick.
