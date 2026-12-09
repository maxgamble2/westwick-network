# 2026-12-09 00:55:39 by RouterOS 7.24.7
# software id = XR3J-AVZJ
#
# model = RB5009UG+S+
# serial number = HN60BNHR43J
/interface bridge
add comment="vlan-filtering turned on in section 16" frame-types=\
    admit-only-vlan-tagged name=bridge vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] comment="WAN Trooli (PPPoE)" mac-address=\
    D4:92:5E:9F:11:31 mtu=1508
set [ find default-name=ether2 ] comment=Spare disabled=yes
set [ find default-name=ether3 ] comment=Spare disabled=yes
set [ find default-name=ether4 ] comment=Spare disabled=yes
set [ find default-name=ether5 ] comment=Spare disabled=yes
set [ find default-name=ether6 ] comment=Spare disabled=yes
set [ find default-name=ether7 ] comment=Spare disabled=yes
set [ find default-name=ether8 ] comment="Admin port: VLAN 99 untagged"
set [ find default-name=sfp-sfpplus1 ] comment=\
    "Trunk to CRS354 sfp-sfpplus2 (10G DAC)"
/interface wireguard
add comment="Site-to-site and roaming" listen-port=51820 mtu=1432 name=wg0
/interface vlan
add comment="Trusted (and the old flat network until Phase C)" interface=\
    bridge name=vlan10 vlan-id=10
add comment=Services interface=bridge name=vlan20 vlan-id=20
add comment=DMZ interface=bridge name=vlan30 vlan-id=30
add comment=IoT interface=bridge name=vlan40 vlan-id=40
add comment=VoIP interface=bridge name=vlan50 vlan-id=50
add comment=Cameras interface=bridge name=vlan60 vlan-id=60
add comment="AV and TVs" interface=bridge name=vlan70 vlan-id=70
add comment="AoIP: DHCP only, nothing routed" interface=bridge name=vlan80 \
    vlan-id=80
add comment=Guest interface=bridge name=vlan98 vlan-id=98
add comment=Management interface=bridge name=vlan99 vlan-id=99
/interface list
add name=WAN
add comment="Every routed VLAN (not AoIP)" name=LAN
add comment="MAC Winbox and neighbour discovery" name=MGMT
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
add address-pool=pool-vlan10 comment=\
    "Enabled at the swap. 10m for the first day, then 1h through Phase B" \
    disabled=yes interface=vlan10 lease-time=10m name=dhcp-vlan10
add address-pool=pool-vlan40 interface=vlan40 lease-time=1d name=dhcp-vlan40
add address-pool=pool-vlan50 interface=vlan50 lease-time=1d name=dhcp-vlan50
add address-pool=pool-vlan60 interface=vlan60 lease-time=1d name=dhcp-vlan60
add address-pool=pool-vlan70 interface=vlan70 lease-time=1d name=dhcp-vlan70
add address-pool=pool-vlan80 interface=vlan80 lease-time=1d name=dhcp-vlan80
add address-pool=pool-vlan98 interface=vlan98 lease-time=4h name=dhcp-vlan98
add address-pool=pool-vlan99 comment=\
    "Management: for setup and new gear; fixed devices stay at .2 to .99" \
    interface=vlan99 lease-time=1d name=dhcp-vlan99
/ppp profile
add name=trooli on-up=":local a \$\"local-address\"; /ip firewall address-list\
    \_remove [find list=wan-ip]; /ip firewall address-list add list=wan-ip add\
    ress=\$a comment=\"Set by PPPoE (profile trooli)\""
/interface pppoe-client
add add-default-route=yes comment="Trooli FTTP, fixed IPv4 assigned by PPPoE" \
    interface=ether1 max-mru=1500 max-mtu=1500 name=pppoe-trooli profile=\
    trooli
/interface bridge port
add bridge=bridge comment="Trunk to CRS354: all VLANs tagged" frame-types=\
    admit-only-vlan-tagged interface=sfp-sfpplus1
add bridge=bridge comment="Admin port: access 99" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether8 pvid=99
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ip settings
set send-redirects=no
/ipv6 settings
set disable-ipv6=yes
/interface bridge vlan
add bridge=bridge tagged=bridge,sfp-sfpplus1 vlan-ids=\
    10,20,30,40,50,60,70,80,98
add bridge=bridge tagged=bridge,sfp-sfpplus1 untagged=ether8 vlan-ids=99
/interface list member
add interface=ether1 list=WAN
add interface=vlan10 list=LAN
add interface=vlan20 list=LAN
add interface=vlan30 list=LAN
add interface=vlan40 list=LAN
add interface=vlan50 list=LAN
add interface=vlan60 list=LAN
add interface=vlan70 list=LAN
add interface=vlan98 list=LAN
add interface=vlan99 list=LAN
add interface=vlan99 list=MGMT
add comment="Phase A and B: you manage from Trusted. Remove in Phase C" \
    interface=vlan10 list=MGMT
add interface=pppoe-trooli list=WAN
/ip address
add address=10.10.0.1/16 comment=\
    "VLAN 10 interim /16: enabled at the swap (section 18)" disabled=yes \
    interface=vlan10 network=10.10.0.0
add address=10.10.20.1/24 comment=Services interface=vlan20 network=\
    10.10.20.0
add address=10.10.30.1/24 comment=DMZ interface=vlan30 network=10.10.30.0
add address=10.10.40.1/24 comment=IoT interface=vlan40 network=10.10.40.0
add address=10.10.50.1/24 comment=VoIP interface=vlan50 network=10.10.50.0
add address=10.10.60.1/24 comment=Cameras interface=vlan60 network=10.10.60.0
add address=10.10.70.1/24 comment="AV and TVs" interface=vlan70 network=\
    10.10.70.0
add address=10.10.80.1/24 comment="AoIP: DHCP server address only" interface=\
    vlan80 network=10.10.80.0
add address=10.10.98.1/24 comment=Guest interface=vlan98 network=10.10.98.0
add address=10.10.99.1/24 comment=Management interface=vlan99 network=\
    10.10.99.0
add address=10.0.255.1/30 comment=Site-to-site interface=wg0 network=\
    10.0.255.0
add address=10.10.250.1/24 comment=Roaming interface=wg0 network=10.10.250.0
/ip cloud
set update-time=no
/ip dhcp-server lease
add address=10.10.2.1 comment="HP Colour Laserjet -> 10.10.40.91" \
    mac-address=68:B5:99:3F:DB:48 server=dhcp-vlan10
add address=10.10.2.3 comment="Prusa Mini -> 10.10.40.93" mac-address=\
    10:9C:70:0D:43:D5 server=dhcp-vlan10
add address=10.10.3.1 comment="MAXIM-JONNY -> 10.10.10.11" mac-address=\
    04:42:1A:EB:6E:95 server=dhcp-vlan10
add address=10.10.3.2 comment="MAXIM-GEOFF -> 10.10.10.12" mac-address=\
    1C:87:2C:46:E2:92 server=dhcp-vlan10
add address=10.10.3.3 comment="MAXIM-PHOENIX -> 10.10.10.13" mac-address=\
    9C:BF:0D:00:41:23 server=dhcp-vlan10
add address=10.10.3.4 comment="MAXIM-XPS -> 10.10.10.14" mac-address=\
    9C:B6:D0:F2:7D:6B server=dhcp-vlan10
add address=10.10.3.5 comment="MAXIM-MAC-MINI -> 10.10.10.15" mac-address=\
    A8:20:66:1E:00:5D server=dhcp-vlan10
add address=10.10.3.11 comment="STUDIO-PC -> 10.10.10.21" mac-address=\
    74:D0:2B:9E:71:38 server=dhcp-vlan10
add address=10.10.3.12 comment="WORKSHOP-PC -> 10.10.10.22" mac-address=\
    78:2B:CB:A5:54:F5 server=dhcp-vlan10
add address=10.10.3.13 comment="LOUNGE-PC -> 10.10.10.23" mac-address=\
    18:66:DA:3C:4C:B7 server=dhcp-vlan10
add address=10.10.3.14 comment="Michael Lenovo -> 10.10.10.31" mac-address=\
    C0:3C:59:00:58:F7 server=dhcp-vlan10
add address=10.10.3.15 comment="Corina's iPad -> 10.10.10.32" mac-address=\
    F4:81:C4:A3:14:80 server=dhcp-vlan10
add address=10.10.3.101 comment="Lewis' Desktop -> 10.10.10.41" mac-address=\
    60:A4:4C:CF:4B:84 server=dhcp-vlan10
add address=10.10.3.102 comment="George's Desktop -> 10.10.10.42" \
    mac-address=78:24:AF:9A:4C:A5 server=dhcp-vlan10
add address=10.10.4.6 comment="Shelly EM3 (1) -> 10.10.40.6" mac-address=\
    C8:2B:96:11:4D:60 server=dhcp-vlan10
add address=10.10.4.7 comment="Shelly Pro 3EM -> 10.10.40.7" mac-address=\
    2C:BC:BB:A6:3C:FB server=dhcp-vlan10
add address=10.10.4.8 comment="Zigbee Coordinator (SLZB-06) -> 10.10.40.8" \
    mac-address=82:B5:4E:57:92:80 server=dhcp-vlan10
add address=10.10.4.11 comment=\
    "Master Bedroom - Google Nest Hub -> 10.10.40.11" mac-address=\
    1C:F2:9A:44:47:68 server=dhcp-vlan10
add address=10.10.4.12 comment="Maxim - Google Nest Hub -> 10.10.40.12" \
    mac-address=D8:EB:46:89:9E:C4 server=dhcp-vlan10
add address=10.10.4.13 comment="Kitchen - Google Nest Hub -> 10.10.40.13" \
    mac-address=1C:F2:9A:3E:72:36 server=dhcp-vlan10
add address=10.10.4.14 comment="Lounge - Google Nest Hub -> 10.10.40.14" \
    mac-address=1C:F2:9A:43:98:91 server=dhcp-vlan10
add address=10.10.4.15 comment="Study - Google Nest Mini -> 10.10.40.15" \
    mac-address=D4:F5:47:A0:5F:3F server=dhcp-vlan10
add address=10.10.4.16 comment="Workshop - Google Nest Mini -> 10.10.40.16" \
    mac-address=7C:D9:5C:1F:E6:2D server=dhcp-vlan10
add address=10.10.4.21 comment="EV Charger -> 10.10.40.21" mac-address=\
    52:88:35:E3:51:22 server=dhcp-vlan10
add address=10.10.4.22 comment="Doorbell Arduino -> 10.10.40.22" mac-address=\
    42:55:5E:38:C9:E4 server=dhcp-vlan10
add address=10.10.4.31 comment="Maxim - Ceiling Fan Sonoff -> 10.10.40.31" \
    mac-address=D8:F1:5B:8D:9D:93 server=dhcp-vlan10
add address=10.10.4.32 comment="Maxim - Shelf Lights Sonoff -> 10.10.40.32" \
    mac-address=80:7D:3A:68:7C:40 server=dhcp-vlan10
add address=10.10.4.33 comment="Maxim - Dashboard -> 10.10.40.33" \
    mac-address=44:1B:F6:C0:09:2C server=dhcp-vlan10
add address=10.10.4.34 comment="Maxim - Climate -> 10.10.40.34" mac-address=\
    14:C1:9F:D7:6D:F8 server=dhcp-vlan10
add address=10.10.4.35 comment="Maxim - Voice -> 10.10.40.35" mac-address=\
    20:F8:3B:09:75:01 server=dhcp-vlan10
add address=10.10.4.41 comment="Lounge - Telegraph LEDs -> 10.10.40.41" \
    mac-address=78:42:1C:6B:7C:44 server=dhcp-vlan10
add address=10.10.4.42 comment="Lounge - TV LEDs -> 10.10.40.42" mac-address=\
    C4:DE:E2:B2:D4:FF server=dhcp-vlan10
add address=10.10.4.43 comment="Lounge - Shelly Plus HT -> 10.10.40.43" \
    mac-address=08:B6:1F:CE:BD:F8 server=dhcp-vlan10
add address=10.10.4.44 comment="Lounge - Presence -> 10.10.40.44" \
    mac-address=80:F1:B2:86:7E:7F server=dhcp-vlan10
add address=10.10.4.51 comment="Studio - Shelly Pro 4 -> 10.10.40.51" \
    mac-address=94:B9:7E:C0:72:BF server=dhcp-vlan10
add address=10.10.4.52 comment="Workbench - Shelly 2.5 -> 10.10.40.52" \
    mac-address=BC:DD:C2:77:4F:F5 server=dhcp-vlan10
add address=10.10.4.61 comment="Front Door Switch -> 10.10.40.61" \
    mac-address=DC:4F:22:C6:9A:61 server=dhcp-vlan10
add address=10.10.4.71 comment="South Porch - Shelly Plus HT -> 10.10.40.71" \
    mac-address=08:B6:1F:CB:6F:1C server=dhcp-vlan10
add address=10.10.4.81 comment="Shelly EM3 - Cooker / Oven -> 10.10.40.81" \
    mac-address=C8:C9:A3:70:50:67 server=dhcp-vlan10
add address=10.10.4.82 comment="Washing Machine -> 10.10.40.82" mac-address=\
    48:26:4C:BC:C6:46 server=dhcp-vlan10
add address=10.10.4.83 comment="Kitchen - Button -> 10.10.40.83" mac-address=\
    30:83:98:A9:F0:98 server=dhcp-vlan10
add address=10.10.4.84 comment="Kitchen - Water Monitor -> 10.10.40.84" \
    mac-address=F0:F5:BD:76:FB:00 server=dhcp-vlan10
add address=10.10.4.85 comment="Kitchen - Dashboard -> 10.10.40.85" \
    mac-address=D4:8C:49:EF:60:18 server=dhcp-vlan10
add address=10.10.5.3 comment="DECT Hub -> 10.10.50.4" mac-address=\
    24:9A:D8:51:DF:61 server=dhcp-vlan10
add address=10.10.5.11 comment="Maxim - Desk Phone -> 10.10.50.11" \
    mac-address=80:5E:C0:26:34:2C server=dhcp-vlan10
add address=10.10.5.12 comment="Workshop - Bench Phone -> 10.10.50.12" \
    mac-address=00:15:65:B0:10:E6 server=dhcp-vlan10
add address=10.10.6.3 comment="Back Garden Camera -> 10.10.60.3" mac-address=\
    00:40:8C:C3:03:90 server=dhcp-vlan10
add address=10.10.7.11 comment="Extron HDMI Matrix -> 10.10.70.11" \
    mac-address=00:05:A6:13:EE:83 server=dhcp-vlan10
add address=10.10.7.19 comment="TSS-752-Maxim -> 10.10.70.19" mac-address=\
    00:10:7F:82:39:25 server=dhcp-vlan10
add address=10.10.7.20 comment="Crestron TSS-752 Lounge -> 10.10.70.20" \
    mac-address=00:10:7F:94:0C:DF server=dhcp-vlan10
add address=10.10.7.32 comment="Nvidia Shield TV -> 10.10.70.32" mac-address=\
    48:B0:2D:05:5F:0D server=dhcp-vlan10
add address=10.10.7.33 comment="HD Homerun -> 10.10.70.33" mac-address=\
    00:18:DD:24:20:D7 server=dhcp-vlan10
add address=10.10.8.1 comment="BLU 326-DA Dante -> 10.10.80.6" mac-address=\
    00:0F:D4:01:E1:CC server=dhcp-vlan10
add address=10.10.8.2 comment="Maxim Lynx Aurora -> 10.10.80.2" mac-address=\
    00:1D:C1:10:34:8A server=dhcp-vlan10
add address=10.10.8.3 comment="Headphone AVIO -> 10.10.80.3" mac-address=\
    00:1D:C1:50:A6:54 server=dhcp-vlan10
add address=10.10.8.5 comment="Studio AVIO -> 10.10.80.5" mac-address=\
    00:1D:C1:52:34:C8 server=dhcp-vlan10
add address=10.10.40.6 comment="shelly-em3-1: Shelly EM3 (1)" mac-address=\
    C8:2B:96:11:4D:60 server=dhcp-vlan40
add address=10.10.40.7 comment="shellypro3em: Shelly Pro 3EM" mac-address=\
    2C:BC:BB:A6:3C:FB server=dhcp-vlan40
add address=10.10.40.8 comment="SLZB-06: Zigbee Coordinator (SLZB-06)" \
    mac-address=82:B5:4E:57:92:80 server=dhcp-vlan40
add address=10.10.40.11 comment="Master Bedroom - Google Nest Hub" \
    mac-address=1C:F2:9A:44:47:68 server=dhcp-vlan40
add address=10.10.40.12 comment="Maxim - Google Nest Hub" mac-address=\
    D8:EB:46:89:9E:C4 server=dhcp-vlan40
add address=10.10.40.13 comment="Kitchen - Google Nest Hub" mac-address=\
    1C:F2:9A:3E:72:36 server=dhcp-vlan40
add address=10.10.40.14 comment="Lounge - Google Nest Hub" mac-address=\
    1C:F2:9A:43:98:91 server=dhcp-vlan40
add address=10.10.40.15 comment="Study - Google Nest Mini" mac-address=\
    D4:F5:47:A0:5F:3F server=dhcp-vlan40
add address=10.10.40.16 comment="Workshop - Google Nest Mini" mac-address=\
    7C:D9:5C:1F:E6:2D server=dhcp-vlan40
add address=10.10.40.21 comment="E1EXD1XD3-E35122: EV Charger" mac-address=\
    52:88:35:E3:51:22 server=dhcp-vlan40
add address=10.10.40.22 comment="ENC28J38C9E4: Doorbell Arduino" mac-address=\
    42:55:5E:38:C9:E4 server=dhcp-vlan40
add address=10.10.40.24 comment=\
    "squeezelite-westwick: Westwick Hifi ESP32 (Squeezelite)" mac-address=\
    8C:4F:00:60:13:57 server=dhcp-vlan40
add address=10.10.40.31 comment="maxim-fan: Maxim - Ceiling Fan Sonoff" \
    mac-address=D8:F1:5B:8D:9D:93 server=dhcp-vlan40
add address=10.10.40.32 comment="maxim-shelf: Maxim - Shelf Lights Sonoff" \
    mac-address=80:7D:3A:68:7C:40 server=dhcp-vlan40
add address=10.10.40.33 comment="maxim-dashboard: Maxim - Dashboard" \
    mac-address=44:1B:F6:C0:09:2C server=dhcp-vlan40
add address=10.10.40.34 comment="airdot-d76df8: Maxim - Climate" mac-address=\
    14:C1:9F:D7:6D:F8 server=dhcp-vlan40
add address=10.10.40.35 comment="maxim_voice: Maxim - Voice" mac-address=\
    20:F8:3B:09:75:01 server=dhcp-vlan40
add address=10.10.40.41 comment="LOUNGE-LED: Lounge - Telegraph LEDs" \
    mac-address=78:42:1C:6B:7C:44 server=dhcp-vlan40
add address=10.10.40.42 comment="LOUNGE-TV: Lounge - TV LEDs" mac-address=\
    C4:DE:E2:B2:D4:FF server=dhcp-vlan40
add address=10.10.40.43 comment=\
    "shellyplusht-08b61fcebdf8: Lounge - Shelly Plus HT" mac-address=\
    08:B6:1F:CE:BD:F8 server=dhcp-vlan40
add address=10.10.40.44 comment=\
    "e1-pro-multi-sense-867e7c: Lounge - Presence" mac-address=\
    80:F1:B2:86:7E:7F server=dhcp-vlan40
add address=10.10.40.51 comment="Studio - Shelly Pro 4" mac-address=\
    94:B9:7E:C0:72:BF server=dhcp-vlan40
add address=10.10.40.52 comment="Workbench - Shelly 2.5" mac-address=\
    BC:DD:C2:77:4F:F5 server=dhcp-vlan40
add address=10.10.40.61 comment="frontdoor: Front Door Switch" mac-address=\
    DC:4F:22:C6:9A:61 server=dhcp-vlan40
add address=10.10.40.71 comment=\
    "shellyplusht-08b61fcb6f1c: South Porch - Shelly Plus HT" mac-address=\
    08:B6:1F:CB:6F:1C server=dhcp-vlan40
add address=10.10.40.81 comment="KITCHEN-EM3: Shelly EM3 - Cooker / Oven" \
    mac-address=C8:C9:A3:70:50:67 server=dhcp-vlan40
add address=10.10.40.82 comment="bosch-washer: Washing Machine" mac-address=\
    48:26:4C:BC:C6:46 server=dhcp-vlan40
add address=10.10.40.83 comment="kitchen-button: Kitchen - Button" \
    mac-address=30:83:98:A9:F0:98 server=dhcp-vlan40
add address=10.10.40.84 comment=\
    "kitchen-water-monitor: Kitchen - Water Monitor" mac-address=\
    F0:F5:BD:76:FB:00 server=dhcp-vlan40
add address=10.10.40.85 comment="kitchen-dashboard: Kitchen - Dashboard" \
    mac-address=D4:8C:49:EF:60:18 server=dhcp-vlan40
add address=10.10.40.91 comment="HP Colour LaserJet" mac-address=\
    68:B5:99:3F:DB:48 server=dhcp-vlan40
add address=10.10.40.93 comment="PrusaMINI: Prusa MINI+" mac-address=\
    10:9C:70:0D:43:D5 server=dhcp-vlan40
add address=10.10.50.4 comment="W70B: Yealink W70B DECT base" mac-address=\
    24:9A:D8:51:DF:61 server=dhcp-vlan50
add address=10.10.50.11 comment="Maxim - Desk Phone" mac-address=\
    80:5E:C0:26:34:2C server=dhcp-vlan50
add address=10.10.50.12 comment=\
    "SIP-T41P: Workshop - Bench Phone (Yealink T41P)" mac-address=\
    00:15:65:B0:10:E6 server=dhcp-vlan50
add address=10.10.60.2 comment=\
    "axis-frontdoor: Spare Axis camera (old front door)" mac-address=\
    AC:CC:8E:C5:A3:CA server=dhcp-vlan60
add address=10.10.60.3 comment="axis-backgarden: Back Garden Camera" \
    mac-address=00:40:8C:C3:03:90 server=dhcp-vlan60
add address=10.10.70.11 comment="DXP-44-HD-4K-TARDIS: Extron HDMI Matrix" \
    mac-address=00:05:A6:13:EE:83 server=dhcp-vlan70
add address=10.10.70.19 comment="TSS-752-Maxim: Crestron TSS-752" \
    mac-address=00:10:7F:82:39:25 server=dhcp-vlan70
add address=10.10.70.20 comment="TSS-752-Lounge: Crestron TSS-752" \
    mac-address=00:10:7F:94:0C:DF server=dhcp-vlan70
add address=10.10.70.32 comment="Nvidia Shield TV" mac-address=\
    48:B0:2D:05:5F:0D server=dhcp-vlan70
add address=10.10.70.33 comment="HDHR-12420D7E: HDHomeRun" mac-address=\
    00:18:DD:24:20:D7 server=dhcp-vlan70
add address=10.10.80.2 comment="Maxim Lynx Aurora" mac-address=\
    00:1D:C1:10:34:8A server=dhcp-vlan80
add address=10.10.80.3 comment="Headphone AVIO" mac-address=00:1D:C1:50:A6:54 \
    server=dhcp-vlan80
add address=10.10.80.5 comment=\
    "Studio AVIO (Studio PC's USB Dante interface)" mac-address=\
    00:1D:C1:52:34:C8 server=dhcp-vlan80
add address=10.10.80.6 comment="BSS BLU-326DA (Dante)" mac-address=\
    00:0F:D4:01:E1:CC server=dhcp-vlan80
/ip dhcp-server network
add address=10.10.0.0/16 comment=\
    "VLAN 10 interim /16 (Phase C: 10.10.10.0/24)" dns-server=10.10.1.1 \
    domain=gambles.cc gateway=10.10.0.1 ntp-server=10.10.0.1
add address=10.10.40.0/24 comment=IoT dns-server=10.10.40.1 domain=gambles.cc \
    gateway=10.10.40.1 ntp-server=10.10.40.1
add address=10.10.50.0/24 comment=VoIP dns-server=10.10.50.1 domain=\
    gambles.cc gateway=10.10.50.1 ntp-server=10.10.50.1
add address=10.10.60.0/24 comment=Cameras dns-server=10.10.60.1 domain=\
    gambles.cc gateway=10.10.60.1 ntp-server=10.10.60.1
add address=10.10.70.0/24 comment="AV and TVs" dns-server=10.10.70.1 domain=\
    gambles.cc gateway=10.10.70.1 ntp-server=10.10.70.1
add address=10.10.80.0/24 comment="AoIP: no gateway, no DNS" dns-none=yes \
    ntp-none=yes
add address=10.10.98.0/24 comment=Guest dns-server=10.10.98.1 gateway=\
    10.10.98.1 ntp-server=10.10.98.1
add address=10.10.99.0/24 comment=Management dns-server=10.10.99.1 domain=\
    gambles.cc gateway=10.10.99.1 ntp-server=10.10.99.1
/ip dns
set allow-remote-requests=yes mdns-repeat-ifaces=vlan10,vlan70 servers=\
    10.10.1.1
/ip firewall address-list
add address=10.10.0.0/16 list=westwick
add address=10.11.0.0/16 list=poppycott
add address=10.10.250.2 comment="Your phone" list=roaming
add address=10.10.250.3 comment="Your laptop" list=roaming
add address=10.10.3.1 comment="MAXIM-JONNY (B1: 10.10.10.11)" list=admin
add address=10.10.3.4 comment="MAXIM-XPS (B1: 10.10.10.14)" list=admin
add address=10.10.1.1 comment="B2: 10.10.20.2" list=svc-adguard
add address=10.10.4.1 comment="B2: 10.10.20.5, add 10.10.40.5" list=svc-ha
add address=10.10.1.7 comment=\
    "B2: 10.10.20.4 (where Plex runs is to confirm)" list=svc-plex
add address=10.10.1.6 comment="B3: 10.10.30.2" list=svc-caddy-public
add address=10.10.1.8 comment="B3: 10.10.30.3" list=svc-wings
add address=10.10.2.1-10.10.2.3 comment="B4: 10.10.40.91-10.10.40.93" list=\
    svc-printers
add address=10.10.5.1 comment="B5: 10.10.50.2" list=svc-pbx
add address=10.10.7.3 comment="Crestron RMC4. B7: 10.10.70.3" list=\
    svc-crestron
add address=10.10.7.32 comment="Nvidia Shield. B7: 10.10.70.32" list=\
    svc-shield
add address=10.10.7.33 comment="HDHomeRun. B7: 10.10.70.33" list=svc-hdhr
add address=10.10.20.16 comment="Uptime Kuma, mktxp, Grafana (new)" list=\
    svc-monitor
add address=81.187.30.110-81.187.30.119 comment="A&A SIP" list=aa-sip
add address=90.155.3.0/24 comment="A&A SIP" list=aa-sip
add address=90.155.103.0/24 comment="A&A SIP" list=aa-sip
/ip firewall filter
add action=accept chain=input comment="Input: established" connection-state=\
    established,related,untracked
add action=drop chain=input connection-state=invalid
add action=accept chain=input protocol=icmp
add action=accept chain=input comment=WireGuard dst-port=51820 \
    in-interface-list=WAN protocol=udp
add action=accept chain=input comment="AoIP: DHCP only" dst-port=67 \
    in-interface=vlan80 protocol=udp
add action=drop chain=input in-interface=vlan80
add action=accept chain=input comment="DNS, DHCP, NTP" dst-port=53,67,123 \
    in-interface-list=LAN protocol=udp
add action=accept chain=input dst-port=53 in-interface-list=LAN protocol=tcp
add action=accept chain=input dst-port=53 in-interface=wg0 protocol=udp
add action=accept chain=input dst-port=53 in-interface=wg0 protocol=tcp
add action=accept chain=input comment="mDNS repeater: Trusted and AV" \
    dst-address=224.0.0.251 dst-port=5353 in-interface=vlan10 protocol=udp
add action=accept chain=input dst-address=224.0.0.251 dst-port=5353 \
    in-interface=vlan70 protocol=udp
add action=accept chain=input comment="Management: SSH, Winbox" dst-port=\
    22,8291 in-interface=vlan99 protocol=tcp
add action=accept chain=input dst-port=22,8291 protocol=tcp src-address-list=\
    roaming
add action=accept chain=input comment="Phase A and B only: remove in Phase C" \
    dst-port=22,8291 in-interface=vlan10 protocol=tcp
add action=accept chain=input comment="mktxp (read-only API user)" dst-port=\
    8729 protocol=tcp src-address-list=svc-monitor
add action=drop chain=input comment="Input: drop the rest"
add action=fasttrack-connection chain=forward comment="Forward: FastTrack" \
    connection-state=established,related
add action=accept chain=forward connection-state=\
    established,related,untracked
add action=drop chain=forward connection-state=invalid
add action=drop chain=forward comment="AoIP: nothing in or out" in-interface=\
    vlan80
add action=drop chain=forward out-interface=vlan80
add action=accept chain=forward comment=\
    "Port forwards, including NAT reflection" connection-nat-state=dstnat
add action=accept chain=forward comment=\
    "INTERIM: old network and Trusted reach everything, as today" \
    in-interface=vlan10
add action=accept chain=forward comment=\
    "INTERIM: Home Assistant to unmoved devices" out-interface=vlan10 \
    src-address-list=svc-ha
add action=accept chain=forward comment=\
    "INTERIM: Plex to the unmoved HDHomeRun" out-interface=vlan10 \
    src-address-list=svc-plex
add action=accept chain=forward comment=\
    "INTERIM: UniFi app to the AP and US-8 until B10" in-interface=vlan99 \
    out-interface=vlan10
add action=accept chain=forward comment="Trusted: internet" in-interface=\
    vlan10 out-interface-list=WAN
add action=accept chain=forward comment="Trusted: Services" in-interface=\
    vlan10 out-interface=vlan20
add action=accept chain=forward comment="Trusted: PBX web" dst-address-list=\
    svc-pbx dst-port=80,443 in-interface=vlan10 protocol=tcp
add action=accept chain=forward comment="Trusted: printers" dst-address-list=\
    svc-printers in-interface=vlan10
add action=accept chain=forward comment="Trusted: cast to the Shield" \
    dst-address-list=svc-shield dst-port=8008,8009,8443 in-interface=vlan10 \
    protocol=tcp
add action=accept chain=forward comment="Admin devices: Management" \
    out-interface=vlan99 src-address-list=admin
add action=accept chain=forward comment="Admin devices: Poppycott Management" \
    dst-address=10.11.99.0/24 src-address-list=admin
add action=accept chain=forward comment="Roaming: internet" \
    out-interface-list=WAN src-address-list=roaming
add action=accept chain=forward out-interface=vlan10 src-address-list=roaming
add action=accept chain=forward out-interface=vlan20 src-address-list=roaming
add action=accept chain=forward out-interface=vlan99 src-address-list=roaming
add action=accept chain=forward dst-address-list=svc-pbx dst-port=80,443 \
    protocol=tcp src-address-list=roaming
add action=accept chain=forward comment="Roaming: Poppycott" dst-address=\
    10.11.0.0/16 src-address-list=roaming
add action=accept chain=forward comment="Poppycott Trusted: Services" \
    in-interface=wg0 out-interface=vlan20 src-address=10.11.10.0/24
add action=accept chain=forward dst-address-list=svc-ha in-interface=wg0 \
    src-address=10.11.10.0/24
add action=accept chain=forward dst-address-list=svc-plex dst-port=32400 \
    in-interface=wg0 protocol=tcp src-address=10.11.10.0/24
add action=accept chain=forward dst-address-list=svc-pbx dst-port=80,443 \
    in-interface=wg0 protocol=tcp src-address=10.11.10.0/24
add action=accept chain=forward comment="Poppycott VoIP: SIP (5060) and RTP" \
    dst-address-list=svc-pbx dst-port=5060,10000-20000 in-interface=wg0 \
    protocol=udp src-address=10.11.50.0/24
add action=accept chain=forward comment="Monitoring: Poppycott Management" \
    dst-address=10.11.99.0/24 src-address-list=svc-monitor
add action=accept chain=forward comment=\
    "Poppycott router: gambles.cc lookups" dst-address-list=svc-adguard \
    dst-port=53 in-interface=wg0 protocol=udp src-address=10.0.255.2
add action=accept chain=forward dst-address-list=svc-adguard dst-port=53 \
    in-interface=wg0 protocol=tcp src-address=10.0.255.2
add action=accept chain=forward comment="Services: internet" in-interface=\
    vlan20 out-interface-list=WAN
add action=accept chain=forward comment="Home Assistant: Crestron CIP" \
    dst-address-list=svc-crestron dst-port=41794 protocol=tcp \
    src-address-list=svc-ha
add action=accept chain=forward comment="Plex: HDHomeRun" dst-address-list=\
    svc-hdhr src-address-list=svc-plex
add action=accept chain=forward comment=\
    "Frigate: cameras (narrow to svc-frigate once known)" dst-port=80,554 \
    in-interface=vlan20 out-interface=vlan60 protocol=tcp
add action=accept chain=forward comment="Monitoring: Management" \
    out-interface=vlan99 src-address-list=svc-monitor
add action=accept chain=forward comment="DMZ: internet" in-interface=vlan30 \
    out-interface-list=WAN
add action=accept chain=forward comment=\
    "IoT: internet (narrow per device later)" in-interface=vlan40 \
    out-interface-list=WAN
add action=accept chain=forward comment=\
    "IoT: MQTT, Slimproto, Music Assistant stream" dst-address-list=svc-ha \
    dst-port=1883,3483,8097 in-interface=vlan40 protocol=tcp
add action=accept chain=forward dst-address-list=svc-ha dst-port=3483 \
    in-interface=vlan40 protocol=udp
add action=accept chain=forward comment="VoIP: internet" in-interface=vlan50 \
    out-interface-list=WAN
add action=accept chain=forward comment="VoIP: PBX" dst-address-list=svc-pbx \
    in-interface=vlan50
add action=accept chain=forward comment="AV: internet" in-interface=vlan70 \
    out-interface-list=WAN
add action=accept chain=forward comment="AV: Plex" dst-address-list=svc-plex \
    dst-port=32400 in-interface=vlan70 protocol=tcp
add action=accept chain=forward comment="Guest: internet only" in-interface=\
    vlan98 out-interface-list=WAN
add action=accept chain=forward comment="Management: internet (updates)" \
    in-interface=vlan99 out-interface-list=WAN
add action=log chain=forward comment=\
    "Enable during step B4 to see what IoT devices still need" disabled=yes \
    in-interface=vlan40 log-prefix=IOT-DROP
add action=drop chain=forward comment="Forward: drop the rest"
/ip firewall mangle
add action=mark-connection chain=prerouting comment=\
    "NAT reflection: mark inside connections to the WAN address" \
    connection-state=new dst-address-list=wan-ip in-interface-list=!WAN \
    new-connection-mark=reflect
# pppoe-trooli not ready
add action=change-mss chain=forward comment="MSS: PPPoE" new-mss=\
    clamp-to-pmtu out-interface=pppoe-trooli protocol=tcp tcp-flags=syn
add action=change-mss chain=forward comment="MSS: WireGuard" new-mss=\
    clamp-to-pmtu out-interface=wg0 protocol=tcp tcp-flags=syn
add action=change-mss chain=forward in-interface=wg0 new-mss=clamp-to-pmtu \
    protocol=tcp tcp-flags=syn
/ip firewall nat
add action=masquerade chain=srcnat comment=Internet out-interface-list=WAN
add action=masquerade chain=srcnat comment="NAT reflection: until split DNS" \
    connection-mark=reflect
add action=dst-nat chain=dstnat comment=\
    "Caddy (svc-caddy-public). B3: 10.10.30.2" dst-address-list=wan-ip \
    dst-port=80,443 protocol=tcp to-addresses=10.10.1.6
add action=dst-nat chain=dstnat comment=\
    "Minecraft (svc-wings). B3: 10.10.30.3" dst-address-list=wan-ip dst-port=\
    25565-25575 protocol=tcp to-addresses=10.10.1.8
add action=dst-nat chain=dstnat comment=\
    "Minecraft (svc-wings). B3: 10.10.30.3" dst-address-list=wan-ip dst-port=\
    25565-25575 protocol=udp to-addresses=10.10.1.8
add action=dst-nat chain=dstnat comment=\
    "Factorio (svc-wings). B3: 10.10.30.3" dst-address-list=wan-ip dst-port=\
    34197-34207 protocol=udp to-addresses=10.10.1.8
add action=dst-nat chain=dstnat comment=\
    "A&A SIP and RTP (svc-pbx). B5: 10.10.50.2" dst-port=\
    5000-5099,10000-20000 in-interface-list=WAN protocol=udp \
    src-address-list=aa-sip to-addresses=10.10.5.1
add action=dst-nat chain=dstnat comment="Plex (svc-plex). B2: 10.10.20.4" \
    dst-address-list=wan-ip dst-port=32400 protocol=tcp to-addresses=\
    10.10.1.7
/ip firewall service-port
set sip disabled=yes
/ip route
add comment=Poppycott dst-address=10.11.0.0/16 gateway=wg0
/ip service
set ftp disabled=yes
set ssh available-from=10.10.99.0/24,10.10.250.0/24,10.10.0.0/16
set telnet disabled=yes
set www disabled=yes
set reverse-proxy disabled=yes
set winbox available-from=10.10.99.0/24,10.10.250.0/24,10.10.0.0/16
set api disabled=yes
set api-ssl disabled=yes
/ip ssh
set strong-crypto=yes
/system clock
set time-zone-autodetect=no time-zone-name=Europe/London
/system identity
set name=westwick-router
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
