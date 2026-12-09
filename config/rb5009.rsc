# Westwick - MikroTik RB5009UG+S+IN - RouterOS v7 long-term (7.24.7 or later)
# DRAFT, UNTESTED. Review every section before applying.
# Explained section by section in docs/rb5009-config-explained.md (section numbers match).
# Cutover order and tests: docs/cutover-plan.md.
#
# This file builds the Phase A state: the RB5009 ready beside OPNsense, with VLAN 10,
# its DHCP server and PPPoE disabled. Section 18 is the swap; section 19 is Phase C.
# Items marked VERIFY are assumptions to check on the bench.
# Secrets (PPPoE login, WireGuard keys, user passwords) are never in this file: see password vault.
#
# How to apply:
#   1. Upgrade to the long-term channel: /system package update set channel=long-term,
#      install, then /system routerboard upgrade and reboot.
#   2. Reset to a blank config: /system reset-configuration no-defaults=yes skip-backup=yes
#   3. Connect a laptop to ether8 and log in with Winbox by MAC address.
#   4. Paste sections 1 to 15 in order. Import the generated leases (section 8).
#   5. Paste section 16. VLAN filtering comes on; the MAC session drops. Set the laptop to
#      10.10.99.10/24 on ether8 and reconnect to 10.10.99.1.
#   6. Paste section 17 (hardening), create your own admin user, then disable admin.

# ================================================================ 1. Identity, clock, IPv6, CPU
/system identity set name=westwick-router
/system clock set time-zone-name=Europe/London time-zone-autodetect=no
/ipv6 settings set disable-ipv6=yes
# CPU frequency stays on auto (decided 9 December 2026): it already reports 1400 MHz, and fixing
# it needs device-mode routerboard=yes, which stays locked. Only scheduler is unlocked.

# ================================================================ 2. Interfaces
# WAN MAC carried over from OPNsense so Trooli sees the same device.
# MTU 1508 on ether1 lets PPPoE carry full 1500-byte packets (RFC 4638, section 5).
/interface ethernet
set [find default-name=ether1] comment="WAN Trooli (PPPoE)" mac-address=D4:92:5E:9F:11:31 mtu=1508
set [find default-name=sfp-sfpplus1] comment="Trunk to CRS354 sfp-sfpplus2 (10G DAC)"
set [find default-name=ether8] comment="Admin port: VLAN 99 untagged"
set [find default-name=ether2] disabled=yes comment=Spare
set [find default-name=ether3] disabled=yes comment=Spare
set [find default-name=ether4] disabled=yes comment=Spare
set [find default-name=ether5] disabled=yes comment=Spare
set [find default-name=ether6] disabled=yes comment=Spare
# ether7: fallback if the 10G trunk fails. A copper cable to any ordinary CRS354 port carries
# VLAN 10 at 1 Gbit. Kept unplugged. Later, with the full CRS354 config, it can become a tagged
# backup trunk left plugged in, with RSTP choosing the 10G path.
set [find default-name=ether7] comment="Fallback: VLAN 10 untagged, to any CRS354 port if the 10G trunk fails (keep unplugged)"

/interface bridge add name=bridge vlan-filtering=no comment="vlan-filtering turned on in section 16"

/interface vlan
add interface=bridge name=vlan10 vlan-id=10 comment="Trusted (and the old flat network until Phase C)"
add interface=bridge name=vlan20 vlan-id=20 comment=Services
add interface=bridge name=vlan30 vlan-id=30 comment=DMZ
add interface=bridge name=vlan40 vlan-id=40 comment=IoT
add interface=bridge name=vlan50 vlan-id=50 comment=VoIP
add interface=bridge name=vlan60 vlan-id=60 comment=Cameras
add interface=bridge name=vlan70 vlan-id=70 comment="AV and TVs"
add interface=bridge name=vlan80 vlan-id=80 comment="AoIP: DHCP only, nothing routed"
add interface=bridge name=vlan98 vlan-id=98 comment=Guest
add interface=bridge name=vlan99 vlan-id=99 comment=Management

/interface list
add name=WAN
add name=LAN comment="Every routed VLAN (not AoIP)"
add name=MGMT comment="MAC Winbox and neighbour discovery"
/interface list member
add list=WAN interface=ether1
add list=LAN interface=vlan10
add list=LAN interface=vlan20
add list=LAN interface=vlan30
add list=LAN interface=vlan40
add list=LAN interface=vlan50
add list=LAN interface=vlan60
add list=LAN interface=vlan70
add list=LAN interface=vlan98
add list=LAN interface=vlan99
add list=MGMT interface=vlan99
add list=MGMT interface=vlan10 comment="Phase A and B: you manage from Trusted. Remove in Phase C"
# pppoe-trooli joins WAN in section 5.

# ================================================================ 3. Bridge ports and VLANs
/interface bridge port
add bridge=bridge interface=sfp-sfpplus1 frame-types=admit-only-vlan-tagged comment="Trunk to CRS354: all VLANs tagged"
add bridge=bridge interface=ether8 pvid=99 frame-types=admit-only-untagged-and-priority-tagged comment="Admin port: access 99"
add bridge=bridge interface=ether7 pvid=10 frame-types=admit-only-untagged-and-priority-tagged comment="Fallback: VLAN 10 access, unplugged"

/interface bridge vlan
add bridge=bridge vlan-ids=10 tagged=bridge,sfp-sfpplus1 untagged=ether7 comment="VLAN 10 on its own: untagged on the ether7 fallback"
add bridge=bridge vlan-ids=20,30,40,50,60,70,80,98 tagged=bridge,sfp-sfpplus1
add bridge=bridge vlan-ids=99 tagged=bridge,sfp-sfpplus1 untagged=ether8

# ================================================================ 4. Addresses
# VLAN 10 is one flat /16 until Phase C (docs/cutover-plan.md). Disabled until the swap.
/ip address
add address=10.10.0.1/16 interface=vlan10 disabled=yes comment="VLAN 10 interim /16: enabled at the swap (section 18)"
add address=10.10.20.1/24 interface=vlan20 comment=Services
add address=10.10.30.1/24 interface=vlan30 comment=DMZ
add address=10.10.40.1/24 interface=vlan40 comment=IoT
add address=10.10.50.1/24 interface=vlan50 comment=VoIP
add address=10.10.60.1/24 interface=vlan60 comment=Cameras
add address=10.10.70.1/24 interface=vlan70 comment="AV and TVs"
add address=10.10.80.1/24 interface=vlan80 comment="AoIP: DHCP server address only"
add address=10.10.98.1/24 interface=vlan98 comment=Guest
add address=10.10.99.1/24 interface=vlan99 comment=Management

# The interim network routes between devices on the same VLAN 10; redirects would confuse them.
/ip settings set send-redirects=no

# ================================================================ 5. PPPoE WAN
# Asks Trooli for a 1500-byte MTU and MRU (RFC 4638). If Trooli does not support it, the
# session comes up at 1492 instead; check with: /interface pppoe-client monitor pppoe-trooli
# Disabled until the swap. Set the login from the password vault:
#   /interface pppoe-client set pppoe-trooli user=... password=...
# Trooli assigns its fixed address through PPPoE. Each time the session comes up, the profile
# copies that address into the wan-ip list used by port forwards and NAT reflection.
/ppp profile add name=trooli on-up=":local a \$\"local-address\"; /ip firewall address-list remove [find list=wan-ip]; /ip firewall address-list add list=wan-ip address=\$a comment=\"Set by PPPoE (profile trooli)\""
/interface pppoe-client
add name=pppoe-trooli interface=ether1 profile=trooli max-mtu=1500 max-mru=1500 add-default-route=yes default-route-distance=1 use-peer-dns=no disabled=yes comment="Trooli FTTP, fixed IPv4 assigned by PPPoE"
/interface list member add list=WAN interface=pppoe-trooli

# ================================================================ 6. DNS and NTP
# The router forwards to AdGuard (svc-adguard). During Phase A and B, VLAN 10 clients are
# still handed 10.10.1.1 directly, as OPNsense does today.
# When AdGuard moves to 10.10.20.2 (step B2), change servers= here.
/ip dns set allow-remote-requests=yes servers=10.10.1.1
# Cast discovery between Trusted and AV only (RouterOS 7.16 and later).
/ip dns set mdns-repeat-ifaces=vlan10,vlan70

/system ntp client set enabled=yes
/system ntp client servers add address=uk.pool.ntp.org
/system ntp server set enabled=yes

# ================================================================ 7. Address lists
# Service lists hold the current address. Each Phase B step changes one entry and every
# rule follows. Old address first; the new address is in each comment.
/ip firewall address-list
add list=westwick address=10.10.0.0/16
add list=poppycott address=10.11.0.0/16
add list=roaming address=10.10.250.0/24 comment="Roaming WireGuard devices"
add list=admin address=10.10.3.1 comment="MAXIM-JONNY (B1: 10.10.10.11)"
add list=admin address=10.10.3.4 comment="MAXIM-XPS (B1: 10.10.10.14)"
add list=svc-adguard address=10.10.1.1 comment="B2: 10.10.20.2"
add list=svc-ha address=10.10.4.1 comment="B2: 10.10.20.5, add 10.10.40.5"
add list=svc-plex address=10.10.1.7 comment="B2: 10.10.20.4 (where Plex runs is to confirm)"
add list=svc-caddy-public address=10.10.1.6 comment="B3: 10.10.30.2"
add list=svc-wings address=10.10.1.8 comment="B3: 10.10.30.3"
add list=svc-printers address=10.10.2.1-10.10.2.3 comment="B4: 10.10.40.91-10.10.40.93"
add list=svc-pbx address=10.10.5.1 comment="B5: 10.10.50.2"
add list=svc-crestron address=10.10.7.3 comment="Crestron RMC4. B7: 10.10.70.3"
add list=svc-shield address=10.10.7.32 comment="Nvidia Shield. B7: 10.10.70.32"
add list=svc-hdhr address=10.10.7.33 comment="HDHomeRun. B7: 10.10.70.33"
add list=svc-monitor address=10.10.20.16 comment="Uptime Kuma, mktxp, Grafana (new)"
# svc-frigate: add Frigate's current address once known. B2: 10.10.20.7
add list=aa-sip address=81.187.30.110-81.187.30.119 comment="A&A SIP"
add list=aa-sip address=90.155.3.0/24 comment="A&A SIP"
add list=aa-sip address=90.155.103.0/24 comment="A&A SIP"
# wan-ip: the fixed Trooli address, for port forwards and NAT reflection. Filled in by the
# PPP profile in section 5 each time PPPoE connects.

# ================================================================ 8. DHCP
/ip pool
add name=pool-vlan10 ranges=10.10.10.101-10.10.10.200
add name=pool-vlan40 ranges=10.10.40.101-10.10.40.200
add name=pool-vlan50 ranges=10.10.50.101-10.10.50.200
add name=pool-vlan60 ranges=10.10.60.101-10.10.60.200
add name=pool-vlan70 ranges=10.10.70.101-10.10.70.200
add name=pool-vlan80 ranges=10.10.80.101-10.10.80.200
add name=pool-vlan98 ranges=10.10.98.101-10.10.98.200
add name=pool-vlan99 ranges=10.10.99.101-10.10.99.200

/ip dhcp-server
add name=dhcp-vlan10 interface=vlan10 address-pool=pool-vlan10 lease-time=10m disabled=yes comment="Enabled at the swap. 10m for the first day, then 1h through Phase B"
# VLANs 40 to 80 stay off until their first device moves (Phase B), so nothing already on
# those switch VLANs takes a lease by accident. Enable each in its step:
#   /ip dhcp-server enable dhcp-vlan40
add name=dhcp-vlan40 interface=vlan40 address-pool=pool-vlan40 lease-time=1d disabled=yes
add name=dhcp-vlan50 interface=vlan50 address-pool=pool-vlan50 lease-time=1d disabled=yes
add name=dhcp-vlan60 interface=vlan60 address-pool=pool-vlan60 lease-time=1d disabled=yes
add name=dhcp-vlan70 interface=vlan70 address-pool=pool-vlan70 lease-time=1d disabled=yes
add name=dhcp-vlan80 interface=vlan80 address-pool=pool-vlan80 lease-time=1d disabled=yes
add name=dhcp-vlan98 interface=vlan98 address-pool=pool-vlan98 lease-time=4h
add name=dhcp-vlan99 interface=vlan99 address-pool=pool-vlan99 lease-time=1d comment="Management: for setup and new gear; fixed devices stay at .2 to .99"

/ip dhcp-server network
add address=10.10.0.0/16 gateway=10.10.0.1 dns-server=10.10.1.1 ntp-server=10.10.0.1 domain=gambles.cc comment="VLAN 10 interim /16 (Phase C: 10.10.10.0/24)"
add address=10.10.40.0/24 gateway=10.10.40.1 dns-server=10.10.40.1 ntp-server=10.10.40.1 domain=gambles.cc comment=IoT
add address=10.10.50.0/24 gateway=10.10.50.1 dns-server=10.10.50.1 ntp-server=10.10.50.1 domain=gambles.cc comment=VoIP
add address=10.10.60.0/24 gateway=10.10.60.1 dns-server=10.10.60.1 ntp-server=10.10.60.1 domain=gambles.cc comment=Cameras
add address=10.10.70.0/24 gateway=10.10.70.1 dns-server=10.10.70.1 ntp-server=10.10.70.1 domain=gambles.cc comment="AV and TVs"
# A network with no ntp-server gets one picked by RouterOS, so say so either way.
add address=10.10.80.0/24 dns-none=yes ntp-none=yes comment="AoIP: no gateway, no DNS"
add address=10.10.98.0/24 gateway=10.10.98.1 dns-server=10.10.98.1 ntp-server=10.10.98.1 comment=Guest
add address=10.10.99.0/24 gateway=10.10.99.1 dns-server=10.10.99.1 ntp-server=10.10.99.1 domain=gambles.cc comment=Management

# Reservations are generated from the IP schedule by schedule/leases.py. Upload and import:
#   /import file-name=leases-legacy.rsc       (56 current reservations, on dhcp-vlan10)
#   /import file-name=leases-westwick.rsc     (46 new reservations on VLANs 40 to 80)
# Trusted moves (B1) use leases-trusted-moves.rsc, one line per device.

# ================================================================ 9. WireGuard
# One interface for the Poppycott tunnel and the roaming peers, on UDP 51820.
# MTU 1432 fits inside Poppycott's 1492-byte PPPoE.
/interface wireguard add name=wg0 listen-port=51820 mtu=1432 comment="Site-to-site and roaming"
/ip address
add address=10.0.255.1/30 interface=wg0 comment="Site-to-site"
add address=10.10.250.1/24 interface=wg0 comment="Roaming"
/ip route add dst-address=10.11.0.0/16 gateway=wg0 comment=Poppycott
# Peers: each device's public key (the private keys stay on the devices).
# Poppycott has no endpoint here: it has no fixed address, so it connects in and keeps the tunnel open.
/interface wireguard peers
add interface=wg0 name=poppycott public-key="b05LuTrcmjxw84wrOSHWIDh58Z4Uq2leVgtQG+onSng=" allowed-address=10.0.255.2/32,10.11.0.0/16 persistent-keepalive=25s comment="Poppycott router"
# Roaming peers: the router makes each device's keys (private-key=auto) and its client config.
# Show it as text or a QR code with: /interface wireguard peers show-client-config [find name=phone]
# (or Winbox: WireGuard, Peers, the peer, Show Client Config). The router keeps the device's
# private key, so an export with show-sensitive holds it. Split tunnel: only the two sites.
# The endpoint name resolves to the public address everywhere (an AdGuard rewrite overrides
# *.gambles.cc for it; copy it to /ip dns static at the DNS switch).
add interface=wg0 name=phone comment="Phone (Maxim's Pixel 10)" private-key=auto allowed-address=10.10.250.2/32 client-address=10.10.250.2/32 client-dns=10.10.250.1 client-endpoint=westwick.gambles.cc client-allowed-address=10.10.0.0/16,10.11.0.0/16 client-keepalive=25s
add interface=wg0 name=laptop comment="Laptop (MAXIM-PHOENIX)" private-key=auto allowed-address=10.10.250.3/32 client-address=10.10.250.3/32 client-dns=10.10.250.1 client-endpoint=westwick.gambles.cc client-allowed-address=10.10.0.0/16,10.11.0.0/16 client-keepalive=25s
# A new device: the next free address in 10.10.250.0/24; the roaming list already covers it.
# This router's public key: /interface wireguard print

# ================================================================ 10. Firewall raw
# Later: when CrowdSec is set up, cs-routeros-bouncer keeps an address list of bans; drop
# those before connection tracking. Check the list name the bouncer uses, then:
#   /ip firewall raw add chain=prerouting action=drop in-interface-list=WAN src-address-list=crowdsec comment="CrowdSec bans"

# ================================================================ 11. Firewall input (traffic to the router)
/ip firewall filter
add chain=input action=accept connection-state=established,related,untracked comment="Input: established"
add chain=input action=drop connection-state=invalid
add chain=input action=accept protocol=icmp
add chain=input action=accept in-interface-list=LAN dst-address-list=wan-ip protocol=udp dst-port=51820 comment="WireGuard from inside (roaming devices at home)"
add chain=input action=accept in-interface-list=WAN protocol=udp dst-port=51820 comment="WireGuard"
add chain=input action=accept in-interface=vlan80 protocol=udp dst-port=67 comment="AoIP: DHCP only"
add chain=input action=drop in-interface=vlan80
add chain=input action=accept in-interface-list=LAN protocol=udp dst-port=53,67,123 comment="DNS, DHCP, NTP"
add chain=input action=accept in-interface-list=LAN protocol=tcp dst-port=53
add chain=input action=accept in-interface=wg0 protocol=udp dst-port=53
add chain=input action=accept in-interface=wg0 protocol=tcp dst-port=53
# The mDNS repeater (section 6) only sees packets the input chain lets in.
add chain=input action=accept in-interface=vlan10 protocol=udp dst-address=224.0.0.251 dst-port=5353 comment="mDNS repeater: Trusted and AV"
add chain=input action=accept in-interface=vlan70 protocol=udp dst-address=224.0.0.251 dst-port=5353
add chain=input action=accept in-interface=vlan99 protocol=tcp dst-port=22,8291 comment="Management: SSH, Winbox"
add chain=input action=accept src-address-list=roaming protocol=tcp dst-port=22,8291
add chain=input action=accept in-interface=vlan10 protocol=tcp dst-port=22,8291 comment="Phase A and B only: remove in Phase C"
add chain=input action=accept src-address-list=svc-monitor protocol=tcp dst-port=8729 comment="mktxp (read-only API user)"
# Later, for CrowdSec: allow its host to api-ssl (TCP 8729).
add chain=input action=drop comment="Input: drop the rest"

# ================================================================ 12. Firewall forward (traffic through the router)
/ip firewall filter
add chain=forward action=fasttrack-connection connection-state=established,related comment="Forward: FastTrack"
add chain=forward action=accept connection-state=established,related,untracked
add chain=forward action=drop connection-state=invalid
add chain=forward action=drop in-interface=vlan80 comment="AoIP: nothing in or out"
add chain=forward action=drop out-interface=vlan80
add chain=forward action=accept connection-nat-state=dstnat comment="Port forwards, including NAT reflection"

# 12a. Interim (Phase A and B). Remove all of 12a in Phase C.
add chain=forward action=accept in-interface=vlan10 comment="INTERIM: old network and Trusted reach everything, as today"
add chain=forward action=accept src-address-list=svc-ha out-interface=vlan10 comment="INTERIM: Home Assistant to unmoved devices"
add chain=forward action=accept src-address-list=svc-plex out-interface=vlan10 comment="INTERIM: Plex to the unmoved HDHomeRun"
add chain=forward action=accept in-interface=vlan99 out-interface=vlan10 comment="INTERIM: UniFi app to the AP and US-8 until B10"

# 12b. Trusted (shadowed by 12a until Phase C)
add chain=forward action=accept in-interface=vlan10 out-interface-list=WAN comment="Trusted: internet"
add chain=forward action=accept in-interface=vlan10 out-interface=vlan20 comment="Trusted: Services"
add chain=forward action=accept in-interface=vlan10 dst-address-list=svc-pbx protocol=tcp dst-port=80,443 comment="Trusted: PBX web"
add chain=forward action=accept in-interface=vlan10 dst-address-list=svc-printers comment="Trusted: printers"
add chain=forward action=accept in-interface=vlan10 dst-address-list=svc-shield protocol=tcp dst-port=8008,8009,8443 comment="Trusted: cast to the Shield"
add chain=forward action=accept src-address-list=admin out-interface=vlan99 comment="Admin devices: Management"
add chain=forward action=accept src-address-list=admin dst-address=10.11.99.0/24 comment="Admin devices: Poppycott Management"

# 12c. Roaming WireGuard: as Trusted plus Management, both sites
add chain=forward action=accept src-address-list=roaming out-interface-list=WAN comment="Roaming: internet"
add chain=forward action=accept src-address-list=roaming out-interface=vlan10
add chain=forward action=accept src-address-list=roaming out-interface=vlan20
add chain=forward action=accept src-address-list=roaming out-interface=vlan99
add chain=forward action=accept src-address-list=roaming dst-address-list=svc-pbx protocol=tcp dst-port=80,443
add chain=forward action=accept src-address-list=roaming dst-address=10.11.0.0/16 comment="Roaming: Poppycott"

# 12d. Poppycott over the tunnel
add chain=forward action=accept in-interface=wg0 src-address=10.11.10.0/24 out-interface=vlan20 comment="Poppycott Trusted: Services"
add chain=forward action=accept in-interface=wg0 src-address=10.11.10.0/24 dst-address-list=svc-ha
add chain=forward action=accept in-interface=wg0 src-address=10.11.10.0/24 dst-address-list=svc-plex protocol=tcp dst-port=32400
add chain=forward action=accept in-interface=wg0 src-address=10.11.10.0/24 dst-address-list=svc-pbx protocol=tcp dst-port=80,443
add chain=forward action=accept in-interface=wg0 src-address=10.11.50.0/24 dst-address-list=svc-pbx protocol=udp dst-port=5060,10000-20000 comment="Poppycott VoIP: SIP (5060) and RTP"
add chain=forward action=accept src-address-list=svc-monitor dst-address=10.11.99.0/24 comment="Monitoring: Poppycott Management"
add chain=forward action=accept in-interface=wg0 src-address=10.0.255.2 dst-address-list=svc-adguard protocol=udp dst-port=53 comment="Poppycott router: gambles.cc lookups"
add chain=forward action=accept in-interface=wg0 src-address=10.0.255.2 dst-address-list=svc-adguard protocol=tcp dst-port=53
add chain=forward action=accept in-interface=wg0 src-address=10.11.10.0/24 dst-address=10.10.1.0/24 comment="INTERIM: Poppycott Trusted to Services still in 10.10.1.x until B2"
add chain=forward action=accept src-address-list=svc-pbx dst-address=10.11.50.0/24 out-interface=wg0 comment="PBX: Poppycott phone (incoming calls)"

# 12e. Services
add chain=forward action=accept in-interface=vlan20 out-interface-list=WAN comment="Services: internet"
add chain=forward action=accept src-address-list=svc-ha dst-address-list=svc-crestron protocol=tcp dst-port=41794 comment="Home Assistant: Crestron CIP"
add chain=forward action=accept src-address-list=svc-plex dst-address-list=svc-hdhr comment="Plex: HDHomeRun"
add chain=forward action=accept in-interface=vlan20 out-interface=vlan60 protocol=tcp dst-port=80,554 comment="Frigate: cameras (narrow to svc-frigate once known)"
add chain=forward action=accept src-address-list=svc-monitor out-interface=vlan99 comment="Monitoring: Management"

# 12f. DMZ: internet only. Add each published backend it needs, by port, as it moves (B3).
add chain=forward action=accept in-interface=vlan30 out-interface-list=WAN comment="DMZ: internet"

# 12g. IoT
add chain=forward action=accept in-interface=vlan40 out-interface-list=WAN comment="IoT: internet (narrow per device later)"
add chain=forward action=accept in-interface=vlan40 dst-address-list=svc-ha protocol=tcp dst-port=1883,3483,8097 comment="IoT: MQTT, Slimproto, Music Assistant stream"
add chain=forward action=accept in-interface=vlan40 dst-address-list=svc-ha protocol=udp dst-port=3483
# The wall dashboards load Home Assistant through Caddy; allow IoT to the internal Caddy once
# it exists (B2). Until then, step B4 turns on the IoT drop log below to see what is missing.

# 12h. VoIP
add chain=forward action=accept in-interface=vlan50 out-interface-list=WAN comment="VoIP: internet"
add chain=forward action=accept in-interface=vlan50 dst-address-list=svc-pbx comment="VoIP: PBX"

# 12i. AV
add chain=forward action=accept in-interface=vlan70 out-interface-list=WAN comment="AV: internet"
add chain=forward action=accept in-interface=vlan70 dst-address-list=svc-plex protocol=tcp dst-port=32400 comment="AV: Plex"

# 12j. Guest and Management
add chain=forward action=accept in-interface=vlan98 out-interface-list=WAN comment="Guest: internet only"
add chain=forward action=accept in-interface=vlan99 out-interface-list=WAN comment="Management: internet (updates)"

# Cameras (60) have no rule: no internet and nothing else.
add chain=forward action=log log-prefix="IOT-DROP" in-interface=vlan40 disabled=yes comment="Enable during step B4 to see what IoT devices still need"
add chain=forward action=drop comment="Forward: drop the rest"

# ================================================================ 13. NAT
# NAT reflection: connections from inside to the WAN address are marked, then masqueraded so
# replies come back through the router. (connection-nat-state is not a NAT-table matcher.)
/ip firewall mangle
add chain=prerouting action=mark-connection new-connection-mark=reflect connection-state=new in-interface-list=!WAN dst-address-list=wan-ip passthrough=yes comment="NAT reflection: mark inside connections to the WAN address"
/ip firewall nat
add chain=srcnat action=masquerade out-interface-list=WAN comment="Internet"
add chain=srcnat action=masquerade connection-mark=reflect comment="NAT reflection: until split DNS"
add chain=dstnat action=dst-nat dst-address-list=wan-ip protocol=tcp dst-port=80,443 to-addresses=10.10.1.6 comment="Caddy (svc-caddy-public). B3: 10.10.30.2"
add chain=dstnat action=dst-nat dst-address-list=wan-ip protocol=tcp dst-port=25565-25575 to-addresses=10.10.1.8 comment="Minecraft (svc-wings). B3: 10.10.30.3"
add chain=dstnat action=dst-nat dst-address-list=wan-ip protocol=udp dst-port=25565-25575 to-addresses=10.10.1.8 comment="Minecraft (svc-wings). B3: 10.10.30.3"
add chain=dstnat action=dst-nat dst-address-list=wan-ip protocol=udp dst-port=34197-34207 to-addresses=10.10.1.8 comment="Factorio (svc-wings). B3: 10.10.30.3"
add chain=dstnat action=dst-nat in-interface-list=WAN src-address-list=aa-sip protocol=udp dst-port=5000-5099,10000-20000 to-addresses=10.10.5.1 comment="A&A SIP and RTP (svc-pbx). B5: 10.10.50.2"
add chain=dstnat action=dst-nat dst-address-list=wan-ip protocol=tcp dst-port=32400 to-addresses=10.10.1.7 comment="Plex (svc-plex). B2: 10.10.20.4"

# ================================================================ 14. MSS clamping
# Keeps TCP segments inside the PPPoE and WireGuard MTUs, so nothing depends on ICMP getting back.
/ip firewall mangle
add chain=forward action=change-mss new-mss=clamp-to-pmtu protocol=tcp tcp-flags=syn out-interface=pppoe-trooli passthrough=yes comment="MSS: PPPoE"
add chain=forward action=change-mss new-mss=clamp-to-pmtu protocol=tcp tcp-flags=syn out-interface=wg0 passthrough=yes comment="MSS: WireGuard"
add chain=forward action=change-mss new-mss=clamp-to-pmtu protocol=tcp tcp-flags=syn in-interface=wg0 passthrough=yes

# ================================================================ 15. Bridge settings
# No firewall on bridged traffic: the bridge only carries VLANs to the router.
/interface bridge settings set use-ip-firewall=no use-ip-firewall-for-vlan=no

# ================================================================ 16. Turn on VLAN filtering
# The MAC Winbox session drops here. Reconnect on ether8 at 10.10.99.1.
/interface bridge set bridge vlan-filtering=yes frame-types=admit-only-vlan-tagged

# ================================================================ 17. Hardening
/ip service
set telnet disabled=yes
set ftp disabled=yes
set www disabled=yes
set www-ssl disabled=yes
set api disabled=yes
set ssh available-from=10.10.99.0/24,10.10.250.0/24,10.10.0.0/16
set winbox available-from=10.10.99.0/24,10.10.250.0/24,10.10.0.0/16
# api-ssl needs a certificate before mktxp or the CrowdSec bouncer can use it:
#   /certificate add name=api-ssl common-name=westwick-router key-size=2048 days-valid=3650
#   /certificate sign api-ssl
#   /ip service set api-ssl certificate=api-ssl available-from=10.10.20.0/24,10.10.0.0/16
set api-ssl disabled=yes
# reverse-proxy (TCP 443) is new in 7.24 and on by default.
set reverse-proxy disabled=yes
/ip ssh set strong-crypto=yes
/tool mac-server set allowed-interface-list=MGMT
/tool mac-server mac-winbox set allowed-interface-list=MGMT
/ip neighbor discovery-settings set discover-interface-list=MGMT
/tool bandwidth-server set enabled=no
/ip proxy set enabled=no
/ip socks set enabled=no
# The SIP helper rewrites SIP packets through NAT. OPNsense has none, and the PBX handles NAT itself.
/ip firewall service-port set sip disabled=yes
/ip upnp set enabled=no
# ddns-enabled takes auto or yes; auto stays off while back-to-home is disabled.
/ip cloud set ddns-enabled=auto update-time=no
# Users (passwords: see password vault):
#   /user add name=<you> group=full
#   /user group add name=mktxp policy=api,read,!write,!policy,!sensitive
#   /user add name=mktxp group=mktxp
#   /user disable admin

# ================================================================ 18. Phase A swap (run in the window)
# Order and tests: docs/cutover-plan.md, Phase A. OPNsense LAN and DHCP off first.
#   /ip address enable [find comment~"VLAN 10 interim"]
#   /interface vlan set vlan10 arp=proxy-arp
#   /ip dhcp-server enable dhcp-vlan10
#   /interface pppoe-client enable pppoe-trooli
#   /interface pppoe-client monitor pppoe-trooli once
#       (mtu and mru 1500 if Trooli supports RFC 4638; 1492 if not, which still works)
#   /ip firewall address-list print where list=wan-ip
#       (the PPPoE profile has filled in Trooli's address)
#   /ping 1.1.1.1 size=1500 do-not-fragment
#       (succeeds at 1500 only when the session is at 1500)
# After the first day: /ip dhcp-server set dhcp-vlan10 lease-time=1h

# ================================================================ 19. Phase C (old network removed)
# Run in one session once every device has moved (docs/cutover-plan.md, Phase C).
#   /ip address add address=10.10.10.1/24 interface=vlan10 comment=Trusted
#   (find by comment: [find address=10.10.0.0/16] matches nothing on 7.24.7)
#   /ip dhcp-server network set [find comment~"VLAN 10 interim"] address=10.10.10.0/24 gateway=10.10.10.1 dns-server=10.10.10.1 ntp-server=10.10.10.1 comment=Trusted
#   /ip address remove [find comment~"VLAN 10 interim"]
#   /interface vlan set vlan10 arp=enabled
#   /ip dhcp-server lease remove [find comment~" -> "]
#   /ip firewall filter remove [find comment~"^INTERIM"]
#   /ip firewall filter remove [find comment~"Phase A and B only"]
#   /interface list member remove [find list=MGMT interface=vlan10]
#   /ip service set ssh,winbox available-from=10.10.99.0/24,10.10.250.0/24
#   /ip dhcp-server set dhcp-vlan10 lease-time=1d
