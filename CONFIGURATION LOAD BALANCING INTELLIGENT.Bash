############################################
# INTERFACES
# ether1 = WAN1 (STAFF/ADMIN)
# ether6 = WAN2 (GUEST)
############################################

############################################
# DHCP CLIENT WAN
############################################
/ip dhcp-client
add interface=ether1 add-default-route=no use-peer-dns=no disabled=no comment="WAN1"
add interface=ether6 add-default-route=no use-peer-dns=no disabled=no comment="WAN2"

############################################
# DNS
############################################
/ip dns
set servers=1.1.1.1,8.8.8.8 allow-remote-requests=yes

############################################
# TABLES DE ROUTAGE
############################################
/routing table
add name=to_WAN1 fib
add name=to_WAN2 fib

############################################
# ROUTES PRINCIPALES
############################################

# WAN1
/ip route
add dst-address=0.0.0.0/0 gateway=ether1 routing-table=to_WAN1 distance=1 check-gateway=ping

# WAN2
add dst-address=0.0.0.0/0 gateway=ether6 routing-table=to_WAN2 distance=1 check-gateway=ping

############################################
# ROUTES GLOBALES FAILOVER
############################################

# WAN1 principal
add dst-address=0.0.0.0/0 gateway=ether1 distance=1 check-gateway=ping

# WAN2 backup
add dst-address=0.0.0.0/0 gateway=ether6 distance=2 check-gateway=ping

############################################
# MANGLE - ROUTAGE INTELLIGENT
############################################

# ADMIN -> WAN1
/ip firewall mangle
add chain=prerouting src-address=192.168.10.0/24 \
action=mark-routing new-routing-mark=to_WAN1 passthrough=yes \
comment="ADMIN -> WAN1"

# STAFF -> WAN1
add chain=prerouting src-address=192.168.20.0/24 \
action=mark-routing new-routing-mark=to_WAN1 passthrough=yes \
comment="STAFF -> WAN1"

# GUEST -> WAN2
add chain=prerouting src-address=192.168.30.0/24 \
action=mark-routing new-routing-mark=to_WAN2 passthrough=yes \
comment="GUEST -> WAN2"

############################################
# NAT WAN1
############################################
/ip firewall nat
add chain=srcnat out-interface=ether1 action=masquerade comment="NAT WAN1"

############################################
# NAT WAN2
############################################
/ip firewall nat
add chain=srcnat out-interface=ether6 action=masquerade comment="NAT WAN2"

############################################
# FAILOVER SURVEILLANCE
############################################
/tool netwatch
add host=8.8.8.8 interval=10s timeout=3s \
down-script="/log warning WAN1_DOWN" \
up-script="/log info WAN1_UP"

add host=1.1.1.1 interval=10s timeout=3s \
down-script="/log warning WAN2_DOWN" \
up-script="/log info WAN2_UP"

############################################
# FIREWALL BASIQUE
############################################
/ip firewall filter
add chain=input connection-state=established,related action=accept
add chain=input connection-state=invalid action=drop
add chain=input protocol=icmp action=accept
add chain=input in-interface=VLAN10-ADMIN action=accept
add chain=input action=drop

############################################
# SERVICES SÉCURISÉS
############################################
/ip service disable telnet
/ip service disable ftp
/ip service disable www
/ip service disable api
/ip service disable api-ssl
/ip service set ssh port=2222
/ip service set winbox address=192.168.10.0/24

############################################
# FIN CONFIG LOAD BALANCING
############################################