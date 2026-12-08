"""Extract the current DHCP reservations from an OPNsense config backup.

The OPNsense backup holds secrets and is never committed. This script reads it from
wherever it is saved and writes only the reservations to csv/opnsense-reservations.csv,
which is the source of truth for the current (legacy) addressing.

Usage: python3 opnsense_reservations.py /path/to/config-opnsense.xml
"""
import csv, os, sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
src = sys.argv[1]
root = ET.parse(src).getroot()
lan = root.find("dhcpd/lan")
rows = []
for sm in lan.findall("staticmap"):
    g = lambda k: (sm.findtext(k) or "").strip()
    rows.append([g("mac").lower(), g("ipaddr"), g("hostname"), g("descr") or g("cid")])
rows.sort(key=lambda r: [int(x) for x in r[1].split(".")])
pools = [[lan.findtext("range/from"), lan.findtext("range/to"), "Main pool"]]
for p in lan.findall("pool"):
    pools.append([p.findtext("range/from"), p.findtext("range/to"), (p.findtext("descr") or "") + " (MAC prefix " + (p.findtext("mac_allow") or "") + ")"])

out = os.path.join(HERE, "csv", "opnsense-reservations.csv")
with open(out, "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["MAC address", "Old IP", "Hostname", "Description"])
    w.writerows(rows)
print(f"{len(rows)} reservations -> {out}")
print("Pools in the backup (not copied):", pools)
