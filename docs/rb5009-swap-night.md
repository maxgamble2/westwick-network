# RB5009 in service, 9 December 2026

The RB5009 replaced OPNsense as the Westwick router in the early hours of 9 December 2026 (Phase A). The cables were cross-plugged, not doubled up, so OPNsense is untouched and powered with nothing connected to it. WireGuard peers were left for the next day.

## What was done

1. Section 18 of `config/rb5009.rsc` run on the router: the `vlan10` address enabled, proxy ARP on `vlan10`, `dhcp-vlan10` enabled, `pppoe-trooli` enabled.
2. Trooli cable moved to RB5009 ether1. The 10G DAC runs from RB5009 `sfp-sfpplus1` to CRS354 `sfp-sfpplus2`.
3. DHCP on VLANs 40 to 80 stays disabled until each VLAN's first device moves. VLANs 10, 98 and 99 serve leases.

## Results

| Check | Result |
| --- | --- |
| PPPoE to Trooli | Up at the first attempt on the fixed address. Trooli grants the 1500-byte MTU and MRU (RFC 4638). |
| `wan-ip` list | Filled by the profile script when the session came up. |
| 1500-byte ping, don't fragment, to 1.1.1.1 | Passes, 4.6 ms. |
| Clients | 57 leases on `dhcp-vlan10` and 61 hosts on the bridge within 15 minutes. Devices kept their addresses. |
| DNS | Clients are handed AdGuard (10.10.1.1) as before. |
| LAN to internet | Ping and HTTPS pass from a wired laptop on VLAN 10. |
| Port forwards | The Caddy and Plex rules took connections from outside within minutes. |
| Log | No errors or warnings after power-up. |

## The 10G trunk passed no traffic at first

`sfp-sfpplus1` showed link at 10 Gbit with the DAC (`SFP-H10GB-CU1M`) but received no packets, and the switch end showed a link that had not settled at 10 Gbit. The LAN had no gateway for that time.

Tried on the router: auto-negotiation off at `10G-baseCR` (link, still nothing received), then `1G-baseX`, `2.5G-baseX` and `1G-baseT-full` (no link). After the port went back to auto-negotiation the trunk started to pass traffic and has carried the LAN since. The cause is not known. The router still sees no advertised speeds from the switch end.

If it happens again:

- Fix both ends: `/interface ethernet set sfp-sfpplus1 auto-negotiation=no speed=10G-baseCR` on the router and the same on CRS354 `sfp-sfpplus2`.
- Or try another DAC or another switch port.

### Temporary fallback port

RB5009 ether7 is set up as an untagged VLAN 10 port (bridge port with PVID 10, and VLAN 10 split into its own bridge VLAN entry with `untagged=ether7`). All its items carry a `TEMP` comment. A copper cable from ether7 to any ordinary CRS354 port restores the LAN at 1 Gbit if the trunk fails. RSTP on both bridges blocks one path if both are connected.

This is on the router only, not in `config/rb5009.rsc`. Remove it once the trunk has held:

```
/interface bridge port remove [find comment~"TEMP"]
/interface bridge vlan remove [find comment~"TEMP"]
/interface bridge vlan set [find where vlan-ids~"98"] vlan-ids=10,20,30,40,50,60,70,80,98
/interface ethernet set [find default-name=ether7] disabled=yes comment=Spare
```

## Still to do

- The rest of the Phase A tests in `docs/cutover-plan.md`: a speed test from a wired PC, websites through Caddy from inside and from mobile data, a call through the A&A trunk, Plex, Minecraft and Factorio from outside, Home Assistant, casting.
- `https://gambles.cc/` did not load from the LAN (it resolved to Caddy at 10.10.1.6 and the connection failed). That path does not cross the router. Check with a real hostname.
- WireGuard roaming peers for the phone and laptop.
- After the first day: `dhcp-vlan10` lease time to 1 hour, and check for dynamic leases in 10.10.10.2 to .99.
- Remove the ether7 fallback.

## Rollback

On the RB5009:

```
/ip address disable [find comment~"VLAN 10 interim"]
/interface vlan set vlan10 arp=enabled
/ip dhcp-server disable dhcp-vlan10
/interface pppoe-client disable pppoe-trooli
```

Then put OPNsense's cables back: the Trooli cable to its WAN port and its LAN link to CRS354 `sfp-sfpplus4`.
