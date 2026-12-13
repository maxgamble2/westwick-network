# Sources

- MikroTik CHR licence levels and speed caps: help.mikrotik.com, License Levels.
- RouterOS built-in mDNS repeater since 7.16: github.com/TheMickeyMike/docker-mdns-repeater-mikrotik README.
- RouterOS DNS adlist: manual.mikrotik.com, DNS (7.25).
- cs-routeros-bouncer: forum.mikrotik.com thread 273590 and jmrplens.github.io/cs-routeros-bouncer.
- Caddy CrowdSec bouncer with AppSec: crowdsec.net blog, Secure Caddy with CrowdSec.
- PPPoE single-core behaviour on RouterOS: forum.mikrotik.com threads 178191, 181049, 184144.
- RB5009 PPPoE at 2 Gbps: forum.mikrotik.com threads 178191 and 181842.
- hAP ax S specifications: help.mikrotik.com, hAP ax S (E62iUGS-2axD5axT).
- Dante on MikroTik switches with QoS from RouterOS 7.15: forum.mikrotik.com thread "Danteswitch".
- UniFi Pro AV guidance for Dante (IGMP snooping, querier, QoS on trunks): help.ui.com article 18125733726615.
- Supermicro X11SDV-4C-TP8F manual (LAN7/LAN8 are 10G SFP+): project document.
- RouterOS 7.24.7 as the current long-term release: forum.mikrotik.com, "7.24.7 [long-term] is released!" (thread 274639).
- RB5009 default L2 MTU of 1596 from 7.21.4: forum.mikrotik.com, "v7.21.4 [long-term] is released!" (thread 270024).
- PPPoE MTU and MRU above 1492: RFC 4638 (rfc-editor.org/rfc/rfc4638).
- RouterOS DNS adlists from 7.15, with `ssl-verify` on by default: manual.mikrotik.com, DNS and ip/dns/adlist (7.25); bgocloud.com, Configuring Adlists in MikroTik routers.
- Adlist cache sizing (about 6 MiB per 75 000 names), 4-hour refresh, 0.0.0.0 answers and unblocking by FWD entry: manual.mikrotik.com, DNS.
