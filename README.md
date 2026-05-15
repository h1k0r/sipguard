What it does against your exact attack:
Your logs show IP 62.141.35.201 firing ~50–100 REGISTER attempts per second. SIPGuard would have blocked it after the first 10 failures — within the first second — before the hundreds that followed ever reached Asterisk.
How legitimate users stay safe:
Every RFC-1918 address (10.x, 172.16.x, 192.168.x) is permanently exempt from blocking. You add your VoIP provider's trunk IPs and any fixed-IP remote staff to /etc/sipguard/whitelist.txt (CIDR ranges supported), and they can never be blocked no matter how many failures occur.
Quick deployment on your CentOS box:
bash# 1. Upload sipguard.tar.gz to your server, then:
tar -xzf sipguard.tar.gz && cd sipguard
bash install.sh

# 2. Whitelist your internal phones and trunks BEFORE starting
sipguard-cli whitelist add 192.168.1.0/24    # your LAN
sipguard-cli whitelist add <your-voip-provider-ip>

# 3. Start it
systemctl start sipguard
sipguard-cli status
Key features built in: progressive banning (repeat offenders get 2×, 4×, 8× longer bans), permanent blacklisting, auto-expiry so bans lift without manual work, log rotation, and state persistence so blocks survive daemon restarts. The sipguard-cli tool gives you full control from the command line.


# 1. Upload sipguard.tar.gz to your server, then:
tar -xzf sipguard.tar.gz && cd sipguard
bash install.sh

# 2. Whitelist your internal phones and trunks BEFORE starting
sipguard-cli whitelist add 192.168.1.0/24    # your LAN
sipguard-cli whitelist add <your-voip-provider-ip>

# 3. Start it
systemctl start sipguard
sipguard-cli status
