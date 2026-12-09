# Poppycott - MikroTik hAP ax S (E62iUGS-2axD5axT) - RouterOS v7 long-term (7.24.7 or later)
# DRAFT, UNTESTED. Review every section before applying.
# Explained section by section in docs/pc-hap-config-explained.md (section numbers match).
#
# WAN: EE over Openreach FTTP. The ONT plugs into ether1; PPPoE runs on VLAN 101.
# Items marked VERIFY are assumptions to check on the bench.
# Secrets (PPPoE login, Wi-Fi passphrases, WireGuard keys, user passwords) are never in this
# file: see password vault.
#
# How to apply:
#   1. Upgrade to the long-term channel, then /system routerboard upgrade and reboot.
#   2. Export the old config first and keep it (not in git if it holds secrets).
#   3. Reset to a blank config: /system reset-configuration no-defaults=yes skip-backup=yes
#   4. Connect a laptop to ether5 and log in with Winbox by MAC address.
#   5. Paste sections 1 to 13 in order.
#   6. Paste section 14. VLAN filtering comes on; the MAC session drops. Set the laptop to
#      10.11.99.10/24 on ether5 and reconnect to 10.11.99.1.
#   7. Paste section 15 (hardening), create your own admin user, then disable admin.
#   8. Set the secrets from the vault (section 16), plug the ONT into ether1, then run the
#      tests in docs/pc-hap-config-explained.md.

# ================================================================ 1. Identity, clock, IPv6
/system identity set name=pc-hap
/system clock set time-zone-name=Europe/London time-zone-autodetect=no
/ipv6 settings set disable-ipv6=yes

# ================================================================ 2. Interfaces
# MTU 1508 on ether1 and VLAN 101 lets PPPoE carry full 1500-byte packets (RFC 4638, section 5).
/interface ethernet
set [find default-name=ether1] comment="WAN: Openreach ONT" mtu=1508
set [find default-name=ether2] comment="Phone, wired (VLAN 50)"
set [find default-name=ether3] comment="TV, once wired (VLAN 70)"
set [find default-name=ether4] comment="Trusted (VLAN 10)"
set [find default-name=ether5] comment="Admin port: VLAN 99 untagged"
set [find default-name=sfp1] disabled=yes comment=Spare
/interface ethernet poe set ether5 poe-out=off

/interface vlan add interface=ether1 name=vlan101-ee vlan-id=101 mtu=1508 comment="Openreach PPPoE VLAN"

/interface bridge add name=bridge vlan-filtering=no comment="vlan-filtering turned on in section 14"

/interface vlan
add interface=bridge name=vlan10 vlan-id=10 comment=Trusted
add interface=bridge name=vlan40 vlan-id=40 comment="IoT (empty for now)"
add interface=bridge name=vlan50 vlan-id=50 comment=VoIP
add interface=bridge name=vlan60 vlan-id=60 comment="Cameras (empty for now)"
add interface=bridge name=vlan70 vlan-id=70 comment="AV and TVs"
add interface=bridge name=vlan98 vlan-id=98 comment=Guest
add interface=bridge name=vlan99 vlan-id=99 comment=Management

/interface list
add name=WAN
add name=LAN
add name=MGMT comment="MAC Winbox and neighbour discovery"
/interface list member
add list=LAN interface=vlan10
add list=LAN interface=vlan40
add list=LAN interface=vlan50
add list=LAN interface=vlan60
add list=LAN interface=vlan70
add list=LAN interface=vlan98
add list=LAN interface=vlan99
add list=MGMT interface=vlan99
# pppoe-ee joins WAN in section 5.

# ================================================================ 3. Wi-Fi
# Two SSIDs on both radios: Poppycott (Trusted) and Poppycott - Guest (client isolation).
# The TV joins Poppycott until it is wired to ether3. IoT SSID added when needed.
# DFS channels skipped: a radar detection forces a channel change and a gap in service.
# VERIFY which radio is 5 GHz: /interface wifi radio print (expected wifi1 = 5 GHz).
/interface wifi security
add name=sec-trusted authentication-types=wpa2-psk,wpa3-psk
add name=sec-guest authentication-types=wpa2-psk,wpa3-psk
/interface wifi configuration
add name=cfg-trusted ssid="Poppycott" country="United Kingdom" security=sec-trusted
add name=cfg-guest ssid="Poppycott - Guest" country="United Kingdom" security=sec-guest datapath.client-isolation=yes
/interface wifi
set [find default-name=wifi1] configuration=cfg-trusted channel.band=5ghz-ax channel.width=20/40/80mhz channel.skip-dfs-channels=all disabled=no comment="5 GHz"
set [find default-name=wifi2] configuration=cfg-trusted channel.band=2ghz-ax channel.width=20mhz disabled=no comment="2.4 GHz"
add name=wifi1-guest master-interface=wifi1 configuration=cfg-guest disabled=no
add name=wifi2-guest master-interface=wifi2 configuration=cfg-guest disabled=no

# ================================================================ 4. Bridge ports and VLANs
/interface bridge port
add bridge=bridge interface=ether2 pvid=50 frame-types=admit-only-untagged-and-priority-tagged comment="Phone"
add bridge=bridge interface=ether3 pvid=70 frame-types=admit-only-untagged-and-priority-tagged comment="TV, once wired"
add bridge=bridge interface=ether4 pvid=10 frame-types=admit-only-untagged-and-priority-tagged comment="Trusted"
add bridge=bridge interface=ether5 pvid=99 frame-types=admit-only-untagged-and-priority-tagged comment="Admin port"
add bridge=bridge interface=wifi1 pvid=10 comment="Poppycott 5 GHz"
add bridge=bridge interface=wifi2 pvid=10 comment="Poppycott 2.4 GHz"
add bridge=bridge interface=wifi1-guest pvid=98 comment="Guest 5 GHz"
add bridge=bridge interface=wifi2-guest pvid=98 comment="Guest 2.4 GHz"

/interface bridge vlan
add bridge=bridge vlan-ids=10 tagged=bridge untagged=ether4,wifi1,wifi2
add bridge=bridge vlan-ids=40 tagged=bridge
add bridge=bridge vlan-ids=50 tagged=bridge untagged=ether2
add bridge=bridge vlan-ids=60 tagged=bridge
add bridge=bridge vlan-ids=70 tagged=bridge untagged=ether3
add bridge=bridge vlan-ids=98 tagged=bridge untagged=wifi1-guest,wifi2-guest
add bridge=bridge vlan-ids=99 tagged=bridge untagged=ether5

# ================================================================ 5. PPPoE WAN
# Asks EE for a 1500-byte MTU and MRU (RFC 4638); falls back to 1492 if not offered.
# Check with: /interface pppoe-client monitor pppoe-ee once
# Set the login from the password vault: /interface pppoe-client set pppoe-ee user=... password=...
/interface pppoe-client
add name=pppoe-ee interface=vlan101-ee max-mtu=1500 max-mru=1500 add-default-route=yes use-peer-dns=no disabled=yes comment="EE FTTP"
/interface list member add list=WAN interface=pppoe-ee

# ================================================================ 6. Addresses
/ip address
add address=10.11.10.1/24 interface=vlan10 comment=Trusted
add address=10.11.40.1/24 interface=vlan40 comment=IoT
add address=10.11.50.1/24 interface=vlan50 comment=VoIP
add address=10.11.60.1/24 interface=vlan60 comment=Cameras
add address=10.11.70.1/24 interface=vlan70 comment="AV and TVs"
add address=10.11.98.1/24 interface=vlan98 comment=Guest
add address=10.11.99.1/24 interface=vlan99 comment=Management

# ================================================================ 7. DHCP
/ip pool
add name=pool-vlan10 ranges=10.11.10.101-10.11.10.200
add name=pool-vlan40 ranges=10.11.40.101-10.11.40.200
add name=pool-vlan50 ranges=10.11.50.101-10.11.50.200
add name=pool-vlan60 ranges=10.11.60.101-10.11.60.200
add name=pool-vlan70 ranges=10.11.70.101-10.11.70.200
add name=pool-vlan98 ranges=10.11.98.101-10.11.98.200
add name=pool-vlan99 ranges=10.11.99.101-10.11.99.200

/ip dhcp-server
add name=dhcp-vlan10 interface=vlan10 address-pool=pool-vlan10 lease-time=1d
add name=dhcp-vlan40 interface=vlan40 address-pool=pool-vlan40 lease-time=1d
add name=dhcp-vlan50 interface=vlan50 address-pool=pool-vlan50 lease-time=1d
add name=dhcp-vlan60 interface=vlan60 address-pool=pool-vlan60 lease-time=1d
add name=dhcp-vlan70 interface=vlan70 address-pool=pool-vlan70 lease-time=1d
add name=dhcp-vlan98 interface=vlan98 address-pool=pool-vlan98 lease-time=4h
add name=dhcp-vlan99 interface=vlan99 address-pool=pool-vlan99 lease-time=1d comment="Management: for setup and new gear; fixed devices stay at .2 to .99"

/ip dhcp-server network
add address=10.11.10.0/24 gateway=10.11.10.1 dns-server=10.11.10.1 ntp-server=10.11.10.1 domain=gambles.cc comment=Trusted
add address=10.11.40.0/24 gateway=10.11.40.1 dns-server=10.11.40.1 ntp-server=10.11.40.1 domain=gambles.cc comment=IoT
add address=10.11.50.0/24 gateway=10.11.50.1 dns-server=10.11.50.1 ntp-server=10.11.50.1 domain=gambles.cc comment=VoIP
add address=10.11.60.0/24 gateway=10.11.60.1 dns-server=10.11.60.1 ntp-server=10.11.60.1 domain=gambles.cc comment=Cameras
add address=10.11.70.0/24 gateway=10.11.70.1 dns-server=10.11.70.1 ntp-server=10.11.70.1 domain=gambles.cc comment="AV and TVs"
add address=10.11.98.0/24 gateway=10.11.98.1 dns-server=10.11.98.1 ntp-server=10.11.98.1 comment=Guest
add address=10.11.99.0/24 gateway=10.11.99.1 dns-server=10.11.99.1 ntp-server=10.11.99.1 domain=gambles.cc comment=Management

# Reservations (MACs to confirm):
#   /ip dhcp-server lease add server=dhcp-vlan50 mac-address=<phone MAC> address=10.11.50.11 comment="Poppycott phone"
#   /ip dhcp-server lease add server=dhcp-vlan70 mac-address=<TV MAC> address=10.11.70.11 comment="Poppycott TV (once wired)"

# ================================================================ 8. DNS and NTP
# Internet names resolve locally, so Poppycott works when the tunnel is down.
# gambles.cc goes across the tunnel to Westwick's resolver (svc-adguard: 10.10.1.1 until
# step B2, then 10.10.20.2).
/ip dns set allow-remote-requests=yes servers=1.1.1.1,9.9.9.9
/ip dns static add name=gambles.cc type=FWD forward-to=10.10.1.1 match-subdomain=yes comment="Westwick resolver over the tunnel. B2: 10.10.20.2"
# Cast discovery between Trusted and AV, as at Westwick.
/ip dns set mdns-repeat-ifaces=vlan10,vlan70

/system ntp client set enabled=yes
/system ntp client servers add address=uk.pool.ntp.org
/system ntp server set enabled=yes

# ================================================================ 9. WireGuard
# Poppycott dials out to Westwick; nothing listens here. 10.0.0.0/8 goes into the tunnel,
# so a third site needs no change at Poppycott.
/interface wireguard add name=wg0 listen-port=51820 mtu=1432 comment="To Westwick"
/ip address add address=10.0.255.2/30 interface=wg0 comment="Site-to-site"
/ip route add dst-address=10.0.0.0/8 gateway=wg0 comment="Westwick and future sites"
# Peer: Westwick's public key and its static Trooli address (see password vault):
#   /interface wireguard peers add interface=wg0 name=westwick public-key="..." endpoint-address=<Westwick static IP> endpoint-port=51820 allowed-address=0.0.0.0/0 persistent-keepalive=25s
# allowed-address 0.0.0.0/0 lets the route above decide what enters the tunnel.

# ================================================================ 10. Address lists
/ip firewall address-list
add list=westwick address=10.10.0.0/16
add list=westwick-admin address=10.10.250.0/24 comment="Roaming phone and laptop"
add list=westwick-admin address=10.10.99.0/24 comment="Westwick Management"
add list=westwick-admin address=10.10.20.16 comment="Monitoring (Uptime Kuma, mktxp)"
add list=westwick-admin address=10.10.3.1 comment="MAXIM-JONNY (B1: 10.10.10.11)"
add list=westwick-admin address=10.10.10.11 comment="MAXIM-JONNY after B1"

# ================================================================ 11. Firewall
/ip firewall filter
add chain=input action=accept connection-state=established,related,untracked comment="Input: established"
add chain=input action=drop connection-state=invalid
add chain=input action=accept protocol=icmp
add chain=input action=accept in-interface-list=LAN protocol=udp dst-port=53,67,123 comment="DNS, DHCP, NTP"
add chain=input action=accept in-interface-list=LAN protocol=tcp dst-port=53
# The mDNS repeater only sees packets the input chain lets in.
add chain=input action=accept in-interface=vlan10 protocol=udp dst-address=224.0.0.251 dst-port=5353 comment="mDNS repeater: Trusted and AV"
add chain=input action=accept in-interface=vlan70 protocol=udp dst-address=224.0.0.251 dst-port=5353
add chain=input action=accept in-interface=vlan99 protocol=tcp dst-port=22,8291 comment="Management: SSH, Winbox"
add chain=input action=accept in-interface=wg0 src-address-list=westwick-admin protocol=tcp dst-port=22,8291,8729 comment="From Westwick admin and monitoring"
add chain=input action=drop comment="Input: drop the rest"

add chain=forward action=fasttrack-connection connection-state=established,related connection-mark=no-mark comment="Forward: FastTrack (not VoIP, so its queue still applies)"
add chain=forward action=accept connection-state=established,related,untracked
add chain=forward action=drop connection-state=invalid
add chain=forward action=accept in-interface=vlan10 comment="Trusted: internet and Westwick (Westwick filters what it accepts)"
add chain=forward action=accept in-interface=vlan50 out-interface-list=WAN comment="VoIP: internet"
add chain=forward action=accept in-interface=vlan50 out-interface=wg0 dst-address=10.10.50.2 comment="VoIP: Westwick PBX"
add chain=forward action=accept in-interface=vlan50 out-interface=wg0 dst-address=10.10.5.1 comment="VoIP: Westwick PBX until B5"
add chain=forward action=accept in-interface=vlan40 out-interface-list=WAN comment="IoT: internet"
add chain=forward action=accept in-interface=vlan70 out-interface-list=WAN comment="AV: internet"
add chain=forward action=accept in-interface=vlan98 out-interface-list=WAN comment="Guest: internet only"
add chain=forward action=accept in-interface=vlan99 out-interface-list=WAN comment="Management: internet (updates)"
add chain=forward action=accept in-interface=wg0 src-address-list=westwick-admin out-interface=vlan99 comment="Westwick admin and monitoring: Management"
add chain=forward action=drop comment="Forward: drop the rest"

/ip firewall nat
add chain=srcnat action=masquerade out-interface-list=WAN comment="Internet"

# ================================================================ 12. MSS clamping and VoIP marking
/ip firewall mangle
add chain=forward action=change-mss new-mss=clamp-to-pmtu protocol=tcp tcp-flags=syn out-interface=pppoe-ee passthrough=yes comment="MSS: PPPoE"
add chain=forward action=change-mss new-mss=clamp-to-pmtu protocol=tcp tcp-flags=syn out-interface=wg0 passthrough=yes comment="MSS: WireGuard"
add chain=forward action=change-mss new-mss=clamp-to-pmtu protocol=tcp tcp-flags=syn in-interface=wg0 passthrough=yes
add chain=prerouting action=mark-connection new-connection-mark=voip in-interface=vlan50 connection-state=new passthrough=yes comment="VoIP connections (kept off FastTrack)"
add chain=prerouting action=mark-packet new-packet-mark=voip connection-mark=voip passthrough=no

# ================================================================ 13. Queues (20 Mbps upload)
# Calls stay clear while something else fills the upload.
# The tunnel queue puts VoIP first inside the tunnel; CAKE on the line keeps the tunnel and
# internet traffic sharing fairly without a queue building up in the ONT.
# Limits sit just under the line; VERIFY against a speed test and adjust.
/queue type add name=cake-up kind=cake cake-nat=yes cake-flowmode=triple-isolate
/queue tree
add name=wan-up parent=pppoe-ee max-limit=18M queue=cake-up comment="All upload, just under the line"
add name=tunnel-up parent=wg0 max-limit=17M comment="Upload into the tunnel"
add name=tunnel-voip parent=tunnel-up packet-mark=voip priority=1 limit-at=1M max-limit=17M comment="Calls first"
add name=tunnel-rest parent=tunnel-up packet-mark=no-mark priority=8 max-limit=17M

# ================================================================ 14. Turn on VLAN filtering
# The MAC Winbox session drops here. Reconnect on ether5 at 10.11.99.1.
/interface bridge set bridge vlan-filtering=yes frame-types=admit-only-vlan-tagged

# ================================================================ 15. Hardening
/ip service
set telnet disabled=yes
set ftp disabled=yes
set www disabled=yes
set www-ssl disabled=yes
set api disabled=yes
set ssh address=10.11.99.0/24,10.10.250.0/24,10.10.99.0/24,10.10.0.0/16
set winbox address=10.11.99.0/24,10.10.250.0/24,10.10.99.0/24,10.10.0.0/16
set api-ssl disabled=yes
/ip ssh set strong-crypto=yes
/tool mac-server set allowed-interface-list=MGMT
/tool mac-server mac-winbox set allowed-interface-list=MGMT
/ip neighbor discovery-settings set discover-interface-list=MGMT
/tool bandwidth-server set enabled=no
/ip proxy set enabled=no
/ip socks set enabled=no
/ip upnp set enabled=no
/ip cloud set ddns-enabled=no update-time=no
# Users (passwords: see password vault):
#   /user add name=<you> group=full
#   /user disable admin

# ================================================================ 16. Secrets and go-live (from the password vault)
#   /interface pppoe-client set pppoe-ee user=... password=...
#   /interface wifi security set sec-trusted passphrase="..."
#   /interface wifi security set sec-guest passphrase="..."
#   /interface wireguard peers add ...   (section 9)
#   /interface pppoe-client enable pppoe-ee
