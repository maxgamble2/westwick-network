# 2026-11-24 01:13:14 by RouterOS 7.21.3
# software id = RZ48-ZYE0
#
# model = CRS354-48P-4S+2Q+
# serial number = HK60AJFHD2D
/interface bridge vlan
add bridge=bridge comment=MGMT tagged="bridge,QSFP+ 1,sfp-sfpplus2" untagged=\
    ether49 vlan-ids=99
add bridge=bridge comment=Devices tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=20
add bridge=bridge comment=Workstations tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=30
add bridge=bridge comment=IoT tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=40
add bridge=bridge comment=VoIP tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=50
add bridge=bridge comment=CCTV tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=60
add bridge=bridge comment=AV tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=70
add bridge=bridge comment=Dante tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" vlan-ids=80
add bridge=bridge comment=LAN tagged=\
    "bridge,QSFP+ 1,sfp-sfpplus1,sfp-sfpplus2" untagged="ether1,ether2,ether3,\
    ether4,ether5,ether6,ether7,ether8,ether9,ether10,ether11,ether12,ether13,\
    ether14,ether15,ether16,ether17,ether18,ether19,ether20,ether21,ether22,et\
    her23,ether24,ether25,ether26,ether27,ether28,ether29,ether30,ether31,ethe\
    r32,ether33,ether34,ether35,ether36,ether37,ether38,ether39,ether40,ether4\
    1,ether42,ether43,ether44,ether45,ether46,ether47,ether48,sfp-sfpplus4" \
    vlan-ids=10
add bridge=bridge comment=Guest tagged="bridge,QSFP+ 1,sfp-sfpplus2" \
    vlan-ids=98
