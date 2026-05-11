# 🌐 BIND9 DNS Server — Interactive Setup Script

<div align="center">

![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04_LTS-E95420?style=for-the-badge&logo=ubuntu&logoColor=white)
![BIND9](https://img.shields.io/badge/BIND9-DNS_Server-0052CC?style=for-the-badge&logo=linux&logoColor=white)
![Bash](https://img.shields.io/badge/Bash-Script-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge)

**by [Abdelouahab Djoudi](https://github.com/Djoudi)** ok

</div>

---

<div align="center">

[🇩🇿 العربية](#-العربية) &nbsp;|&nbsp; [🇫🇷 Français](#-français) &nbsp;|&nbsp; [🇬🇧 English](#-english)

</div>

---

## 🇩🇿 العربية

### نبذة عن الأداة

سكريبت **Bash** تفاعلي متكامل لتنصيب وإعداد خادم **BIND9 DNS** على **Ubuntu 24.04 LTS** بشكل احترافي وآمن، مع واجهة عربية سهلة الاستخدام.

### ✨ المميزات

- 🔧 **تنصيب تلقائي** لـ BIND9 وجميع الأدوات المساعدة
- 🌍 **إضافة دومينات غير محدودة** بشكل تفاعلي
- 🔄 **Reverse DNS** تلقائي لكل IP
- 📋 **سجلات DNS كاملة** (A, AAAA, MX, CNAME, TXT, NS, PTR, SPF, DMARC)
- 🛡️ **إعداد الجدار الناري** UFW تلقائياً
- ✅ **اختبار شامل** بعد الإعداد (dig, named-checkconf, named-checkzone)
- 📊 **قائمة إدارة تفاعلية** للصيانة
- 🎨 **واجهة ملونة** وسهلة القراءة
- 📝 **تسجيل كامل** لجميع العمليات في `/var/log/bind9_setup.log`

### 📋 المتطلبات

| المتطلب | الحد الأدنى |
|---------|------------|
| نظام التشغيل | Ubuntu 24.04 LTS |
| الصلاحيات | root / sudo |
| الذاكرة RAM | 512 MB |
| المساحة | 100 MB |
| الاتصال | إنترنت للتنصيب |

### 🚀 طريقة الاستخدام

```bash
# 1. تحميل السكريبت
wget https://raw.githubusercontent.com/Djoudi/bind9-setup/main/bind9_setup.sh

# 2. إعطاء صلاحية التنفيذ
chmod +x bind9_setup.sh

# 3. تشغيله بصلاحيات root
sudo bash bind9_setup.sh
```

### 📂 هيكل الملفات بعد الإعداد

```
/etc/bind/
├── named.conf              ← الإعداد الرئيسي
├── named.conf.options      ← Forwarders والأمان
├── named.conf.local        ← تعريف الـ Zones
└── zones/
    ├── db.example.com      ← Zone File للدومين
    ├── db.example2.com
    └── db.rev.192.168.1    ← Reverse Zone
```

### 🔑 الخطوات التفاعلية

| # | الخطوة | الوصف |
|---|--------|-------|
| 1 | التنصيب | تنصيب BIND9 وكل الحزم |
| 2 | إعدادات السيرفر | IP السيرفر والـ Forwarders |
| 3 | الدومينات | إضافة دومين أو أكثر |
| 4 | السجلات الإضافية | A، MX، CNAME، TXT... |
| 5 | إنشاء الملفات | Zone Files تلقائياً |
| 6 | تشغيل الخدمة | Start + Enable |
| 7 | الجدار الناري | UFW Port 53 |
| 8 | الاختبار | فحص شامل |

### ⚙️ أوامر الإدارة بعد الإعداد

```bash
# حالة الخدمة
systemctl status named

# إعادة التشغيل
systemctl restart named

# فحص الإعداد
named-checkconf

# اختبار دومين
dig @127.0.0.1 example.com A

# Reverse Lookup
dig @127.0.0.1 -x 192.168.1.10

# مشاهدة الـ Logs
journalctl -u named -f
```

---

## 🇫🇷 Français

### À propos

Un script **Bash** interactif et complet pour installer et configurer un serveur **BIND9 DNS** sur **Ubuntu 24.04 LTS** de manière professionnelle et sécurisée.

### ✨ Fonctionnalités

- 🔧 **Installation automatique** de BIND9 et tous les outils nécessaires
- 🌍 **Ajout illimité de domaines** de manière interactive
- 🔄 **DNS inversé (Reverse DNS)** automatique pour chaque IP
- 📋 **Enregistrements DNS complets** (A, AAAA, MX, CNAME, TXT, NS, PTR, SPF, DMARC)
- 🛡️ **Configuration automatique** du pare-feu UFW
- ✅ **Tests complets** après configuration (dig, named-checkconf, named-checkzone)
- 📊 **Menu de gestion interactif** pour la maintenance
- 🎨 **Interface colorée** et lisible
- 📝 **Journalisation complète** dans `/var/log/bind9_setup.log`

### 📋 Prérequis

| Élément | Minimum requis |
|---------|---------------|
| Système | Ubuntu 24.04 LTS |
| Droits | root / sudo |
| RAM | 512 Mo |
| Espace disque | 100 Mo |
| Réseau | Internet pour l'installation |

### 🚀 Utilisation

```bash
# 1. Télécharger le script
wget https://raw.githubusercontent.com/Djoudi/bind9-setup/main/bind9_setup.sh

# 2. Rendre le script exécutable
chmod +x bind9_setup.sh

# 3. Lancer avec les droits root
sudo bash bind9_setup.sh
```

### 📂 Structure des fichiers après configuration

```
/etc/bind/
├── named.conf              ← Configuration principale
├── named.conf.options      ← Forwarders et sécurité
├── named.conf.local        ← Déclaration des zones
└── zones/
    ├── db.example.com      ← Fichier de zone du domaine
    ├── db.example2.com
    └── db.rev.192.168.1    ← Zone inverse
```

### 🔑 Étapes interactives

| # | Étape | Description |
|---|-------|-------------|
| 1 | Installation | BIND9 et tous les paquets |
| 2 | Paramètres serveur | IP du serveur et Forwarders |
| 3 | Domaines | Ajout d'un ou plusieurs domaines |
| 4 | Enregistrements | A, MX, CNAME, TXT... |
| 5 | Génération des fichiers | Zone Files automatiques |
| 6 | Démarrage du service | Start + Enable |
| 7 | Pare-feu | UFW Port 53 |
| 8 | Tests | Vérification complète |

### ⚙️ Commandes de gestion

```bash
# Statut du service
systemctl status named

# Redémarrer
systemctl restart named

# Vérifier la configuration
named-checkconf

# Tester un domaine
dig @127.0.0.1 example.com A

# Recherche inverse
dig @127.0.0.1 -x 192.168.1.10

# Suivre les logs en temps réel
journalctl -u named -f
```

### 🔒 Sécurité incluse

- **ACL** — Restriction des requêtes récursives aux hôtes de confiance
- **allow-transfer none** — Transferts de zone désactivés par défaut
- **DNSSEC validation** activé
- **SPF & DMARC** générés automatiquement dans chaque zone
- **Logging** séparé : default, queries, security

---

## 🇬🇧 English

### Overview

A fully **interactive Bash script** for installing and configuring a **BIND9 DNS Server** on **Ubuntu 24.04 LTS** — professional, secure, and easy to use with a step-by-step guided interface.

### ✨ Features

- 🔧 **Automatic installation** of BIND9 and all helper tools
- 🌍 **Unlimited domain support** added interactively
- 🔄 **Automatic Reverse DNS** (PTR records) for every IP
- 📋 **Full DNS record support** (A, AAAA, MX, CNAME, TXT, NS, PTR, SPF, DMARC)
- 🛡️ **UFW Firewall** auto-configuration (port 53 TCP/UDP)
- ✅ **Post-setup testing** (dig, named-checkconf, named-checkzone)
- 📊 **Interactive management menu** for ongoing maintenance
- 🎨 **Colored terminal UI** for clarity
- 📝 **Full logging** to `/var/log/bind9_setup.log`

### 📋 Requirements

| Requirement | Minimum |
|-------------|---------|
| OS | Ubuntu 24.04 LTS |
| Privileges | root / sudo |
| RAM | 512 MB |
| Disk Space | 100 MB |
| Network | Internet access for install |

### 🚀 Quick Start

```bash
# 1. Download the script
wget https://raw.githubusercontent.com/Djoudi/bind9-setup/main/bind9_setup.sh

# 2. Make it executable
chmod +x bind9_setup.sh

# 3. Run as root
sudo bash bind9_setup.sh
```

### 📂 File Structure After Setup

```
/etc/bind/
├── named.conf              ← Main configuration entry point
├── named.conf.options      ← Forwarders, ACL, security options
├── named.conf.local        ← Zone declarations
└── zones/
    ├── db.example.com      ← Forward zone file
    ├── db.example2.com
    └── db.rev.192.168.1    ← Reverse zone file
```

### 🔑 Interactive Steps Breakdown

| # | Step | Description |
|---|------|-------------|
| 1 | Installation | BIND9, bind9utils, dnsutils |
| 2 | Server Settings | Server IP (auto-detected) + DNS Forwarders |
| 3 | Domain Setup | Add unlimited domains interactively |
| 4 | Custom Records | A, AAAA, CNAME, MX, TXT, NS records |
| 5 | File Generation | Auto-generate all zone files |
| 6 | Service Start | Start + Enable on boot |
| 7 | Firewall | UFW rules for port 53 |
| 8 | Testing | Full automated validation |

### ⚙️ Post-Setup Management Commands

```bash
# Service status
systemctl status named

# Restart service
systemctl restart named

# Validate configuration
named-checkconf

# Test DNS resolution
dig @127.0.0.1 example.com A

# Test reverse DNS
dig @127.0.0.1 -x 192.168.1.10

# Watch live logs
journalctl -u named -f
```

### 🔒 Built-in Security

- **ACL** — Recursive queries restricted to trusted clients
- **Transfer lockdown** — `allow-transfer none` by default
- **DNSSEC validation** enabled
- **SPF & DMARC** records auto-generated per zone
- **Separate log channels** — default, queries, security

### 📌 DNS Client Configuration

To use this DNS server from another machine, add to `/etc/resolv.conf`:

```
nameserver YOUR_SERVER_IP
```

Or configure it as the primary DNS in your DHCP server / network settings.

---

## 👤 Author & Support

<div align="center">

```
╔══════════════════════════════════════════════════════╗
║                                                      ║
║         Abdelouahab Djoudi                           ║
║         Linux & Network Infrastructure Expert        ║
║                                                      ║
║  📧  info@djoudi.net                                 ║
║  🐙  github.com/Djoudi                               ║
║                                                      ║
╚══════════════════════════════════════════════════════╝
```

</div>

### 📬 Contact / للتواصل / Contactez-moi

| | |
|--|--|
| 📧 **Email** | [info@djoudi.net](mailto:info@djoudi.net) |
| 🐙 **GitHub** | [github.com/Djoudi](https://github.com/Djoudi) |

### 💼 Services Available / الخدمات المتاحة / Services disponibles

**🇩🇿 AR** — للحصول على دعم تقني، خدمات مخصصة، أو استشارات في:
> Linux Server Administration · DNS & Network · DevOps · Security · Bash Scripting · System Architecture

**🇫🇷 FR** — Pour un support technique, des services personnalisés ou des consultations sur :
> Administration Linux · DNS & Réseau · DevOps · Sécurité · Scripts Bash · Architecture Système

**🇬🇧 EN** — For technical support, custom services, or consultations on:
> Linux Server Administration · DNS & Networking · DevOps · Security · Bash Scripting · System Architecture

---

Feel free to **open an issue** on GitHub or **send an email** for any question, bug report, or custom service request.

---

<div align="center">

⭐ **If this script helped you, please star the repo on GitHub!** ⭐

[github.com/Djoudi](https://github.com/Djoudi)

*Made with ❤️ by Abdelouahab Djoudi*

</div>
