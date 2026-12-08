# Westwick - CRS354 (TARDIS-SWITCH) - Phase A preparation only
# DRAFT, UNTESTED. Starts from config/exports/crs354-2026-11-24.rsc (RouterOS 7.21.3).
# Adds the RB5009 trunk on sfp-sfpplus2. Nothing else on the switch changes in Phase A;
# the full CRS354 config (names, IGMP, dead VLAN, management on 99) comes with Phase B and C.
#
# Apply in Safe Mode (Ctrl+X in the terminal, or the Safe Mode button in Winbox), so a mistake
# rolls back on its own if the session drops. Take an /export first and commit it.

# ================================================================ 1. RB5009 trunk on sfp-sfpplus2
/interface ethernet set [find default-name=sfp-sfpplus2] comment="ROUTER: RB5009 sfp-sfpplus1 (10G DAC)"
/interface bridge port add bridge=bridge interface=sfp-sfpplus2 frame-types=admit-only-vlan-tagged comment="ROUTER: RB5009"

# Every VLAN tagged to the RB5009. The lists repeat today's members, plus sfp-sfpplus2.
# sfp-sfpplus3 (CHR) is dropped from VLAN 10: it is not a bridge port.
/interface bridge vlan
set [find vlan-ids=10] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=20] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=30] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=40] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=50] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=60] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=70] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=80] tagged="bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2"
set [find vlan-ids=98] tagged="bridge,QSFP+ 1,sfp-sfpplus2"
set [find vlan-ids=99] tagged="bridge,QSFP+ 1,sfp-sfpplus2"

# Check: /interface bridge vlan print   (sfp-sfpplus2 in current-tagged once the DAC is in)

# ================================================================ 2. Optional: switch management address
# Today 10.10.0.2 is a /32 with no default route, so the switch cannot reach NTP or the
# update server. A /16 and a default route via 10.10.0.1 work with OPNsense now and with the
# RB5009 after the swap. Safe Mode on, then:
#   /ip address set [find address~"^10.10.0.2"] address=10.10.0.2/16 network=10.10.0.0
#   /ip route add gateway=10.10.0.1 comment="Interim: Phase C moves this to 10.10.99.1"
#   /ip dns set servers=10.10.1.1
#   /system ntp client set enabled=yes
#   /system ntp client servers add address=10.10.0.1
