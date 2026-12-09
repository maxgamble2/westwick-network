"""Build the Teapot-style network binder (index.html) from the schedule CSVs."""
import csv, json, os, html

HERE = os.path.dirname(os.path.abspath(__file__))
def rows(name):
    with open(os.path.join(HERE, "csv", name)) as f:
        r = list(csv.reader(f))
    return r[1:]

VL_DESC = {10: "Trusted", 20: "Services", 30: "DMZ", 40: "IoT", 50: "VoIP", 60: "Cameras",
           70: "AV and TVs", 80: "AoIP", 98: "Guest", 99: "Management"}
vlan_csv = {int(r[0]): r for r in rows("vlans.csv")}
def pool(v):
    p = vlan_csv[v][5]
    if p == "none":
        return "None"
    a, b = p.split("-")
    return f"{a} to {b}" + (" · no gateway" if v == 80 else "")
WIFI = {10: "Yes · name to confirm", 40: "Yes · name to confirm", 98: "Yes · name to confirm"}
vlans = [dict(id=v, d=VL_DESC[v], ww=vlan_csv[v][2], pc=vlan_csv[v][3], dh=pool(v), gw="None" if v == 80 else ".1", wifi=WIFI.get(v, "None"))
         for v in [10, 20, 30, 40, 50, 60, 70, 80, 98, 99]]

ASSIGN = {"Gateway": "Static", "Static": "Static", "Reservation": "Reservation", "DHCP (no gateway)": "Reservation"}
def seed(csvname):
    out = {}
    for r in rows(csvname):
        site, v, vname, ip, hostn, desc, loc, mac, assign, old, status, notes = r
        out.setdefault(int(v), []).append([int(ip.split(".")[3]), desc, loc, hostn, mac.upper(), old, "", ASSIGN[assign], notes])
    return out

WW_BLOCKS = {
    10: [[1, 10, "Network"], [11, 20, "Maxim's Room"], [21, 30, "Studio, Workshop, Lounge"], [31, 40, "Family devices"], [41, 50, "Guests' desktops"], [51, 99, "Unassigned"]],
    20: [[1, 10, "Core services"], [11, 20, "Hosts and applications"], [21, 99, "Unassigned"]],
    30: [[1, 10, "Internet-facing"], [11, 99, "Unassigned"]],
    40: [[1, 10, "Hubs and coordinators"], [11, 20, "Google Nest"], [21, 30, "General"], [31, 40, "Maxim's Room"], [41, 50, "Lounge"], [51, 60, "Studio and Workshop"], [61, 70, "Front Porch"], [71, 80, "South Porch"], [81, 90, "Kitchen"], [91, 99, "Printers"]],
    50: [[1, 10, "PBX and infrastructure"], [11, 99, "Handsets"]],
    60: [[1, 99, "Cameras"]],
    70: [[1, 10, "Processors and gateways"], [11, 30, "Matrix and touch panels"], [31, 99, "Sources and displays"]],
    80: [[1, 20, "Dante and AES67 devices"], [21, 30, "PC network cards (DVS / AES67)"], [31, 99, "Unassigned"]],
    98: [[1, 10, "Network"], [11, 99, "Unassigned"]],
    99: [[1, 10, "Network"], [11, 20, "Servers and power"], [21, 30, "Management applications"], [31, 99, "Unassigned"]],
}
PC_BLOCKS = {v: [[1, 10, "Network"], [11, 99, "Devices"]] for v in [10, 40, 50, 60, 70, 98, 99]}
sites = {
    "ww": dict(pre="10.10", vl=[10, 20, 30, 40, 50, 60, 70, 80, 98, 99], blocks=WW_BLOCKS, seed=seed("westwick.csv")),
    "pc": dict(pre="10.11", vl=[10, 40, 50, 60, 70, 98, 99], blocks=PC_BLOCKS, seed=seed("poppycott.csv")),
}
for s in sites.values():
    for v in s["vl"]:
        s["seed"].setdefault(v, [])

wans = [
    dict(w="Westwick · Trooli", sp="2 Gbps", f=[["Role", "All Westwick traffic; WireGuard hub"], ["Interface", "RB5009 ether1 (2.5GbE)"],
         ["Addressing", "PPPoE, static public IPv4"], ["WAN MAC", "D4:92:5E:9F:11:31, carried over from OPNsense"],
         ["Inbound", "Caddy, game servers, A&A SIP, WireGuard"]]),
    dict(w="Poppycott", sp="70 / 20 Mbps", f=[["Role", "All Poppycott traffic"], ["Interface", "hAP ax S ether1"],
         ["Addressing", "EE full fibre (BT network): untagged PPPoE, ONT on ether1"], ["Tunnel MTU", "1432 (1412 if the tunnel runs over IPv6)"], ["Inbound", "None; the tunnel is opened from Poppycott"]]),
]
links = [
    ["Site to site", "10.0.255.1 ↔ 10.0.255.2 /30", "Routed 10.0.0.0/8; no multicast", "Westwick listens on UDP 51820 at the static IP; Poppycott dials out"],
    ["Roaming", "10.10.250.0/24", "Your phone (.2) and laptop (.3)", "Trusted plus Management access"],
    ["Third site (future)", "10.12.0.0/16", "One new peer at Westwick", "A copy of the Poppycott configuration"],
]
devs = [
    ["Westwick", "Router", "MikroTik RB5009UG+S+IN", "10.10.99.1", "TARDIS"],
    ["Westwick", "Core switch", "MikroTik CRS354 (TARDIS switch)", "10.10.99.2", "TARDIS"],
    ["Westwick", "Studio switch", "UniFi US-8", "10.10.99.3", "Studio"],
    ["Westwick", "Maxim switch", "MikroTik CSS610-8P-2S+", "10.10.99.4", "Maxim's Room"],
    ["Westwick", "Access point", "UniFi U6 Pro", "10.10.99.5", "Lounge"],
    ["Westwick", "Attic switch, planned", "MikroTik CRS, model TBC", "10.10.99.6", "Attic"],
    ["Westwick", "Hypervisor", "Supermicro X11SDV-4C-TP8F, Proxmox, name TBC", "10.10.99.11 (IPMI .12)", "TARDIS"],
    ["Westwick", "Backup host", "BeepBoop (old Proxmox)", "10.10.99.13", "TARDIS"],
    ["Westwick", "UPS and PDU", "UPS network card, Dell PDU", "10.10.99.14 to .15", "TARDIS"],
    ["Westwick", "UniFi Network application", "VM or LXC", "10.10.99.21", "Proxmox"],
    ["Westwick", "PBX", "FreePBX", "10.10.50.2", "Proxmox"],
    ["Westwick", "Home Assistant", "VM, two interfaces", "10.10.20.5 and 10.10.40.5", "Proxmox"],
    ["Westwick", "Old router", "OPNsense, standby until cutover is proven", "Off the network", "TARDIS"],
    ["Poppycott", "Router and access point", "MikroTik hAP ax S", "10.11.99.1", "To confirm"],
    ["Poppycott", "Phone", "Registers to the Westwick PBX", "10.11.50.11", "To confirm"],
    ["Poppycott", "TV", "On Trusted", "10.11.10.11", "To confirm"],
]
ALL = "10, 20, 30, 40, 50, 60, 70, 80, 98, 99 tagged"
def P(k, n, name, v, on, dev, mode, vls, silk=""):
    return dict(k=k, n=n, name=name, v=v, on=on, dev=dev, mode=mode, vls=vls, silk=silk)
units = [
    dict(name="MikroTik RB5009UG+S+IN", sub="Westwick router · 10.10.99.1", groups=[
        [P("s", "SFP+", "sfp-sfpplus1", "T", 1, "CRS354 SFP+ over a 10G DAC", "Trunk", ALL)],
        [P("j", "1", "ether1", "W", 1, "Trooli ONT", "WAN", "Untagged PPPoE; interface MAC D4:92:5E:9F:11:31", "2.5G"),
         *[P("j", str(i), f"ether{i}", "", 0, "Spare, not in use", "Disabled", "None") for i in range(2, 5)],
         *[P("j", str(i), f"ether{i}", "10", 0, "Spare; also a fallback to any CRS354 port if the 10G trunk fails", "Access", "10 untagged") for i in range(5, 8)],
         P("j", "8", "ether8", "99", 0, "Break-glass management port", "Access", "99 untagged")]]),
    dict(name="MikroTik hAP ax S", sub="Poppycott router and access point · 10.11.99.1", groups=[
        [P("j", "1", "ether1", "W", 1, "Openreach ONT", "WAN", "EE PPPoE, untagged"),
         P("j", "2", "ether2", "10", 1, "Unmanaged switch: TV, streamers, Home Assistant", "Access", "10 untagged"),
         P("j", "3", "ether3", "99", 0, "Break-glass management port", "Access", "99 untagged"),
         P("j", "4", "ether4", "50", 1, "Phone (own power adapter)", "Access", "50 untagged"),
         P("j", "5", "ether5", "T", 0, "AP port, for the UniFi AC LR if needed", "Trunk", "99 untagged; 10 and 98 tagged; 24 V passive PoE")],
        [P("s", "SFP", "sfp1", "", 0, "Spare 2.5G SFP cage", "Disabled", "None")]]),
]
uplinks = [
    ["RB5009 sfp-sfpplus1", "CRS354 sfp-sfpplus2", "10G DAC", "All VLANs tagged"],
    ["CRS354 sfp-sfpplus3, and sfp-sfpplus4 once OPNsense is gone", "New Proxmox host LAN7 or LAN8", "10G SFP+", "20, 30, 40, 99 tagged"],
    ["CRS354 QSFP+ 1 (qsfpplus1-1 to -4, 802.3ad bond)", "BeepBoop", "4 x 10G LACP", "99 tagged; 20 while services move"],
    ["CRS354 sfp-sfpplus1", "CSS610 · Maxim's Room", "10G SFP+", "10, 40, 50, 70, 80, 98, 99 tagged"],
    ["CRS354 copper", "US-8 · Studio", "1G", "10, 40, 50, 70, 99 tagged; 80 until the AoIP cable is in"],
    ["CRS354", "U6 Pro · Lounge", "1G", "99 native; 10, 40, 98 tagged"],
    ["CRS354", "Lounge PC and Workshop PC home runs", "1G", "10 untagged; 80 on a second cable or tagged"],
    ["CRS354 (planned)", "Studio AoIP cable", "1G", "80 untagged only"],
    ["CRS354 (planned)", "Attic switch", "SFP+ if available", "As needed"],
]
fw = [
    ["Trusted, any site", "Services, any site", "Allow"],
    ["Trusted, any site", "PBX web interface", "Allow"],
    ["Trusted", "Printers (IoT address list)", "Allow"],
    ["Trusted", "Nvidia Shield (AV)", "Allow Cast: TCP 8008-8009, 8443; mDNS repeated between 10 and 70"],
    ["VoIP, Poppycott", "PBX 10.10.50.2", "SIP and the PBX's RTP range only"],
    ["Home Assistant (Services)", "Crestron RMC4 (AV)", "TCP 41794 (CIP)"],
    ["Home Assistant", "IoT", "No rule needed: second interface on VLAN 40"],
    ["Frigate (Services)", "Cameras", "RTSP TCP 554 and HTTP"],
    ["Plex (Services)", "HDHomeRun (AV)", "Allow"],
    ["Nvidia Shield (AV)", "Plex", "TCP 32400"],
    ["DMZ", "Published backends, CrowdSec", "Those ports only; nothing else on 10.0.0.0/8"],
    ["IoT", "Anything outside its VLAN", "Deny; internet where a device needs it"],
    ["Cameras", "Anywhere", "Deny, including the internet"],
    ["AoIP", "Anywhere", "No gateway and no forwarding"],
    ["Guest", "10.0.0.0/8", "Deny; internet only"],
    ["Admin devices and roaming WireGuard", "Management, any site", "Allow"],
    ["Monitoring (Services)", "Management", "API and SNMP polling"],
]
pub = rows("published.csv")
status = [[r[10], r[3], r[5] + (f" ({r[4]})" if r[4] and r[4] not in r[5] else ""), r[9], r[11]]
          for r in rows("westwick.csv") + rows("poppycott.csv") if not r[5].startswith("Gateway")]
cut = [
    "Survey: fill in the missing MACs and which device is on each CRS354 port.",
    "Done 9 December 2026. Phase A preparation: build the RB5009 on the bench, then connect its sfp-sfpplus1 to CRS354 sfp-sfpplus2 (trunk, VLAN 10 tagged with the rest) while OPNsense stays on sfp-sfpplus4. Keep its VLAN 10 addresses, DHCP and PPPoE disabled so the two routers never answer at once.",
    "Done 9 December 2026 (OPNsense unplugged, not reconfigured; Trooli grants the 1500-byte PPPoE MTU; the remaining Phase A tests and the ether7 fallback, kept permanently, are in docs/rb5009-swap-night.md). Phase A swap: disable OPNsense LAN and DHCP but leave it powered; set RB5009 ether1 MAC to D4:92:5E:9F:11:31 and move the WAN cable; enable PPPoE, 10.10.0.1/16 on VLAN 10 with proxy ARP, and DHCP with the 56 current reservations and 10-minute leases for the first day. Parsec, NoMachine and OpenVPN forwards are not carried over.",
    "Done 9 December 2026: the Poppycott peer and the roaming peers (phone and laptop) are in and tested from mobile data. Everything else should work exactly as before.",
    "Phase B, a group at a time, weeks apart if needed: Trusted devices change only their reservation (same VLAN, new address, /16 mask until Phase C). Other groups move port or SSID to their VLAN, take their new reservation, and the service address list follows them. Readdress devices with a static address on the device itself, and update the Crestron program for the new BLU-800, BLU-326DA and Extron addresses.",
    "Recreate the published services on the DMZ and check them from outside the house.",
    "Bring up Poppycott: VLANs on the hAP ax S, WireGuard to Westwick, phone registration to 10.10.50.2.",
    "Phase C: once nothing answers on the old ranges, swap VLAN 10 to 10.10.10.1/24 and remove 10.10.0.1/16, proxy ARP and the old leases; disconnect OPNsense from sfp-sfpplus4; move switch management to VLAN 99 only; export all three configurations to the repository and raise lease times.",
]
ret = rows("retired.csv")

NOTES = """
<h2>Design summary</h2>
<p>Each site has its own /16 with the VLAN ID as the third octet, and the same VLAN IDs at every site. A MikroTik RB5009 replaces OPNsense at Westwick and acts as the WireGuard hub; the hAP ax S at Poppycott is a spoke. The tunnel is routed, not bridged, so only traffic the firewall allows crosses it, and casting and other multicast discovery stay inside each house.</p>
<h2>VLANs</h2>
<ul><li>Gateway .1, reservations .2 to .99 in the blocks shown in the IP sheets, DHCP pool .101 to .200. Blocks always start on a 1.</li>
<li>Devices keep their old last octet where possible: 10.10.4.31 becomes 10.10.40.31. Anything that was at .1 moved, because .1 is now the gateway.</li>
<li>Management (99) holds the network gear, hypervisors, IPMI, UPS, PDU and the UniFi application. It is reachable from admin devices and the roaming WireGuard peers only.</li>
<li>The DMZ (30) holds the public Docker host (Caddy, Authentik, Shlink, Pelican Panel, Stalwart) and Pelican Wings. If either is compromised it reaches only the backends it proxies and CrowdSec.</li>
<li>Poppycott has VLANs 40 and 60 configured but empty, ready for IoT and cameras.</li></ul>
<h2>Routing and the site link</h2>
<ul><li>Westwick's static Trooli address needs no dynamic DNS for WireGuard, the A&amp;A trunk or public DNS records.</li>
<li>Poppycott routes 10.0.0.0/8 into the tunnel, so a third site needs one new peer at Westwick and no change at Poppycott.</li>
<li>Poppycott's 70 / 20 Mbps PPPoE line limits traffic between the houses, not the hAP ax S. Queue VLAN 50 first on its upload so calls stay clear while Plex or a copy fills the line.</li>
<li>Tunnel MTU 1432, with MSS clamping, because PPPoE leaves 1492 bytes.</li></ul>
<h2>DNS and ad blocking</h2>
<ul><li>Each site resolves internet names locally and forwards gambles.cc names across the tunnel, so Poppycott keeps working when the tunnel is down.</li>
<li>Public hostnames resolve to the internal Caddy addresses inside the house, which replaces OPNsense's NAT reflection.</li>
<li>Each router will resolve names itself, with RouterOS adlists for ad blocking, replacing AdGuard Home. Until step B2 the Westwick router forwards to AdGuard at 10.10.1.1.</li></ul>
<h2>Casting, Home Assistant and Music Assistant</h2>
<ul><li>The Nvidia Shield is the only cast target. The RB5009 repeats mDNS between VLANs 10 and 70 only.</li>
<li>Home Assistant has a second interface on IoT, so it discovers Shelly, ESPHome and Nest devices directly. Music Assistant shares it; set its published stream IP to the IoT address so the Nest speakers fetch audio on their own subnet.</li>
<li>The Westwick Hifi ESP32 moved from AV to IoT so it reaches Music Assistant on TCP 3483 without a rule.</li>
<li>Casting to the Samsung Frame needs SSDP across VLANs; it is on the to-do list.</li></ul>
<h2>AoIP</h2>
<ul><li>VLAN 80 carries Dante and AES67. The RB5009 hands out addresses with no gateway or DNS and forwards nothing from it. The CRS354 is the only IGMP querier.</li>
<li>The USB Dante interface on Studio PC and the RME Digiface Dante on MAXIM-JONNY are their own network devices. MAXIM-GEOFF, Lounge PC and Workshop PC run DVS and need a second network port on VLAN 80.</li>
<li>AES67 uses PTPv2 where Dante defaults to PTPv1, so a Dante device that exchanges audio with AES67 senders needs AES67 mode turned on. No new VLAN is needed.</li>
<li>The US-8's single 1G copper uplink is the weak point; an AoIP-only cable from the CRS354 to the studio removes it.</li></ul>
<h2>Public services and intrusion detection</h2>
<ul><li>CrowdSec reads Caddy and PBX logs; the Caddy bouncer and AppSec block in the request path, and cs-routeros-bouncer pushes bans to the RB5009's raw table.</li>
<li>Parsec, NoMachine and OpenVPN forwards are retired: remote access is WireGuard.</li>
<li>Suricata on a CRS354 mirror port is a later addition.</li></ul>
<h2>Open items</h2>
<ul><li>Name the new Proxmox host.</li><li>SSID names for Westwick and Poppycott.</li><li>Confirm where Plex runs (10.10.1.3 in the 2024 schedule, 10.10.1.7 in the port forward) and decide on its remote access.</li><li>Test whether Trooli allows port 25 before reviving Stalwart.</li><li>Replace the studio US-8 with a MikroTik CRS.</li><li>Later: IPv6, cloud relay, third site, AoIP secondary (VLAN 81), Suricata.</li></ul>
"""

D = dict(vlans=vlans, sites=sites, wans=wans, links=links, devs=devs, units=units, uplinks=uplinks,
         fw=fw, pub=pub, status=status, cut=cut, ret=ret)
import base64
logo = '<div class="logo"><img alt="Teapot Media" src="data:image/png;base64,' + base64.b64encode(open(os.path.join(HERE, "..", "site", "teapot-media-logo.png"), "rb").read()).decode() + '"></div>'
t = open(os.path.join(HERE, "binder_template.html")).read()
data = json.dumps(D, ensure_ascii=False).replace("</", "<\\/")
t = t.replace("@@LOGO@@", logo).replace("@@NOTES@@", NOTES).replace("@@DATA@@", data)
open(os.path.join(HERE, "..", "site", "index.html"), "w").write(t)
print("written", len(t))
