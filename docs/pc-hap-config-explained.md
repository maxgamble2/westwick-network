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
| ether2 | Trusted, VLAN 10. Feeds an unmanaged switch for the TV, the streaming player, the audio streamer and Home Assistant |
| ether3 | Management port, VLAN 99 |
| ether4 | Phone, VLAN 50. The Yealink T41P runs from its own adapter: the router's PoE out is passive (about 24 V) and the phone needs 802.3af |
| ether5 | AP port: Management untagged (for the AP's own address), Trusted and Guest tagged. PoE out on (`auto-on`), for the UniFi AC LR kept in reserve in case the hAP's Wi-Fi does not cover the house from its cupboard; the AC LR runs on 24 V passive |
| sfp1 | Spare, disabled |

ether1 has MTU 1508 so PPPoE can carry full 1500-byte packets (section 5).

Everything at home is on Trusted, for simplicity (user's call, 9 December 2026); only guests and the phone are kept apart. VLANs 40 (IoT), 60 (Cameras) and 70 (AV) stay configured, with DHCP and firewall rules but no ports, so a larger router or a managed switch can use them later without a redesign.

The AC LR would need, besides this port: the `Poppycott` and `Poppycott - Guest` networks on VLANs 10 and 98 in the UniFi app's Poppycott site, a rule at each end letting Poppycott Management reach the UniFi app at Westwick (TCP 8080, UDP 3478), and the hAP's own Wi-Fi turned off.

## 3. Wi-Fi

Two SSIDs on both radios (confirmed 9 December 2026):

- **Poppycott:** Trusted, WPA2 and WPA3.
- **Poppycott - Guest:** VLAN 98, client isolation, internet only.

5 GHz runs at up to 80 MHz and skips DFS channels. A radar detection on a DFS channel forces a channel change and a gap in service, which is one possible cause of the speed drops seen with the old config. 2.4 GHz is fixed at 20 MHz. On this unit `wifi1` is the 2.4 GHz radio and `wifi2` the 5 GHz one (checked with `/interface wifi radio print`). Fast roaming stays off: there is one access point. The `Poppycott` passphrase stays the same as before, so existing devices rejoin without being set up again.

## 4. Bridge ports and VLANs

Each wired port and SSID is an untagged member of one VLAN. VLAN filtering stays off until section 14 so a MAC Winbox session survives the build.

## 5. PPPoE WAN

EE full fibre runs on BT's network. As EE documents for full fibre, and as the old config ran: PPPoE untagged on ether1 (no VLAN 101), CHAP, and EE's generic login, the same for every customer (username `bthomehub@btbroadband.com`; password in the vault). DNS stays local (section 8) instead of EE's. The session asks for a 1500-byte MTU and MRU (RFC 4638) and falls back to 1492, the old config's value, if EE does not offer it; either works, because section 12 clamps TCP.

## 6 and 7. Addresses and DHCP

Gateway .1 on every VLAN, pools .101 to .200 (Management included, for setup and new gear; fixed devices stay at .2 to .99), router as DNS and NTP. Guest is handed public DNS (1.1.1.1 and 9.9.9.9) instead: the router sends gambles.cc names to Westwick's AdGuard, which answers with internal addresses guests cannot reach, so public DNS gives them the public addresses. Reservations: the phone at 10.11.50.11 and the TV, wired, at 10.11.10.11.

## 8. DNS and NTP

Internet names resolve locally (1.1.1.1 and 9.9.9.9), so Poppycott keeps working when the tunnel is down. Names under gambles.cc go over the tunnel to Westwick's resolver; the address changes in step B2. The exception is `westwick.gambles.cc`, the tunnel endpoint: it always comes from public DNS, because the tunnel cannot carry the query that opens it, and AdGuard would answer with an internal address. Static DNS entries match in order, so it is listed first.

The mDNS repeater links Trusted and AV, as at Westwick; it does nothing until something is on AV. The TV is on Trusted, so guests cannot cast to it: that would mean letting Guest into Trusted.

### 8a. Ad blocking

Added 13 December 2026. The router blocks ads and trackers itself with a RouterOS adlist, so blocking works when the tunnel is down. The list is StevenBlack's unified hosts file; at step B2 both sites move to the same lists.

- Blocked names are answered with 0.0.0.0. Only the listed name is blocked, not names below it.
- The list is held in the DNS cache, so the cache is raised to 16 MiB first; MikroTik's manual puts about 75 000 names at about 6 MiB.
- The router checks the list every 4 hours.
- Guest is handed public DNS directly, so guests are not filtered.
- To unblock one name, add a `FWD` static entry for it with no `forward-to`. A static A record does not override a block.
- To pause all blocking for a while: `/ip dns adlist pause duration=10m`.

Check after adding: `/ip dns adlist print` shows a `name-count` in the tens of thousands, and `/log print where topics~"dns"` shows no errors. If the log shows an SSL error, the router could not verify GitHub's certificate: set `ssl-verify=no` on the list.

Applied 13 December 2026: `name-count` 87 693, cache use about 6.5 MiB of 16, no DNS errors in the log. Asked through the router from Trusted, `doubleclick.net` answered 0.0.0.0 while Google, YouTube, Netflix and the BBC resolved; internet, PPPoE and the tunnel were unaffected. The router's own `:resolve` skips the adlist, so test from a client (`dig @10.11.10.1 <name>`).

## 9. WireGuard

Poppycott dials out to `westwick.gambles.cc` (Westwick's fixed Trooli address); nothing is open to the internet here. All of 10.0.0.0/8 routes into the tunnel, so a third site needs no change at Poppycott. MTU 1432, as at Westwick. Westwick's public key is in the config (a public key is not a secret). A 25-second keepalive holds the tunnel open so Westwick admin can reach Poppycott. Westwick's peer for this router (allowed 10.0.255.2/32 and 10.11.0.0/16) was added on 9 December 2026.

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

- **Input:** DNS, DHCP and NTP from the LAN; mDNS from Trusted and AV for the repeater; SSH and Winbox from VLAN 99 and from `westwick-admin` over the tunnel; the API over TLS from the same list, for monitoring later (the service stays off until then).
- **Forward:**
  - Trusted reaches the internet and the tunnel. Westwick's firewall decides what Poppycott may reach there.
  - VoIP reaches the internet and the Westwick PBX, at its current and future address. The PBX can open connections to the phone, so incoming call audio is not dropped while the phone has not yet sent any.
  - Guest reaches the internet only.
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

After this, reconnect on ether3 at 10.11.99.1.

## 15. Hardening

The same as the RB5009: SSH and Winbox only, limited to Poppycott Management and Westwick; MAC Winbox and neighbour discovery on Management only; unused services off.

## 16. Secrets and go-live

The PPPoE password and Wi-Fi passphrases come from the password vault; `Poppycott` keeps its old passphrase so devices rejoin. Westwick gets a peer for this router. Then enable PPPoE.

## Tests

- [ ] `/interface pppoe-client monitor pppoe-ee once` shows the session up, and the MTU (1500 or 1492).
- [ ] A speed test on Ethernet near 70 down and 20 up; set the queue limits from it.
- [ ] A speed test on 5 GHz Wi-Fi in the room with the TV.
- [ ] The tunnel is up from EE (`/interface wireguard peers print` shows a recent handshake); 10.10.0.1 answers a ping. Tested from the Westwick LAN on 9 December 2026.
- [ ] A gambles.cc name resolves from a Poppycott laptop.
- [ ] The phone registers to the PBX; a call while a large upload runs stays clear.
- [ ] A guest device gets internet and cannot reach a Trusted device or anything at Westwick.

## Bench test, 9 December 2026

Built on the router from this file plus the secrets: a reset with no defaults, with the config run automatically after the reset. Admin was the built-in `admin` account during the build; on 9 December 2026 a named admin, `poppycott`, replaced it and `admin` was disabled (password in the vault). The config applied without errors. A temporary test section of mine failed (it tried to remove a built-in bridge VLAN entry) and was finished by hand; the router now matches this file exactly (export in `config/exports/poppycott-router-2026-12-09.rsc`). PPPoE is enabled, waiting for the ONT.

| Test | Result |
| --- | --- |
| DHCP on all seven VLANs | Pass. Right gateway, DNS, NTP and domain on each; Guest gets 1.1.1.1 and 9.9.9.9 and 4-hour leases |
| Router access | Pass. SSH and Winbox only from Management; blocked from Trusted, Guest, AV, IoT and Cameras. Web, Telnet, FTP, API, API-SSL and the reverse proxy are off |
| DNS and NTP from each VLAN | Pass |
| Forwarding, 23 probes | Pass. Trusted reaches every VLAN and Westwick; Guest reaches AV (casting) and nothing else local or at Westwick; VoIP reaches only the PBX at both addresses; IoT, AV, Cameras and Management reach nothing local or at Westwick |
| mDNS repeater | Pass. Repeated between Trusted, AV and Guest both ways; not to IoT, Cameras or Management |
| DNS forwarding | Pass. `westwick.gambles.cc` goes only to public DNS; other gambles.cc names go to Westwick's resolver; other names never go to Westwick |
| Wi-Fi | Both SSIDs up on both radios; 2.4 GHz on channel 1, 5 GHz on channel 161 at 80 MHz (no DFS) |
| PoE on ether5 | The router powered the T41P (`powered-on`, pair B) but the phone did not start, because the port gives passive PoE and the phone needs 802.3af. The phone moved to its own adapter |

Ports changed later the same day to the layout in section 2 (the bench results above were with the earlier layout: admin on ether2, TV on ether3, Trusted on ether4, phone on ether5, guest casting to AV).

### Tunnel test, 9 December 2026

With the router still at Westwick, `ether1` was patched into a Westwick port and given a temporary address (10.10.0.250, with routes only to Westwick's public address and the two public DNS servers), PPPoE off. The RB5009 had a temporary rule accepting WireGuard from that address on its public address. Both were removed afterwards and PPPoE switched back on. The tests ran from the router itself, using each VLAN's gateway address as the source, so they test Westwick's firewall, not Poppycott's.

| Test | Result |
| --- | --- |
| Endpoint and handshake | Pass. `westwick.gambles.cc` resolved through public DNS to 37.25.44.163; handshake within seconds |
| Tunnel MTU | Pass. 1432-byte packets with don't-fragment cross; 1433 does not |
| Poppycott Trusted to Westwick | Pass. Home Assistant (web), Plex (32400), the NAS, AdGuard, the PBX web interface, and `https://ha.gambles.cc` through the internal Caddy |
| Poppycott Trusted to other Westwick devices | Blocked, as designed (a Westwick PC, Westwick Management) |
| Poppycott Guest, IoT and Management to Westwick | Blocked, as designed |
| gambles.cc names | Pass. `ha.gambles.cc` resolves to 10.10.1.6 through Westwick's resolver; other names resolve publicly |
| Westwick to Poppycott | Pass. The RB5009 and a Westwick laptop ping Poppycott. SSH from the laptop's unreserved Wi-Fi address was refused, as designed: only `westwick-admin` may log in |

### Phone test, 9 December 2026

With the same temporary setup, the Yealink T41P on ether4 (own adapter, 10.11.50.11 reserved) registered to the PBX at 10.10.5.1 over the tunnel and made calls to Westwick and to a mobile through A&A.

| Finding | Fix |
| --- | --- |
| The router's PoE powered the phone but it did not start: the port gives passive 24 V and the T41P needs 802.3af | The phone runs from its own adapter (section 2) |
| The hAP's SIP helper was handling the phone's SIP | Turned off (section 15), as on the RB5009 |
| One-way audio: FreePBX did not count 10.11.0.0/16 as local, so it gave the phone Westwick's public address for audio | User added `10.0.0.0/8` to FreePBX's local networks and restarted Asterisk. Audio now goes to 10.10.5.1 through the tunnel |
| The phone's time was wrong: on the bench the router could not reach its NTP pool, and after syncing it flagged its time as unsynchronised for a while | Settles by itself once the router has internet. The hAP has no battery-backed clock, so after a power cut the phone's time is wrong for a few minutes |
| The phone's auto-provisioning asks for a gambles.cc name over HTTPS (the internal Caddy at 10.10.1.6), which VoIP may not reach, so it shows "Update skipped" | Left as it is (user's call): no provisioning is set up anywhere. If it is set up later, provision from the PBX directly with a narrow rule at each end |

With those fixed, a two-minute call to a mobile carried audio both ways on both legs (phone to PBX, PBX to A&A) at a steady 50 packets a second. A drop in the phone's outgoing audio after toggling the speaker was in the phone: its packets kept flowing. Try the handset alone, the 36.83.0.160 firmware, or a factory reset.

Not tested on the bench: PPPoE against EE, internet access from each VLAN (no WAN), admin login over the tunnel from a `westwick-admin` address, Wi-Fi with a client, the new port layout with devices on ether2 and ether5, CAKE and speed.

## Slow Wi-Fi, 11 December 2026

The morning after go-live, a laptop on Wi-Fi measured 15 to 30 Mbps download on the 60 Mbps line (70 the night before). Wired on ether2 it measured full speed, and after reconnecting to Wi-Fi it measured full speed again. The line, PPPoE and router are not the limit. Likely cause: the laptop had been on 2.4 GHz or a weak 5 GHz link before reconnecting. If it recurs, capture `/interface wifi registration-table print detail` on the router and `netsh wlan show interfaces` on the laptop while it is slow, before reconnecting.

## Plex from Poppycott, 13 December 2026

Films from Plex at Westwick (10.10.1.7) buffered and stopped with "your connection to the server was not fast enough" on the old Roku Streaming Stick. Found and fixed:

- **Plex counted Poppycott as remote.** Plex's LAN networks (Settings, Network) now hold `10.0.0.0/8`, so every site plays at local quality.
- **Wi-Fi loss to the Roku capped the stream at about 4 Mbps.** A capture on `wg0` showed the data arriving whole from the tunnel, but about 0.6% lost between the hAP and the stick. Over a 34 ms round trip that loss holds one TCP connection to 4 to 5 Mbps; at Westwick, 1 ms away, it would not show. The laptop on the same Wi-Fi drew 69 Mbps, so the stick's radio is the weak link.
- **The TV is now wired** to the ether2 switch. It would not join the Wi-Fi at all and never reached the router, probably because it cannot handle a network offering WPA2 and WPA3 together. Its Plex app needed Home streaming set to Maximum to stop transcoding to SD; it now direct plays. A high-bitrate film averaged about 17 Mbps with bursts to 65.

Not done: BBR on the Plex host would make streams to Wi-Fi clients away from Westwick less sensitive to loss (`net.ipv4.tcp_congestion_control=bbr`).
