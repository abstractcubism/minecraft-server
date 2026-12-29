# Firewall

Two layers. Both must allow TCP 25565.

## Oracle security list
VCN > subnet > Default Security List > Ingress rule:
- Source CIDR `0.0.0.0/0`, TCP, destination port `25565`
- Keep the existing port 22 rule (SSH)

## Ubuntu iptables
The rule must sit above the REJECT line. Check the line number first.

```
sudo iptables -L INPUT --line-numbers
sudo iptables -I INPUT <REJECT line number> -m state --state NEW -p tcp --dport 25565 -j ACCEPT
sudo netfilter-persistent save
```

Voice chat (UDP 24454) is not open, on purpose.
