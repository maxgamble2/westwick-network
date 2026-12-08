# 2026-11-24 00:43:36 by RouterOS 7.21.3
# software id = RZ48-ZYE0
#
# model = CRS354-48P-4S+2Q+
# serial number = HK60AJFHD2D
/interface bridge
add frame-types=admit-only-vlan-tagged name=bridge pvid=99 vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] poe-out=forced-on poe-voltage=high
set [ find default-name=ether49 ] comment=MGMT
set [ find default-name=qsfpplus1-1 ] comment=BeepBoop
set [ find default-name=sfp-sfpplus1 ] comment=MAXIM
set [ find default-name=sfp-sfpplus3 ] comment=CHR
/interface vlan
add interface=bridge l3-hw-offloading=no name=LAN vlan-id=10
add interface=bridge l3-hw-offloading=no name=MGMT vlan-id=99
/interface bonding
add mode=802.3ad name="QSFP+ 1" slaves=\
    qsfpplus1-1,qsfpplus1-2,qsfpplus1-3,qsfpplus1-4
add mode=802.3ad name="QSFP+ 2" slaves=\
    qsfpplus2-1,qsfpplus2-2,qsfpplus2-3,qsfpplus2-4
/interface bridge port
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether49 pvid=99
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether1 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether2 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether3 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether4 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether5 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether6 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether7 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether8 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether9 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether10 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether11 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether12 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether13 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether14 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether15 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether16 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether17 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether18 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether19 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether20 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether21 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether22 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether23 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether24 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether25 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether26 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether27 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether28 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether29 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether30 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether31 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether32 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether33 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether34 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether35 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether36 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether37 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether38 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether39 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether40 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether41 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether42 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether43 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether44 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether45 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether46 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether47 pvid=10
add bridge=bridge frame-types=admit-only-untagged-and-priority-tagged \
    interface=ether48 pvid=10
add bridge=bridge comment=BeepBoop frame-types=admit-only-vlan-tagged \
    interface="QSFP+ 1"
add bridge=bridge comment=ROUTER frame-types=\
    admit-only-untagged-and-priority-tagged interface=sfp-sfpplus4 pvid=10
add bridge=bridge comment=MAXIM frame-types=admit-only-vlan-tagged interface=\
    sfp-sfpplus1
/ip neighbor discovery-settings
set discover-interface-list=!dynamic
/interface bridge vlan
add bridge=bridge comment=MGMT tagged="bridge,QSFP+ 1" untagged=ether49 \
    vlan-ids=99
add bridge=bridge comment=Devices tagged="bridge,QSFP+ 1,sfp-sfpplus1" \
    vlan-ids=20
add bridge=bridge comment=Workstations tagged="bridge,QSFP+ 1,sfp-sfpplus1" \
    vlan-ids=30
add bridge=bridge comment=IoT tagged="bridge,QSFP+ 1,sfp-sfpplus1" vlan-ids=\
    40
add bridge=bridge comment=VoIP tagged="bridge,QSFP+ 1,sfp-sfpplus1" vlan-ids=\
    50
add bridge=bridge comment=CCTV tagged="bridge,QSFP+ 1,sfp-sfpplus1" vlan-ids=\
    60
add bridge=bridge comment=AV tagged="bridge,QSFP+ 1,sfp-sfpplus1" vlan-ids=70
add bridge=bridge comment=Dante tagged="bridge,QSFP+ 1,sfp-sfpplus1" \
    vlan-ids=80
# sfp-sfpplus3 not a bridge port
add bridge=bridge comment=LAN tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus3" untagged="ether1,ether2,ether3,\
    ether4,ether5,ether6,ether7,ether8,ether9,ether10,ether11,ether12,ether13,\
    ether14,ether15,ether16,ether17,ether18,ether19,ether20,ether21,ether22,et\
    her23,ether24,ether25,ether26,ether27,ether28,ether29,ether30,ether31,ethe\
    r32,ether33,ether34,ether35,ether36,ether37,ether38,ether39,ether40,ether4\
    1,ether42,ether43,ether44,ether45,ether46,ether47,ether48,sfp-sfpplus4" \
    vlan-ids=10
add bridge=bridge comment=Guest tagged="bridge,QSFP+ 1" vlan-ids=98
/ip address
add address=10.99.0.2 comment=MGMT interface=MGMT network=10.99.0.0
add address=10.10.0.2 comment=LAN interface=LAN network=10.10.0.0
/system identity
set name=TARDIS-SWITCH
/system routerboard settings
set enter-setup-on=delete-key
