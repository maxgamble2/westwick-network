# 2026-11-18 09:03:04 by RouterOS 7.24.7
# software id = F4B7-Y3F9
#
# model = E62iUGS-2axD5axT
# serial number = HMD0BAGE22Q
/interface bridge
add comment="vlan-filtering turned on in section 14" frame-types=\
    admit-only-vlan-tagged name=bridge vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] comment="WAN: Openreach ONT" mtu=1508
set [ find default-name=ether2 ] comment="Admin port: VLAN 99 untagged"
set [ find default-name=ether3 ] comment="TV, once wired (VLAN 70)"
set [ find default-name=ether4 ] comment="Trusted (VLAN 10)"
set [ find default-name=ether5 ] comment="Phone, wired and powered (VLAN 50)"
set [ find default-name=sfp1 ] comment=Spare disabled=yes
/interface pppoe-client
add add-default-route=yes allow=chap comment="EE full fibre" disabled=no \
    interface=ether1 max-mru=1500 max-mtu=1500 name=pppoe-ee user=\
    bthomehub@btbroadband.com
/interface wireguard
add comment="To Westwick" listen-port=51820 mtu=1432 name=wg0
/interface vlan
add comment=Trusted interface=bridge name=vlan10 vlan-id=10
add comment="IoT (empty for now)" interface=bridge name=vlan40 vlan-id=40
add comment=VoIP interface=bridge name=vlan50 vlan-id=50
add comment="Cameras (empty for now)" interface=bridge name=vlan60 vlan-id=60
add comment="AV and TVs" interface=bridge name=vlan70 vlan-id=70
add comment=Guest interface=bridge name=vlan98 vlan-id=98
add comment=Management interface=bridge name=vlan99 vlan-id=99
/interface list
add name=WAN
add name=LAN
add comment="MAC Winbox and neighbour discovery" name=MGMT
/interface wifi security
add authentication-types=wpa2-psk,wpa3-psk name=sec-trusted
add authentication-types=wpa2-psk,wpa3-psk name=sec-guest
/interface wifi configuration
add country="United Kingdom" name=cfg-trusted security=sec-trusted ssid=\
    Poppycott
add country="United Kingdom" datapath.client-isolation=yes name=cfg-guest \
    security=sec-guest ssid="Poppycott - Guest"
/interface wifi
set [ find default-name=wifi1 ] channel.band=2ghz-ax .width=20mhz comment=\
    "2.4 GHz" configuration=cfg-trusted disabled=no
add configuration=cfg-guest disabled=no mac-address=D2:EA:11:86:C8:C6 \
    master-interface=wifi1 name=wifi1-guest
set [ find default-name=wifi2 ] channel.band=5ghz-ax .skip-dfs-channels=all \
    .width=20/40/80mhz comment="5 GHz" configuration=cfg-trusted disabled=no
add configuration=cfg-guest disabled=no mac-address=D2:EA:11:86:C8:C7 \
    master-interface=wifi2 name=wifi2-guest
/ip pool
add name=pool-vlan10 ranges=10.11.10.101-10.11.10.200
add name=pool-vlan40 ranges=10.11.40.101-10.11.40.200
add name=pool-vlan50 ranges=10.11.50.101-10.11.50.200
add name=pool-vlan60 ranges=10.11.60.101-10.11.60.200
add name=pool-vlan70 ranges=10.11.70.101-10.11.70.200
add name=pool-vlan98 ranges=10.11.98.101-10.11.98.200
add name=pool-vlan99 ranges=10.11.99.101-10.11.99.200
/ip dhcp-server
add address-pool=pool-vlan10 interface=vlan10 lease-time=1d name=dhcp-vlan10
add address-pool=pool-vlan40 interface=vlan40 lease-time=1d name=dhcp-vlan40
add address-pool=pool-vlan50 interface=vlan50 lease-time=1d name=dhcp-vlan50
add address-pool=pool-vlan60 interface=vlan60 lease-time=1d name=dhcp-vlan60
add address-pool=pool-vlan70 interface=vlan70 lease-time=1d name=dhcp-vlan70
add address-pool=pool-vlan98 interface=vlan98 lease-time=4h name=dhcp-vlan98
add address-pool=pool-vlan99 comment=\
    "Management: for setup and new gear; fixed devices stay at .2 to .99" \
    interface=vlan99 lease-time=1d name=dhcp-vlan99
/queue tree
add comment="Upload into the tunnel" max-limit=17M name=tunnel-up parent=wg0
add comment="Calls first" limit-at=1M max-limit=17M name=tunnel-voip \
    packet-mark=voip parent=tunnel-up priority=1
add max-limit=17M name=tunnel-rest packet-mark=no-mark parent=tunnel-up
/queue type
add cake-nat=yes kind=cake name=cake-up
/queue tree
add comment="All upload, just under the line" max-limit=18M name=wan-up \
    parent=pppoe-ee queue=cake-up
/interface bridge port
add bridge=bridge comment="Admin port" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether2 pvid=99
add bridge=bridge comment=Trusted frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether4 pvid=10
add bridge=bridge comment="Phone (PoE)" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether5 pvid=50
add bridge=bridge comment="Poppycott 2.4 GHz" interface=wifi1 pvid=10
add bridge=bridge comment="Poppycott 5 GHz" interface=wifi2 pvid=10
add bridge=bridge comment="Guest 2.4 GHz" interface=wifi1-guest pvid=98
add bridge=bridge comment="Guest 5 GHz" interface=wifi2-guest pvid=98
add bridge=bridge comment="TV, once wired" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether3 pvid=70
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ipv6 settings
set disable-ipv6=yes
/interface bridge vlan
add bridge=bridge tagged=bridge untagged=ether4,wifi1,wifi2 vlan-ids=10
add bridge=bridge tagged=bridge vlan-ids=40
add bridge=bridge tagged=bridge untagged=ether5 vlan-ids=50
add bridge=bridge tagged=bridge vlan-ids=60
add bridge=bridge tagged=bridge untagged=ether3 vlan-ids=70
add bridge=bridge tagged=bridge untagged=wifi1-guest,wifi2-guest vlan-ids=98
add bridge=bridge tagged=bridge untagged=ether2 vlan-ids=99
/interface list member
add interface=vlan10 list=LAN
add interface=vlan40 list=LAN
add interface=vlan50 list=LAN
add interface=vlan60 list=LAN
add interface=vlan70 list=LAN
add interface=vlan98 list=LAN
add interface=vlan99 list=LAN
add interface=vlan99 list=MGMT
add interface=pppoe-ee list=WAN
/interface wireguard peers
add allowed-address=0.0.0.0/0 endpoint-address=westwick.gambles.cc \
    endpoint-port=51820 interface=wg0 name=westwick persistent-keepalive=25s \
    public-key="zh4WpOHVZNOwJKprzMFB8WU1MB9u+KjcIhrjRtrBwwQ="
/ip address
add address=10.11.10.1/24 comment=Trusted interface=vlan10 network=10.11.10.0
add address=10.11.40.1/24 comment=IoT interface=vlan40 network=10.11.40.0
add address=10.11.50.1/24 comment=VoIP interface=vlan50 network=10.11.50.0
add address=10.11.60.1/24 comment=Cameras interface=vlan60 network=10.11.60.0
add address=10.11.70.1/24 comment="AV and TVs" interface=vlan70 network=\
    10.11.70.0
add address=10.11.98.1/24 comment=Guest interface=vlan98 network=10.11.98.0
add address=10.11.99.1/24 comment=Management interface=vlan99 network=\
    10.11.99.0
add address=10.0.255.2/30 comment=Site-to-site interface=wg0 network=\
    10.0.255.0
/ip cloud
set update-time=no
/ip dhcp-server network
add address=10.11.10.0/24 comment=Trusted dns-server=10.11.10.1 domain=\
    gambles.cc gateway=10.11.10.1 ntp-server=10.11.10.1
add address=10.11.40.0/24 comment=IoT dns-server=10.11.40.1 domain=gambles.cc \
    gateway=10.11.40.1 ntp-server=10.11.40.1
add address=10.11.50.0/24 comment=VoIP dns-server=10.11.50.1 domain=\
    gambles.cc gateway=10.11.50.1 ntp-server=10.11.50.1
add address=10.11.60.0/24 comment=Cameras dns-server=10.11.60.1 domain=\
    gambles.cc gateway=10.11.60.1 ntp-server=10.11.60.1
add address=10.11.70.0/24 comment="AV and TVs" dns-server=10.11.70.1 domain=\
    gambles.cc gateway=10.11.70.1 ntp-server=10.11.70.1
add address=10.11.98.0/24 comment=Guest dns-server=1.1.1.1,9.9.9.9 gateway=\
    10.11.98.1 ntp-server=10.11.98.1
add address=10.11.99.0/24 comment=Management dns-server=10.11.99.1 domain=\
    gambles.cc gateway=10.11.99.1 ntp-server=10.11.99.1
/ip dns
set allow-remote-requests=yes mdns-repeat-ifaces=vlan10,vlan70,vlan98 \
    servers=1.1.1.1,9.9.9.9
/ip dns static
add comment="Tunnel endpoint: public DNS only" forward-to=1.1.1.1 name=\
    westwick.gambles.cc type=FWD
add comment="Westwick resolver over the tunnel. B2: 10.10.20.2" forward-to=\
    10.10.1.1 match-subdomain=yes name=gambles.cc type=FWD
/ip firewall address-list
add address=10.10.50.2 comment="Westwick PBX" list=westwick-pbx
add address=10.10.5.1 comment="Westwick PBX until B5" list=westwick-pbx
add address=10.10.250.0/24 comment="Roaming phone and laptop" list=\
    westwick-admin
add address=10.10.99.0/24 comment="Westwick Management" list=westwick-admin
add address=10.10.20.16 comment="Monitoring (Uptime Kuma, mktxp)" list=\
    westwick-admin
add address=10.10.3.1 comment="MAXIM-JONNY (B1: 10.10.10.11)" list=\
    westwick-admin
add address=10.10.10.11 comment="MAXIM-JONNY after B1" list=westwick-admin
add address=10.10.3.3 comment=\
    "MAXIM-PHOENIX laptop, Ethernet (B1: 10.10.10.13)" list=westwick-admin
add address=10.10.10.13 comment="MAXIM-PHOENIX laptop, Ethernet after B1" \
    list=westwick-admin
add address=10.10.10.16 comment="MAXIM-PHOENIX laptop, Wi-Fi" list=\
    westwick-admin
/ip firewall filter
add action=accept chain=input comment="Input: established" connection-state=\
    established,related,untracked
add action=drop chain=input connection-state=invalid
add action=accept chain=input protocol=icmp
add action=accept chain=input comment="DNS, DHCP, NTP" dst-port=53,67,123 \
    in-interface-list=LAN protocol=udp
add action=accept chain=input dst-port=53 in-interface-list=LAN protocol=tcp
add action=accept chain=input comment="mDNS repeater: Trusted, AV and Guest" \
    dst-address=224.0.0.251 dst-port=5353 in-interface=vlan10 protocol=udp
add action=accept chain=input dst-address=224.0.0.251 dst-port=5353 \
    in-interface=vlan70 protocol=udp
add action=accept chain=input dst-address=224.0.0.251 dst-port=5353 \
    in-interface=vlan98 protocol=udp
add action=accept chain=input comment="Management: SSH, Winbox" dst-port=\
    22,8291 in-interface=vlan99 protocol=tcp
add action=accept chain=input comment="From Westwick admin and monitoring (872\
    9: API over TLS, off until monitoring is set up)" dst-port=22,8291,8729 \
    in-interface=wg0 protocol=tcp src-address-list=westwick-admin
add action=drop chain=input comment="Input: drop the rest"
add action=fasttrack-connection chain=forward comment=\
    "Forward: FastTrack (not VoIP, so its queue still applies)" \
    connection-mark=no-mark connection-state=established,related
add action=accept chain=forward connection-state=\
    established,related,untracked
add action=drop chain=forward connection-state=invalid
add action=accept chain=forward comment=\
    "Trusted: internet and Westwick (Westwick filters what it accepts)" \
    in-interface=vlan10
add action=accept chain=forward comment="VoIP: internet" in-interface=vlan50 \
    out-interface-list=WAN
add action=accept chain=forward comment="VoIP: Westwick PBX" \
    dst-address-list=westwick-pbx in-interface=vlan50 out-interface=wg0
add action=accept chain=forward comment=\
    "Westwick PBX: phone (incoming calls)" in-interface=wg0 out-interface=\
    vlan50 src-address-list=westwick-pbx
add action=accept chain=forward comment="IoT: internet" in-interface=vlan40 \
    out-interface-list=WAN
add action=accept chain=forward comment="AV: internet" in-interface=vlan70 \
    out-interface-list=WAN
add action=accept chain=forward comment="Guest: cast to the TV (AV)" \
    in-interface=vlan98 out-interface=vlan70
add action=accept chain=forward comment="Guest: internet" in-interface=vlan98 \
    out-interface-list=WAN
add action=accept chain=forward comment="Management: internet (updates)" \
    in-interface=vlan99 out-interface-list=WAN
add action=accept chain=forward comment=\
    "Westwick admin and monitoring: Management" in-interface=wg0 \
    out-interface=vlan99 src-address-list=westwick-admin
add action=drop chain=forward comment="Forward: drop the rest"
/ip firewall mangle
# pppoe-ee not ready
add action=change-mss chain=forward comment="MSS: PPPoE" new-mss=\
    clamp-to-pmtu out-interface=pppoe-ee protocol=tcp tcp-flags=syn
add action=change-mss chain=forward comment="MSS: WireGuard" new-mss=\
    clamp-to-pmtu out-interface=wg0 protocol=tcp tcp-flags=syn
add action=change-mss chain=forward in-interface=wg0 new-mss=clamp-to-pmtu \
    protocol=tcp tcp-flags=syn
add action=mark-connection chain=prerouting comment=\
    "VoIP connections (kept off FastTrack)" connection-state=new \
    in-interface=vlan50 new-connection-mark=voip
add action=mark-packet chain=prerouting connection-mark=voip new-packet-mark=\
    voip passthrough=no
/ip firewall nat
add action=masquerade chain=srcnat comment=Internet out-interface-list=WAN
/ip route
add comment="Westwick and future sites" dst-address=10.0.0.0/8 gateway=wg0
/ip service
set ftp disabled=yes
set ssh available-from=\
    10.11.99.0/24,10.10.250.0/24,10.10.99.0/24,10.10.0.0/16
set telnet disabled=yes
set www disabled=yes
set reverse-proxy disabled=yes
set winbox available-from=\
    10.11.99.0/24,10.10.250.0/24,10.10.99.0/24,10.10.0.0/16
set api disabled=yes
set api-ssl disabled=yes
/ip ssh
set strong-crypto=yes
/system clock
set time-zone-autodetect=no time-zone-name=Europe/London
/system identity
set name=poppycott-router
/system keymat-provider
add disabled=yes key-size=0 name=default qkd-cache-size=0 qkd-certificate=*0 \
    type=qkd
/system ntp client
set enabled=yes
/system ntp server
set enabled=yes
/system ntp client servers
add address=uk.pool.ntp.org
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=MGMT
/tool mac-server mac-winbox
set allowed-interface-list=MGMT
