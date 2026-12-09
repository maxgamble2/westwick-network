# Design history

1. Two sites on a cohesive plan: one /16 per site, VLAN ID as the third octet, same VLAN IDs everywhere, 10.12.0.0/16 kept for a third site.
2. Routed WireGuard chosen over a bridged link so only permitted traffic and no multicast crosses between houses.
3. OPNsense to be replaced for usability; RouterOS chosen to match the CRS354. CHR on the Supermicro considered and rejected for Westwick because a host failure would take down the router and remote access with it. RB5009 chosen for 2 Gbps PPPoE.
4. PPPoE on RouterOS is single-core, so a future 10G line on PPPoE would need CHR on dedicated x86; Trooli has no 10G tier.
5. Intrusion detection without OPNsense: CrowdSec with Caddy AppSec and a RouterOS bouncer; Suricata on a mirror port later.
6. Caddy split into a public instance in a new DMZ (VLAN 30) and an internal one in Services.
7. 5G backup, cloud relay and third site considered, then dropped for now.
8. Dante VLAN renamed AoIP and moved to 80 to cover AES67.
9. Poppycott router confirmed as hAP ax S on 70/20 PPPoE; judged sufficient.
10. IPv6 deferred and disabled.
11. 2024 IP schedule and OPNsense backup merged into the new schedule; Chromecast Audios, Google TV dongle, openHAB, Zestwick, Parsec/NoMachine/OpenVPN forwards retired.
12. Casting limited to the Nvidia Shield; mDNS repeated between VLANs 10 and 70 only.
13. Documentation rebuilt in the Clovelly binder style; repository created on the Clovelly pattern.
14. iVentoy confirmed gone; PXE boot options not carried to the RB5009.
15. Parsec and NoMachine forwards dropped at the router swap rather than kept through the interim; WireGuard roaming goes live in Phase A.
16. UniFi export read: Westwick keeps its three SSID names, mapped to Trusted, Guest and IoT. ATIOS and EMS ESP found on 10.10.4.3 and .4, the addresses OPNsense reserves for the Hue and Hive hubs. The user does the Crestron programming.
17. Hue and Hive hubs retired, so ATIOS and EMS ESP return to 10.10.40.3 and .4.
18. CRS354 export showed the flat network already runs as switch VLAN 10, so Trusted grows out of it instead of a separate legacy interface. The RB5009 connects on sfp-sfpplus2, which is unused today.
19. Interim VLAN 10 kept as one flat /16 instead of /16 plus /24, to avoid asymmetric routing between old and Trusted devices. Cutover plan written (`docs/cutover-plan.md`).
20. RB5009 config drafted for the Phase A state. RouterOS long-term 7.24.7 chosen; PPPoE asks for a 1500-byte MTU (RFC 4638) with 1492 as the fallback.
21. PBX SIP confirmed as UDP 5060. IoT to Home Assistant narrowed to MQTT and Music Assistant (the rest goes through Caddy), with a log rule for step B4. CrowdSec deferred. CRS354 Phase A change limited to the RB5009 trunk.
22. CRS354 sfp-sfpplus2 configured as the RB5009 trunk (9 December 2026), the first live change.
23. Poppycott hAP ax S config drafted: EE over Openreach FTTP (PPPoE on VLAN 101, 1500-byte MTU requested), two SSIDs, DFS skipped on 5 GHz, CAKE on the upload with calls first inside the tunnel. Westwick gained a rule so the Poppycott router can resolve gambles.cc over the tunnel.
24. Trooli fixed address confirmed as assigned over PPPoE; the RB5009 fills `wan-ip` from the session (PPP profile on-up) instead of by hand.
25. RB5009 bench-built by the laptop session (7.24.7, Phase A state). Fixes from the router: NAT reflection by connection mark, `available-from` for services, `ddns-enabled=auto`, reverse proxy disabled, CPU frequency left on auto. Identity renamed `westwick-router`; Management gets DHCP at both sites. Export reviewed: leases and rules match the design.
26. DNS: the RouterOS built-in resolver with adlists chosen to replace AdGuard, eventually (planned for step B2).
27. RB5009 bench audit (`docs/rb5009-bench-test.md`). Fixed: the mDNS repeater needed input rules, AoIP and Guest were handed an NTP server RouterOS chose, the SIP helper was on, and the Phase C DHCP command matched nothing.
28. RB5009 put in service (Phase A, 9 December 2026) with the cables cross-plugged and OPNsense left untouched (`docs/rb5009-swap-night.md`). Trooli grants the 1500-byte PPPoE MTU. The 10G DAC trunk passed no traffic at first and came good after auto-negotiation was toggled; cause unknown, so ether7 is a temporary 1 Gbit fallback. DHCP on VLANs 40 to 80 stays disabled until each VLAN's first device moves.
29. Poppycott hAP ax S: old config read, backed up outside the repo, router reset and upgraded to 7.24.7. Its speed drops trace to 63/18 shaping through 10-packet queues, DFS channels on 5 GHz and fast roaming with one AP. WAN kept as it ran: EE full fibre on BT's network, untagged PPPoE with EE's generic login (EE's own instructions agree), not VLAN 101. The phone stays on ether5 for PoE, so the admin port moves to ether2. On this unit wifi1 is 2.4 GHz. Identity `poppycott-router`.
30. Poppycott hAP ax S built from `config/pc-hap.rsc` and bench-tested. Added: guests can cast to the TV (mDNS repeated to Guest, Guest may reach AV), the tunnel dials `westwick.gambles.cc` (always resolved by public DNS), Guest gets public DNS, the PBX may open connections to the phone, and the laptop's Ethernet and Wi-Fi addresses can manage it from Westwick.
31. Westwick's peer for Poppycott added on the RB5009, with two forward rules: an interim one letting Poppycott Trusted reach Services still at 10.10.1.x, and one letting the PBX reach the Poppycott phone after step B5. The tunnel was tested with Poppycott patched into the Westwick LAN: handshake, MTU 1432, Poppycott Trusted to Home Assistant, Plex, the NAS, the PBX and Caddy, gambles.cc lookups, and the blocks all as designed.
32. Poppycott simplified (user's call, 9 December 2026): the router's PoE out is passive 24 V and cannot power the Yealink T41P (802.3af), so the phone uses its own adapter on ether4. Everything at home goes on Trusted, through an unmanaged switch on ether2; guest casting is dropped. ether3 is the Management port, and ether5 an AP port (Management untagged, Trusted and Guest tagged, PoE on) for the UniFi AC LR already at Poppycott, kept in reserve in case the hAP's Wi-Fi does not cover the house from its cupboard. VLANs 40, 60 and 70 stay configured with no ports, for a larger router or a managed switch later.
33. Poppycott phone tested over the bench tunnel (9 December 2026): reserved at 10.11.50.11; the hAP's SIP helper turned off; one-way audio fixed by adding 10.0.0.0/8 to FreePBX's local networks; calls to a mobile through A&A carried audio both ways. The phone's own audio dropping after a speaker toggle was traced to the phone, not the network.
