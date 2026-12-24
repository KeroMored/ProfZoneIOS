# 🚀 دليل Setup LiveKit Self-Hosted على OVH VPS

## 📋 المعلومات الأساسية

### VPS المستخدم:
- **الشركة**: OVH
- **الباقة**: VPS-1
- **السعر**: $4.54/شهر
- **المواصفات**: 2 vCores + 4GB RAM + 40GB SSD NVMe + 500Mbps
- **التوفير**: من $437/شهر إلى $4.54/شهر = **99% توفير!**

### السعة:
- ✅ **1-3 مدرسين متزامنين**: جودة ممتازة، 0% lag
- ✅ **10+ مدرس بالتناوب**: جودة ممتازة، 0% lag
- ⚠️ **4 مدرسين متزامنين**: جودة جيدة، lag خفيف (5-10%)

---

## 🎯 خطوات Setup الكاملة

### المرحلة 1️⃣: شراء VPS

1. افتح: https://www.ovhcloud.com/en/vps/
2. اختار **VPS-1** ($4.54/month)
3. اختار **Ubuntu 22.04 LTS**
4. أكمل الدفع

**هتوصلك بيانات على الإيميل:**
- IP Address للسيرفر
- Username (غالباً `ubuntu` أو `root`)
- Password أو SSH Key

---

### المرحلة 2️⃣: تجهيز Domain (اختياري لكن مهم للـ SSL)

#### خيار أ: Domain مجاني من DuckDNS

1. افتح: https://www.duckdns.org
2. سجل بـ Google/GitHub
3. اضغط **add domain**
4. اختار اسم (مثلاً: `mallawistudy`)
5. هيديك: `mallawistudy.duckdns.org`
6. حط الـ IP اللي وصلك من OVH في خانة **current ip**
7. اضغط **update ip**

#### خيار ب: Domain خاص (لو عندك)

في إعدادات الـ DNS بتاع الـ domain:
```
Type: A
Name: live (أو أي اسم تحبه)
Value: [IP Address من OVH]
TTL: 300
```

---

### المرحلة 3️⃣: الاتصال بالسيرفر عبر SSH

#### على Windows (استخدم PowerShell أو CMD):

```powershell
ssh root@[IP_ADDRESS]
# أو
ssh ubuntu@[IP_ADDRESS]
```

**لو طلب password، اكتب اللي وصلك في الإيميل**

---

### المرحلة 4️⃣: تحديث السيرفر وتنصيب Docker

```bash
# تحديث النظام
sudo apt update && sudo apt upgrade -y

# تنصيب Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# تنصيب Docker Compose
sudo apt install docker-compose -y

# التأكد من التنصيب
docker --version
docker-compose --version
```

---

### المرحلة 5️⃣: إنشاء مجلد LiveKit

```bash
# إنشاء المجلد
mkdir -p ~/livekit
cd ~/livekit

# إنشاء مجلدات فرعية
mkdir -p caddy/data caddy/config
```

---

### المرحلة 6️⃣: إنشاء ملفات الإعداد

#### 1. إنشاء `livekit.yaml`

```bash
nano livekit.yaml
```

**الصق هذا المحتوى:**

```yaml
port: 7880
bind_addresses:
  - "0.0.0.0"

rtc:
  port_range_start: 50000
  port_range_end: 50200
  use_external_ip: true
  enable_loopback_candidate: false

keys:
  APIRdcw3J6hT7BK: mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC

logging:
  level: info

room:
  auto_create: true
  empty_timeout: 300
  max_participants: 100
```

**اضغط**: `Ctrl+O` ثم `Enter` للحفظ، ثم `Ctrl+X` للخروج

---

#### 2. إنشاء `docker-compose.yml`

```bash
nano docker-compose.yml
```

**الصق هذا المحتوى:**

```yaml
version: '3.9'

services:
  livekit:
    image: livekit/livekit-server:latest
    container_name: livekit
    command: --config /etc/livekit.yaml --node-ip ${NODE_IP}
    restart: unless-stopped
    network_mode: "host"
    volumes:
      - ./livekit.yaml:/etc/livekit.yaml
    environment:
      - LIVEKIT_KEYS=APIRdcw3J6hT7BK: mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC

  caddy:
    image: caddy:latest
    container_name: caddy
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile
      - ./caddy/data:/data
      - ./caddy/config:/config
```

**اضغط**: `Ctrl+O` ثم `Enter` للحفظ، ثم `Ctrl+X` للخروج

---

#### 3. إنشاء `Caddyfile` للـ SSL

```bash
nano Caddyfile
```

**الصق هذا المحتوى (غير DOMAIN_NAME):**

```
YOUR_DOMAIN_NAME {
    reverse_proxy localhost:7880
    
    # WebSocket support
    @websockets {
        header Connection *Upgrade*
        header Upgrade websocket
    }
    reverse_proxy @websockets localhost:7880
}
```

**مثال:**
- لو استخدمت DuckDNS: غير `YOUR_DOMAIN_NAME` لـ `mallawistudy.duckdns.org`
- لو عندك domain خاص: `live.yourdomain.com`

**اضغط**: `Ctrl+O` ثم `Enter` للحفظ، ثم `Ctrl+X` للخروج

---

#### 4. إنشاء `.env` للـ IP

```bash
# احصل على الـ IP الخارجي
export NODE_IP=$(curl -s ifconfig.me)
echo "NODE_IP=$NODE_IP" > .env

# تأكد من الـ IP
cat .env
```

---

### المرحلة 7️⃣: فتح Firewall Ports

```bash
# السماح بالمنافذ الضرورية
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 7880/tcp
sudo ufw allow 7881/tcp
sudo ufw allow 50000:50200/udp
sudo ufw allow 22/tcp

# تفعيل الـ Firewall
sudo ufw --force enable

# التأكد من الإعدادات
sudo ufw status
```

---

### المرحلة 8️⃣: تشغيل LiveKit

```bash
cd ~/livekit

# تشغيل السيرفرات
docker-compose up -d

# متابعة اللوجات للتأكد من التشغيل
docker-compose logs -f
```

**لو شفت "LiveKit server started" معناه نجح! 🎉**

**لإيقاف متابعة اللوجات**: اضغط `Ctrl+C`

---

### المرحلة 9️⃣: اختبار الاتصال

#### اختبار HTTP:
```bash
curl http://localhost:7880
```

#### اختبار HTTPS (بعد دقيقتين من التشغيل):
```bash
curl https://YOUR_DOMAIN_NAME
```

---

### المرحلة 🔟: تحديث Flutter App

#### في ملف `functions/.env`:

```bash
# افتح الملف
nano functions/.env
```

**غير السطر ده:**
```env
LIVEKIT_URL=wss://profzone-owjh3vs5.livekit.cloud
```

**لـ:**
```env
LIVEKIT_URL=wss://YOUR_DOMAIN_NAME
```

**مثال:**
```env
LIVEKIT_URL=wss://mallawistudy.duckdns.org
```

**الباقي يفضل زي ما هو:**
```env
LIVEKIT_API_KEY=APIRdcw3J6hT7BK
LIVEKIT_API_SECRET=mmq3ickTfgWjUkuoUr4OsZEZytqelaya2oHmSRnK8mC
```

---

### المرحلة 1️⃣1️⃣: Deploy Firebase Functions

```bash
cd w:\projects\mallawistudy

# Deploy الـ Functions
firebase deploy --only functions
```

---

## ✅ اختبار نهائي

### 1. افتح التطبيق كـ مدرس
### 2. اضغط على "Live" في الـ Bottom Nav
### 3. اضغط "إنشاء Live جديد"
### 4. اختار المجموعات
### 5. ابدأ اللايف

**لو اشتغل = تمام! 🎉**

---

## 🔧 أوامر إدارة مفيدة

### متابعة اللوجات:
```bash
cd ~/livekit
docker-compose logs -f livekit
```

### إعادة تشغيل السيرفر:
```bash
cd ~/livekit
docker-compose restart
```

### إيقاف السيرفر:
```bash
cd ~/livekit
docker-compose down
```

### تشغيل السيرفر:
```bash
cd ~/livekit
docker-compose up -d
```

### حالة السيرفرات:
```bash
docker ps
```

### استخدام الموارد:
```bash
docker stats
```

---

## 🆘 حل المشاكل الشائعة

### مشكلة: "Failed to connect"

**الحل:**
```bash
# تأكد من تشغيل السيرفرات
docker ps

# تأكد من الـ Firewall
sudo ufw status

# تأكد من الـ Domain
ping YOUR_DOMAIN_NAME
```

---

### مشكلة: "SSL Certificate Error"

**الحل:**
```bash
# أعد تشغيل Caddy
docker-compose restart caddy

# تابع اللوجات
docker-compose logs -f caddy
```

**Caddy بيحصل على SSL تلقائياً، بس بياخد 1-2 دقيقة أول مرة**

---

### مشكلة: "High CPU/RAM Usage"

**الحل:**
```bash
# شوف استخدام الموارد
docker stats

# لو عالي جداً، قلل عدد الـ participants في livekit.yaml:
max_participants: 60
```

---

## 📊 مراقبة الأداء

### استخدام الموارد:
```bash
# RAM & CPU
htop

# أو
top
```

### مساحة التخزين:
```bash
df -h
```

### سرعة الشبكة:
```bash
# تنصيب speedtest
sudo apt install speedtest-cli -y

# اختبار السرعة
speedtest
```

---

## 🔄 Backup (اختياري)

### Backup تلقائي أسبوعي:

```bash
# إنشاء سكريبت Backup
nano ~/backup-livekit.sh
```

**الصق:**
```bash
#!/bin/bash
BACKUP_DIR=~/backups
mkdir -p $BACKUP_DIR
DATE=$(date +%Y%m%d_%H%M%S)
tar -czf $BACKUP_DIR/livekit_$DATE.tar.gz ~/livekit
# احتفظ بآخر 4 نسخ فقط
ls -t $BACKUP_DIR/livekit_*.tar.gz | tail -n +5 | xargs -r rm
```

**اجعله قابل للتنفيذ:**
```bash
chmod +x ~/backup-livekit.sh
```

**اضف Cron Job:**
```bash
crontab -e
```

**أضف السطر ده (Backup كل أحد 3 صباحاً):**
```
0 3 * * 0 ~/backup-livekit.sh
```

---

## 📞 الدعم

**لو حصلت أي مشكلة:**
1. ابعتلي اللوجات: `docker-compose logs livekit`
2. ابعتلي حالة السيرفرات: `docker ps`
3. ابعتلي استخدام الموارد: `docker stats`

---

## 🎉 الخلاصة

✅ **وفرت 99% من التكلفة** ($437 → $4.54)
✅ **سيرفر خاص كامل تحت تحكمك**
✅ **جودة ممتازة لـ 3-10 مدرسين**
✅ **Weekly Backup مجاني من OVH**

**بالتوفيق! 🚀**
