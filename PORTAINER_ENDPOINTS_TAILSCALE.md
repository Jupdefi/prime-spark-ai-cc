# 🔐 Portainer Endpoints - Tailscale Configuration
**Generated:** November 9, 2025
**Network:** Tailscale VPN (Secure Private Network)

---

## 🎯 Add These Endpoints in Portainer

Access Portainer at: **http://141.136.35.51:9001**

For each endpoint, go to:
**Environments → Add environment → Docker Standalone → Agent**

---

## 📊 Endpoint Configuration

### 1️⃣ Pi 5 - Edge Computing

- **Name:** `Pi 5 - Edge Computing`
- **Environment URL:** `100.109.171.59:9001`
- **Public IP:** Leave blank
- Click **Add environment**

---

### 2️⃣ PrimeCore2 - Memory & Data Hub

- **Name:** `PrimeCore2 - Memory & Data`
- **Environment URL:** `100.89.173.82:9003`
- **Public IP:** Leave blank
- Click **Add environment**

---

### 3️⃣ PrimeCore3 - Voice Systems Hub

- **Name:** `PrimeCore3 - Voice Systems`
- **Environment URL:** `100.103.152.91:9004`
- **Public IP:** Leave blank
- Click **Add environment**

---

### 4️⃣ PrimeCore4 - Image & Code Hub

- **Name:** `PrimeCore4 - Image & Code`
- **Environment URL:** `100.109.95.14:9002`
- **Public IP:** Leave blank
- Click **Add environment**

---

### 5️⃣ NAS - Storage Hub

- **Name:** `NAS - Storage Hub`
- **Environment URL:** `100.101.179.98:9001`
- **Public IP:** Leave blank
- Click **Add environment**

---

## 🔍 Tailscale IP Reference

| Machine | Tailscale IP | Agent Port | Full URL |
|---------|--------------|------------|----------|
| **PrimeCore1** | 100.110.3.68 | 9001 | (Main Portainer - local) |
| **Pi 5** | 100.109.171.59 | 9001 | 100.109.171.59:9001 |
| **PrimeCore2** | 100.89.173.82 | 9003 | 100.89.173.82:9003 |
| **PrimeCore3** | 100.103.152.91 | 9004 | 100.103.152.91:9004 |
| **PrimeCore4** | 100.109.95.14 | 9002 | 100.109.95.14:9002 |
| **NAS** | 100.101.179.98 | 9001 | 100.101.179.98:9001 |

---

## ✅ Connectivity Verified

All endpoints have been tested and verified working via Tailscale VPN:
- ✅ PrimeCore1 → Pi 5 (Tailscale)
- ✅ PrimeCore1 → PrimeCore2 (Tailscale)
- ✅ PrimeCore1 → PrimeCore3 (Tailscale)
- ✅ PrimeCore1 → PrimeCore4 (Tailscale)
- ⏳ PrimeCore1 → NAS (Pending agent deployment)

---

## 🔐 Security Benefits

Using Tailscale IPs instead of public IPs provides:

✅ **Encrypted connections** - All traffic encrypted via WireGuard
✅ **No public exposure** - Ports not exposed to the internet
✅ **Zero-trust networking** - Point-to-point encrypted tunnels
✅ **No firewall changes needed** - Works through NAT/firewalls
✅ **Better performance** - Direct peer-to-peer connections when possible

---

## 🚀 After Adding All Endpoints

Your Portainer Home dashboard will show **6 environments**:

1. **local** (PrimeCore1 - already there)
2. **Pi 5 - Edge Computing** (new)
3. **PrimeCore2 - Memory & Data** (new)
4. **PrimeCore3 - Voice Systems** (new)
5. **PrimeCore4 - Image & Code** (new)
6. **NAS - Storage Hub** (new)

**Total containers under management:** 100+ across all machines!

---

## 🔧 Troubleshooting

### If an endpoint shows "offline":

1. **Check Tailscale status on the agent machine:**
   ```bash
   ssh <machine> "tailscale status"
   ```

2. **Verify agent is running:**
   ```bash
   ssh <machine> "docker ps | grep portainer-agent"
   ```

3. **Test connectivity from PrimeCore1:**
   ```bash
   ssh primecore1 "curl http://<tailscale-ip>:<port>"
   ```

4. **Restart the agent:**
   ```bash
   ssh <machine> "docker restart portainer-agent"
   ```

---

## 📝 Notes

- All connections use **HTTP** on Tailscale (encrypted at VPN layer)
- No need to configure SSL/TLS on agents (Tailscale provides encryption)
- Public IP field can be left blank (not needed for Tailscale)
- Endpoints will auto-reconnect if Tailscale network changes

---

**Your secure, centralized container management is ready! 🎉**
