"""Source of truth for the Westwick + Poppycott IP schedule. Writes CSVs."""
import csv, ipaddress, os, re

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "csv")
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- VLANs
VLANS = [
    # vlan, name, westwick, poppycott, dhcp pool, notes
    (10, "Trusted", True, True, ".101-.200", "PCs, laptops, phones. Reservations .2 to .99"),
    (20, "Services", True, False, "none", "Hypervisor guests: NAS, Home Assistant, Plex, Frigate, internal Caddy"),
    (30, "DMZ", True, False, "none", "Anything reachable from the internet"),
    (40, "IoT", True, True, ".101-.200", "Home Assistant has a second interface here"),
    (50, "VoIP", True, True, ".101-.200", "PBX, handsets, paging. Tagged on every switch"),
    (60, "Cameras", True, True, ".101-.200", "No internet. Frigate pulls RTSP"),
    (70, "AV", True, True, ".101-.200", "Crestron, BSS, Extron, TVs, Shield"),
    (80, "AoIP", True, False, ".101-.200", "Dante and AES67. DHCP with no gateway or DNS; router forwards nothing"),
    (98, "Guest", True, True, ".101-.200", "Internet only"),
    (99, "Management", True, True, ".101-.200", "Network gear, hypervisor, IPMI, UPS, PDU"),
]

def subnet(site, vlan):
    return f"10.{ {'Westwick': 10, 'Poppycott': 11}[site] }.{vlan}.0/24"

# ---------------------------------------------------------------- devices
# (site, vlan, host, hostname, description, location, mac, assignment, old_ip, status, notes)
# assignment: Gateway | Static | Reservation | Pool | DHCP (no gateway)
# status: Keep | Verify | New | Spare | TBC
D = []
def add(site, vlan, host, hostname, desc, loc="", mac="", assign="Reservation", old="", status="Keep", notes=""):
    D.append(dict(site=site, vlan=vlan, host=host, hostname=hostname, desc=desc, loc=loc,
                  mac=mac.lower(), assign=assign, old=old, status=status, notes=notes))

W = "Westwick"; P = "Poppycott"

# ---- 99 Management
add(W, 99, 1, "westwick-router", "Router: RB5009UG+S+IN (gateway)", "TARDIS", "", "Gateway", "10.10.0.1", "New", "Replaces OPNsense")
add(W, 99, 2, "ww-crs354", "Core switch: CRS354 (TARDIS switch)", "TARDIS", "", "Static", "10.10.0.2", "Verify", "Old schedule MAC f0:9f:c2:06:32:fa is a Ubiquiti address; take the MAC from the CRS354")
add(W, 99, 3, "ww-us8-studio", "Studio switch: UniFi US-8", "Studio", "70:a7:41:e5:87:28", "Static", "10.10.0.3", "Keep", "1G copper uplink on port 1. Port 2 STUDIO-PC, port 3 Studio Shelly Pro 4, port 8 Lounge presence sensor (PoE passthrough). IGMP snooping is off. Replace with a MikroTik CRS later")
add(W, 99, 4, "ww-css610-maxim", "Maxim switch: CSS610-8P-2S+", "Maxim's Room", "48:8f:5a:f3:fe:b8", "Static", "10.10.0.4", "Keep", "SFP+ uplink. SwOS: restrict web UI to VLAN 99")
add(W, 99, 5, "ww-u6pro-lounge", "Access point: UniFi U6 Pro", "Lounge", "f0:9f:c2:f3:1a:f3", "Static", "10.10.0.5", "Keep", "Port: native VLAN 99, tagged 10, 40, 98")
add(W, 99, 6, "ww-switch-attic", "Attic switch (future)", "Attic", "", "Static", "", "TBC", "Reserved")
add(W, 99, 11, "ww-pve", "New Proxmox host (Supermicro X11SDV), name TBC", "TARDIS", "", "Static", "", "New", "10G SFP+ to CRS354, tagged 20, 30, 40, 99")
add(W, 99, 12, "ww-pve-ipmi", "New Proxmox host: IPMI", "TARDIS", "", "Static", "", "New", "")
add(W, 99, 13, "beepboop", "BeepBoop (old Proxmox host, backups)", "TARDIS", "", "Static", "10.10.0.10", "Keep", "Retiring to backup duty")
add(W, 99, 14, "pdu", "Dell PDU", "TARDIS", "00:23:ae:e2:cc:42", "Static", "10.10.0.11", "Keep", "")
add(W, 99, 15, "ups", "TARDIS UPS (network card)", "TARDIS", "00:c0:b7:d6:ce:5e", "Static", "10.10.0.12", "Keep", "Feed NUT and Uptime Kuma")
add(W, 99, 21, "unifi", "UniFi Network application", "Proxmox (VM/LXC)", "bc:24:11:d6:56:ca", "Static", "10.10.0.13", "Keep", "Manages U6 Pro and US-8")

# ---- 10 Trusted
add(W, 10, 1, "westwick-router", "Gateway", "", "", "Gateway", "10.10.0.1", "New", "DHCP: router as DNS and NTP")
add(W, 10, 11, "MAXIM-JONNY", "Workstation", "Maxim's Room", "04:42:1a:eb:6e:95", old="10.10.3.1", notes="RME Digiface Dante is its own AoIP device. Parsec/NoMachine forwards dropped at the router swap: use over WireGuard")
add(W, 10, 12, "MAXIM-GEOFF", "Workstation", "Maxim's Room", "1c:87:2c:46:e2:92", old="10.10.3.2", notes="Runs DVS: second NIC in VLAN 80")
add(W, 10, 13, "MAXIM-PHOENIX", "Workstation", "Maxim's Room", "9c:bf:0d:00:41:23", old="10.10.3.3", status="Verify", notes="Laptop, Ethernet adapter (OPNsense MAC). Wi-Fi is 10.10.10.16")
add(W, 10, 16, "MAXIM-PHOENIX-WIFI", "MAXIM-PHOENIX laptop, Wi-Fi", "Maxim's Room", "14:ac:60:29:87:cf", status="New", notes="In Poppycott's westwick-admin list")
add(W, 10, 14, "MAXIM-XPS", "Laptop", "Maxim's Room", "9c:b6:d0:f2:7d:6b", old="10.10.3.4")
add(W, 10, 15, "MAXIM-MAC-MINI", "Mac mini", "Maxim's Room", "a8:20:66:1e:00:5d", old="10.10.3.5")
add(W, 10, 21, "STUDIO-PC", "Workstation", "Studio", "74:d0:2b:9e:71:38", old="10.10.3.11", notes="USB Dante interface is its own AoIP device")
add(W, 10, 22, "WORKSHOP-PC", "Workstation", "Workshop", "78:2b:cb:a5:54:f5", old="10.10.3.12", notes="Runs DVS: second NIC in VLAN 80. Home run to CRS354")
add(W, 10, 23, "LOUNGE-PC", "Workstation", "Lounge", "18:66:da:3c:4c:b7", old="10.10.3.13", notes="Runs DVS: second NIC in VLAN 80. Home run to CRS354")
add(W, 10, 31, "MICHAEL-LENOVO", "Laptop", "", "c0:3c:59:00:58:f7", old="10.10.3.14", status="Verify", notes="Marked not configured in 2024 schedule")
add(W, 10, 32, "Corinas-iPad", "Tablet", "", "f4:81:c4:a3:14:80", old="10.10.3.15", status="Verify")
add(W, 10, 41, "LEWIS-DESKTOP", "Guest desktop", "", "60:a4:4c:cf:4b:84", old="10.10.3.101")
add(W, 10, 42, "GEORGE-DESKTOP", "Guest desktop", "", "78:24:af:9a:4c:a5", old="10.10.3.102")

# ---- 20 Services
add(W, 20, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New")
add(W, 20, 2, "dns", "DNS resolver / ad blocking", "Proxmox", "bc:24:11:fe:92:0e", "Static", "10.10.1.1", "TBC", "AdGuard Home, to be retired: the router's own resolver with adlists replaces it at step B2")
add(W, 20, 3, "storage", "TrueNAS", "Proxmox (VM)", "bc:24:11:e2:16:19", "Static", "10.10.1.2", "Keep", "")
add(W, 20, 4, "plex", "Plex Media Server", "GPU Docker host", "", "Static", "10.10.1.7", "Keep", "Runs in Docker on the GPU host (confirmed 13 December 2026); 10.10.1.3 does not answer on 32400. LAN networks set to 10.0.0.0/8")
add(W, 20, 5, "ha", "Home Assistant (+ Music Assistant)", "Proxmox (VM)", "02:ea:61:fa:8c:fe", "Static", "10.10.4.1", "Keep", "Second interface 10.10.40.5. Set Music Assistant stream IP to the IoT address")
add(W, 20, 6, "zwave", "Z-Wave JS UI", "Proxmox (LXC)", "", "Static", "10.10.4.5", "Keep", "")
add(W, 20, 7, "frigate", "Frigate NVR", "Proxmox", "", "Static", "", "New", "Location TBC. Rule: Frigate to Cameras, RTSP and HTTP")
add(W, 20, 11, "docker", "Docker host (internal)", "Proxmox (VM)", "bc:24:11:e9:04:0a", "Static", "10.10.1.6", "Keep", "Portainer, OpenSpeedTest. Public containers move to DMZ")
add(W, 20, 12, "gpu", "GPU Docker host", "Proxmox (VM)", "", "Static", "10.10.1.7", "Keep", "")
add(W, 20, 13, "caddy-int", "Internal Caddy", "Proxmox", "", "Static", "", "New", "Wildcard cert by DNS challenge")
add(W, 20, 14, "wiki", "Wiki", "Proxmox (LXC)", "", "Static", "10.10.1.15", "Keep", "")
add(W, 20, 16, "monitor", "Uptime Kuma, Prometheus/mktxp, Grafana", "Proxmox", "", "Static", "", "TBC", "Allowed to Management for polling")

# ---- 30 DMZ
add(W, 30, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New")
add(W, 30, 2, "dmz-docker", "Public Docker host", "Proxmox (VM)", "", "Static", "10.10.1.6", "New", "Public Caddy (80/443), Authentik, Shlink, Pelican Panel, Stalwart. CrowdSec bouncer in Caddy")
add(W, 30, 3, "wings", "Pelican Wings game server", "Proxmox (LXC)", "", "Static", "10.10.1.8", "Keep", "Minecraft TCP/UDP 25565-25575, Factorio UDP 34197-34207")

# ---- 40 IoT
add(W, 40, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New")
add(W, 40, 2, "frontporch-rpi", "Front Porch RPi", "Front Porch", "b8:27:eb:22:ab:06", "Static", "10.10.4.2", "Verify", "Schedule only")
add(W, 40, 5, "ha", "Home Assistant: IoT interface", "Proxmox (VM)", "", "Static", "", "New", "Second NIC of 10.10.20.5")
add(W, 40, 6, "shelly-em3-1", "Shelly EM3 (1)", "Dylan", "c8:2b:96:11:4d:60", old="10.10.4.6")
add(W, 40, 7, "shellypro3em", "Shelly Pro 3EM", "Workshop", "2c:bc:bb:a6:3c:fb", old="10.10.4.7")
add(W, 40, 8, "SLZB-06", "Zigbee Coordinator (SLZB-06)", "", "82:b5:4e:57:92:80", old="10.10.4.8", notes="OPNsense MAC; 2024 schedule had 14:2b:2f:da:bc:4b")
add(W, 40, 9, "dali", "DALI gateway", "", "", "Static", "10.10.4.9", "Verify", "Schedule only, no MAC")
add(W, 40, 11, "", "Master Bedroom - Google Nest Hub", "Master Bedroom", "1c:f2:9a:44:47:68", old="10.10.4.11", notes="Voice/HA only; no casting from Trusted")
add(W, 40, 12, "", "Maxim - Google Nest Hub", "Maxim's Room", "d8:eb:46:89:9e:c4", old="10.10.4.12")
add(W, 40, 13, "", "Kitchen - Google Nest Hub", "Kitchen", "1c:f2:9a:3e:72:36", old="10.10.4.13")
add(W, 40, 14, "", "Lounge - Google Nest Hub", "Lounge", "1c:f2:9a:43:98:91", old="10.10.4.14")
add(W, 40, 15, "", "Study - Google Nest Mini", "Study", "d4:f5:47:a0:5f:3f", old="10.10.4.15")
add(W, 40, 16, "", "Workshop - Google Nest Mini", "Workshop", "7c:d9:5c:1f:e6:2d", old="10.10.4.16")
add(W, 40, 3, "atios", "ATIOS Smartcore", "Loft Cabinet", "d0:17:b7:01:39:54", "Static", "10.10.4.3", "Verify", "Static on device. MAC from the UniFi export (Wi-Fi)")
add(W, 40, 4, "ems-esp", "EMS ESP (boiler)", "Kitchen", "28:05:a5:50:fc:5c", "Static", "10.10.4.4", "Verify", "Static on device. MAC from the UniFi export (Wi-Fi)")
add(W, 40, 21, "E1EXD1XD3-E35122", "EV Charger", "", "52:88:35:e3:51:22", old="10.10.4.21", notes="OPNsense hands it DNS 1.1.1.1 and 8.8.8.8")
add(W, 40, 22, "ENC28J38C9E4", "Doorbell Arduino", "Workshop", "42:55:5e:38:c9:e4", old="10.10.4.22")
add(W, 40, 23, "westwick-doorbell", "Westwick Doorbell", "Workshop", "a0:b7:65:cc:94:d7", "Static", "10.10.4.23", "Keep", "Static on device: change on the device. CRS354 ether1, PoE forced on at high voltage (needed by the doorbell)")
add(W, 40, 24, "squeezelite-westwick", "Westwick Hifi ESP32 (Squeezelite)", "TARDIS", "8c:4f:00:60:13:57", old="", notes="Moved from AV so it reaches Music Assistant on its own subnet. Not reserved in OPNsense; 2024 schedule had 10.10.7.37")
add(W, 40, 31, "maxim-fan", "Maxim - Ceiling Fan Sonoff", "Maxim's Room", "d8:f1:5b:8d:9d:93", old="10.10.4.31")
add(W, 40, 32, "maxim-shelf", "Maxim - Shelf Lights Sonoff", "Maxim's Room", "80:7d:3a:68:7c:40", old="10.10.4.32")
add(W, 40, 33, "maxim-dashboard", "Maxim - Dashboard", "Maxim's Room", "44:1b:f6:c0:09:2c", old="10.10.4.33")
add(W, 40, 34, "airdot-d76df8", "Maxim - Climate", "Maxim's Room", "14:c1:9f:d7:6d:f8", old="10.10.4.34")
add(W, 40, 35, "maxim_voice", "Maxim - Voice", "Maxim's Room", "20:f8:3b:09:75:01", old="10.10.4.35")
add(W, 40, 41, "LOUNGE-LED", "Lounge - Telegraph LEDs", "Lounge", "78:42:1c:6b:7c:44", old="10.10.4.41")
add(W, 40, 42, "LOUNGE-TV", "Lounge - TV LEDs", "Lounge", "c4:de:e2:b2:d4:ff", old="10.10.4.42")
add(W, 40, 43, "shellyplusht-08b61fcebdf8", "Lounge - Shelly Plus HT", "Lounge", "08:b6:1f:ce:bd:f8", old="10.10.4.43")
add(W, 40, 44, "e1-pro-multi-sense-867e7c", "Lounge - Presence", "Lounge", "80:f1:b2:86:7e:7f", old="10.10.4.44")
add(W, 40, 51, "", "Studio - Shelly Pro 4", "Studio", "94:b9:7e:c0:72:bf", old="10.10.4.51")
add(W, 40, 52, "", "Workbench - Shelly 2.5", "Workshop", "bc:dd:c2:77:4f:f5", old="10.10.4.52")
add(W, 40, 61, "frontdoor", "Front Door Switch", "Front Porch", "dc:4f:22:c6:9a:61", old="10.10.4.61")
add(W, 40, 71, "shellyplusht-08b61fcb6f1c", "South Porch - Shelly Plus HT", "South Porch", "08:b6:1f:cb:6f:1c", old="10.10.4.71")
add(W, 40, 81, "KITCHEN-EM3", "Shelly EM3 - Cooker / Oven", "Kitchen", "c8:c9:a3:70:50:67", old="10.10.4.81")
add(W, 40, 82, "bosch-washer", "Washing Machine", "Kitchen", "48:26:4c:bc:c6:46", old="10.10.4.82")
add(W, 40, 83, "kitchen-button", "Kitchen - Button", "Kitchen", "30:83:98:a9:f0:98", old="10.10.4.83")
add(W, 40, 84, "kitchen-water-monitor", "Kitchen - Water Monitor", "Kitchen", "f0:f5:bd:76:fb:00", old="10.10.4.84")
add(W, 40, 85, "kitchen-dashboard", "Kitchen - Dashboard", "Kitchen", "d4:8c:49:ef:60:18", old="10.10.4.85")
add(W, 40, 91, "", "HP Colour LaserJet", "", "68:b5:99:3f:db:48", old="10.10.2.1", notes="Printer: Trusted allowed via address list")
add(W, 40, 92, "", "Zebra ZM400", "", "", "Static", "10.10.2.2", "Verify", "Printer. Static on device")
add(W, 40, 93, "PrusaMINI", "Prusa MINI+", "", "10:9c:70:0d:43:d5", old="10.10.2.3", notes="Printer")

# ---- 50 VoIP
add(W, 50, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New")
add(W, 50, 2, "pbx", "FreePBX", "Proxmox (VM)", "", "Static", "10.10.5.1", "Keep", "A&A SIP: UDP 5000-5099 and 10000-20000 from A&A ranges only. Trusted may reach web UI")
add(W, 50, 3, "", "SNOM PA1+ paging", "TARDIS", "", "Static", "10.10.5.2", "Keep", "Static on device")
add(W, 50, 4, "W70B", "Yealink W70B DECT base", "Study", "24:9a:d8:51:df:61", old="10.10.5.3")
add(W, 50, 11, "", "Maxim - Desk Phone", "Maxim's Room", "80:5e:c0:26:34:2c", old="10.10.5.11")
add(W, 50, 12, "SIP-T41P", "Workshop - Bench Phone (Yealink T41P)", "Workshop", "00:15:65:b0:10:e6", old="10.10.5.12")

# ---- 60 Cameras
add(W, 60, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New", "No internet for this VLAN")
add(W, 60, 2, "axis-frontdoor", "Spare Axis camera (old front door)", "", "ac:cc:8e:c5:a3:ca", old="", status="Spare", notes="Retired from front door; may be reused. Not reserved in OPNsense; 2024 schedule had 10.10.6.2")
add(W, 60, 3, "axis-backgarden", "Back Garden Camera", "Back Garden", "00:40:8c:c3:03:90", old="10.10.6.3")
add(W, 60, 11, "", "Front Door Camera (replacement)", "Front Door", "", old="", status="Verify", notes="MAC from ARP export. Not reserved in OPNsense; 2024 schedule had 10.10.6.11")

# ---- 70 AV
add(W, 70, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New")
add(W, 70, 2, "", "BSS BLU-326DA (control)", "TARDIS", "", "Static", "10.10.7.2", "Keep", "Static on device")
add(W, 70, 3, "", "Crestron RMC4", "TARDIS", "00:10:7f:83:22:9e", "Static", "10.10.7.3", "Keep", "HA reaches it on CIP TCP 41794. Program holds BLU/Extron IPs: update when readdressing")
add(W, 70, 4, "", "BSS BLU-800", "TARDIS", "", "Static", "10.10.7.1", "Keep", "Moved from .1 (now the gateway). Static on device")
add(W, 70, 10, "CEN-GWEXER-C0CCC9", "Crestron CEN-ERFGW-POE", "TARDIS", "00:10:7f:c0:cc:c9", "Static", "10.10.7.10", "Keep", "")
add(W, 70, 11, "DXP-44-HD-4K-TARDIS", "Extron HDMI Matrix", "TARDIS", "00:05:a6:13:ee:83", old="10.10.7.11")
add(W, 70, 19, "TSS-752-Maxim", "Crestron TSS-752", "Maxim's Room", "00:10:7f:82:39:25", old="10.10.7.19", notes="OPNsense MAC")
add(W, 70, 20, "TSS-752-Lounge", "Crestron TSS-752", "Lounge", "00:10:7f:94:0c:df", old="10.10.7.20")
add(W, 70, 21, "", "Crestron TSS-752 (spare)", "Spare", "", "Static", "10.10.7.21", "Spare", "")
add(W, 70, 22, "", "Front Porch TSS", "Front Porch", "", "Static", "10.10.7.22", "TBC", "Not yet configured")
add(W, 70, 32, "", "Nvidia Shield TV", "Lounge", "48:b0:2d:05:5f:0d", old="10.10.7.32", notes="Only cast target. mDNS repeated to Trusted; Trusted may cast to it; it may reach Plex")
add(W, 70, 33, "HDHR-12420D7E", "HDHomeRun", "Lounge", "00:18:dd:24:20:d7", old="10.10.7.33", notes="Plex may reach it")
add(W, 70, 34, "", "Master Bedroom - Samsung Frame", "Master Bedroom", "", old="", status="Verify", notes="Replaces Google TV dongle. MAC from ARP export. Not a cast target for now")

# ---- 80 AoIP
add(W, 80, 1, "westwick-router", "Router (DHCP only, no gateway handed out)", "", "", "Static", "", "New", "Forwarding from VLAN 80 dropped. IGMP querier on CRS354")
add(W, 80, 2, "", "Maxim Lynx Aurora", "Maxim's Room", "00:1d:c1:10:34:8a", "DHCP (no gateway)", "10.10.8.2", "Keep")
add(W, 80, 3, "", "Headphone AVIO", "TARDIS", "00:1d:c1:50:a6:54", "DHCP (no gateway)", "10.10.8.3", "Keep")
add(W, 80, 5, "", "Studio AVIO (Studio PC's USB Dante interface)", "Studio", "00:1d:c1:52:34:c8", "DHCP (no gateway)", "10.10.8.5", "Verify", "Confirm this is the Studio PC's USB interface. Separate AoIP cable to studio planned")
add(W, 80, 6, "", "BSS BLU-326DA (Dante)", "TARDIS", "00:0f:d4:01:e1:cc", "DHCP (no gateway)", "10.10.8.1", "Keep", "Moved from .1")
add(W, 80, 7, "", "MAXIM-JONNY: RME Digiface Dante", "Maxim's Room", "", "DHCP (no gateway)", "", "New", "MAC TBC")
add(W, 80, 21, "MAXIM-GEOFF-DVS", "MAXIM-GEOFF: DVS NIC", "Maxim's Room", "", "DHCP (no gateway)", "", "New", "Second NIC. May move to AES67")
add(W, 80, 22, "WORKSHOP-PC-DVS", "WORKSHOP-PC: DVS NIC", "Workshop", "", "DHCP (no gateway)", "", "New", "Second NIC. May move to AES67")
add(W, 80, 23, "LOUNGE-PC-DVS", "LOUNGE-PC: DVS NIC", "Lounge", "", "DHCP (no gateway)", "", "New", "Second NIC. May move to AES67")

# ---- 98 Guest / VPN
add(W, 98, 1, "westwick-router", "Gateway", "", "", "Gateway", "", "New", "Internet only; blocked from 10.0.0.0/8")

# ---- Poppycott
add(P, 99, 1, "poppycott-router", "Router + AP: hAP ax S (gateway)", "", "", "Gateway", "", "New", "WireGuard spoke to Westwick. Tunnel MTU 1432")
add(P, 10, 1, "poppycott-router", "Gateway", "", "", "Gateway", "", "New", "Everything at home: Wi-Fi, and ether2 to a switch for the TV, streamers and Home Assistant")
add(P, 10, 11, "Samsung", "Poppycott TV", "", "a0:d7:f3:65:3a:24", "Reservation", "", "New", "Wired to the ether2 switch; will not join the WPA2/WPA3 Wi-Fi")
add(P, 40, 1, "poppycott-router", "Gateway", "", "", "Gateway", "", "New", "Created empty for future IoT")
add(P, 50, 1, "poppycott-router", "Gateway", "", "", "Gateway", "", "New", "Queue VoIP first on the 20 Mbps upload")
add(P, 50, 11, "SIP-T41P", "Poppycott phone: Yealink T41P", "", "00:15:65:b0:0a:5a", "Reservation", "", "New", "Registers to the PBX over the tunnel (10.10.5.1 until B5, then 10.10.50.2). ether4, own power adapter")
add(P, 60, 1, "poppycott-router", "Gateway", "", "", "Gateway", "", "New", "Created empty for future cameras")
add(P, 70, 1, "poppycott-router", "Gateway", "", "", "Gateway", "", "New", "Created empty, for a larger router or managed switch later")
add(P, 98, 1, "poppycott-router", "Gateway", "", "", "Gateway", "", "New", "Internet only")

# ---------------------------------------------------------------- tunnels
TUNNELS = [
    ("WireGuard site-to-site", "10.0.255.1/30", "Westwick RB5009", "Hub. Listens on UDP 51820 at the static Trooli IP"),
    ("WireGuard site-to-site", "10.0.255.2/30", "Poppycott hAP ax S", "Spoke. Routes 10.0.0.0/8 into the tunnel"),
    ("WireGuard roaming", "10.10.250.1/24", "Westwick RB5009", "Roaming interface"),
    ("WireGuard roaming", "10.10.250.2/32", "Your phone", "Trusted + Management access"),
    ("WireGuard roaming", "10.10.250.3/32", "Your laptop", "Trusted + Management access"),
]

# ---------------------------------------------------------------- published services
PUBLISHED = [
    # service, proto, wan ports, target, source, status, notes
    ("Public Caddy (websites, Shlink, Authentik, Pelican Panel)", "TCP", "80, 443", "10.10.30.2", "Any", "Keep", "Was the Docker host 10.10.1.6. Add UDP 443 if using HTTP/3"),
    ("Minecraft (Pelican Wings)", "TCP/UDP", "25565-25575", "10.10.30.3", "Any", "Keep", ""),
    ("Factorio (Pelican Wings)", "UDP", "34197-34207", "10.10.30.3", "Any", "Keep", ""),
    ("A&A SIP and RTP", "UDP", "5000-5099, 10000-20000", "10.10.50.2", "81.187.30.110-119, 90.155.3.0/24, 90.155.103.0/24", "Keep", "Address list aa-sip"),
    ("WireGuard", "UDP", "51820", "RB5009 (input)", "Any", "New", "Site-to-site and roaming"),
    ("Stalwart SMTP", "TCP", "25", "10.10.30.2", "Any", "TBC", "Not running. Test whether Trooli allows port 25 first"),
    ("Plex", "TCP", "32400", "10.10.20.4", "Any", "TBC", "Decide: keep forward, WireGuard only, or via public Caddy"),
    ("Parsec to MAXIM-JONNY", "UDP", "8000-8010", "", "Any", "Retire", "Dropped at the router swap; use over WireGuard"),
    ("NoMachine to MAXIM-JONNY", "TCP/UDP", "4000", "", "Any", "Retire", "Dropped at the router swap; use over WireGuard"),
    ("OpenVPN", "UDP", "1194", "", "Any", "Retire", "Replaced by WireGuard"),
]

# ---------------------------------------------------------------- retired
RETIRED = [
    ("OPNsense router", "10.10.0.1", "", "Replaced by RB5009. Keep on standby until cutover is proven"),
    ("Zestwick iDRAC", "10.10.0.14", "f0:1f:af:f0:3a:cb", "Server retired"),
    ("Maxim - Chromecast Audio", "10.10.7.28", "54:60:09:f6:72:2a", "Legacy; Music Assistant replaces it"),
    ("Bathroom - Chromecast Audio", "10.10.7.29", "54:60:09:e5:0d:a2", "Legacy"),
    ("Kitchen - Chromecast Audio", "10.10.7.30", "54:60:09:ed:d7:9a", "Legacy"),
    ("Everywhere - Chromecast Audio", "10.10.7.31", "54:60:09:e1:fb:92", "Legacy"),
    ("Master Bedroom - Google TV", "10.10.7.34", "38:86:f7:50:9f:58", "Dongle removed"),
    ("openHAB Dante interface", "10.10.8.4", "00:1d:c1:80:ac:cc", "openHAB gone. Hardware could be reused in VLAN 80"),
    ("Nginx Proxy Manager", "10.10.1.4", "", "Old wildcard DNS target, already disabled"),
    ("Old UniFi TARDIS switch MAC", "10.10.0.2", "f0:9f:c2:06:32:fa", "TARDIS switch is now the CRS354"),
    ("Dante DHCP pool by MAC prefix", "10.10.8.101-254", "00:1d:c1", "Replaced by VLAN 80"),
    ("iVentoy PXE server", "10.10.1.9", "", "No longer exists; PXE boot options are not copied to the RB5009"),
    ("Philips Hue Hub", "10.10.4.3", "00:17:88:29:71:ff", "Retired; OPNsense reservation not carried over"),
    ("Hive Heating Hub", "10.10.4.4", "00:1c:2b:2d:f1:19", "Retired; OPNsense reservation not carried over"),
    ("Static IP Guests range", "10.10.3.101+", "", "Lewis and George move into Trusted"),
]

# ---------------------------------------------------------------- build + checks
rows = []
seen = {}
for d in D:
    net = ipaddress.ip_network(subnet(d["site"], d["vlan"]))
    ip = net.network_address + d["host"]
    key = str(ip)
    assert key not in seen, f"duplicate {key}: {seen[key]} / {d['desc']}"
    seen[key] = d["desc"]
    assert 1 <= d["host"] <= 99, f"{key} outside reservation range"
    if d["mac"]:
        assert re.fullmatch(r"([0-9a-f]{2}:){5}[0-9a-f]{2}", d["mac"]), d["mac"]
    vname = dict((v[0], v[1]) for v in VLANS)[d["vlan"]]
    rows.append([d["site"], d["vlan"], vname, key, d["hostname"], d["desc"], d["loc"], d["mac"],
                 d["assign"], d["old"], d["status"], d["notes"]])

macs = [r[7] for r in rows if r[7]]
dups = {m for m in macs if macs.count(m) > 1}
assert not dups, dups

HDR = ["Site", "VLAN", "VLAN name", "IP address", "Hostname", "Description", "Location", "MAC address",
       "Assignment", "Old IP", "Status", "Notes"]

def write(name, header, data):
    with open(os.path.join(OUT, name), "w", newline="") as f:
        w = csv.writer(f); w.writerow(header); w.writerows(data)

vlan_rows = []
for v, name, ww, pc, pool, notes in VLANS:
    vlan_rows.append([v, name, subnet("Westwick", v) if ww else "", subnet("Poppycott", v) if pc else "",
                      ".1", pool, notes])
write("vlans.csv", ["VLAN", "Name", "Westwick", "Poppycott", "Gateway", "DHCP pool", "Notes"], vlan_rows)
write("westwick.csv", HDR, [r for r in rows if r[0] == "Westwick"])
write("poppycott.csv", HDR, [r for r in rows if r[0] == "Poppycott"])
write("tunnels.csv", ["Link", "Address", "Device", "Notes"], TUNNELS)
write("published.csv", ["Service", "Protocol", "WAN ports", "Target", "Allowed source", "Status", "Notes"], PUBLISHED)
write("retired.csv", ["Item", "Old IP", "MAC", "Notes"], RETIRED)
print("rows", len(rows), "westwick", sum(r[0] == "Westwick" for r in rows))
