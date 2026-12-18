# Installation Guide — Teliksandi Google reCAPTCHA (`teliksandi_recaptcha` v1.0.0)

**[English](#english) | [Bahasa Indonesia](#bahasa-indonesia)**

> Replace `<ARCHIVE_ID>` with your EPrints repository ID (e.g., `myrepo`, `repositoryupt`, `digilib`), and adjust `/usr/share/eprints3` if your EPrints installation uses a different base path.

---

## English

### 1. Prerequisites
- **EPrints 3.3.x** (tested on EPrints 3.3.16) with cookie-based authentication enabled (`$c->{cookie_auth} = 1;` — standard EPrints default).
- Perl modules: `LWP::UserAgent`, `IO::Socket::SSL`, and `JSON`. Check on your server:
  ```bash
  perl -MLWP::UserAgent -MIO::Socket::SSL -MJSON -e 'print "Perl modules OK\n"'
  ```
  If missing on Ubuntu/Debian:
  ```bash
  sudo apt-get update && sudo apt-get install -y libwww-perl libio-socket-ssl-perl libjson-perl
  ```
- Outbound HTTPS (`443`) access from your EPrints server to `https://www.google.com/recaptcha/api/siteverify`.

### 2. Install via EPrints Bazaar
1. Upload `teliksandi_recaptcha-1.0.0.epm` (or install from **Available** tab) in **Admin → System Tools → EPrints Bazaar**.
2. Click **Install** → click **Enable**.
3. Refresh static assets & restart Apache:
   ```bash
   sudo -u eprints /usr/share/eprints3/bin/generate_static <ARCHIVE_ID>
   sudo -u eprints /usr/share/eprints3/bin/epadmin reload <ARCHIVE_ID>
   sudo systemctl restart apache2
   ```
> **Safe by Default (Anti-Lockout):** Immediately after installation, the plugin starts in **STANDBY Mode** (`enabled = 0`, keys empty). Login works normally with zero risk of locking yourself out even if you log out before configuring keys.

### 3. Generate Google reCAPTCHA v2 Keys
1. Open Google reCAPTCHA Admin Console: `https://www.google.com/recaptcha/admin/create`.
2. Fill in:
   - **Label:** e.g., `My Institution Repository`
   - **reCAPTCHA type:** **Challenge (v2)** → **"I'm not a robot" Checkbox**
   - **Domains:** `<your-domain>` (e.g., `repository.example.ac.id`, without `https://`)
3. Copy both the **Site Key** and **Secret Key**.

### 4. Configure, Test, and Activate in EPrints Admin
1. Log in as **Admin** → go to **Admin → Config Tools → Teliksandi Google reCAPTCHA**.
2. Use the **English | Bahasa Indonesia** toggle at top-right if desired.
3. Paste your **Site Key** and **Secret Key**, choose widget theme/size/language, keep **Anti-Lockout Fail-Open** checked (recommended), leave **Enable on Login** unchecked first, and click **Save Settings**.
4. In the **Live Key Self-Test (Test Before Activate)** card below, tick **"I'm not a robot"** and click **Test & Verify Keys**.
5. Once **TEST SUCCEEDED** appears, tick **Enable Google reCAPTCHA v2 on Login page (/cgi/users/login)** and click **Save Settings**.
6. Verify login in a **Private / Incognito browser window** (`https://<your-domain>/cgi/users/login`) before logging out of your main Admin session.

### 5. Security & Emergency CLI Recovery
- Keys are stored solely in `archives/<ARCHIVE_ID>/var/teliksandi_recaptcha.json` (`chmod 0660`) and are never included in `.epm` or Git releases.
- If your Google keys are ever deleted or misconfigured and you cannot log in, disable reCAPTCHA instantly via SSH without uninstalling:
  ```bash
  sudo rm -f /usr/share/eprints3/archives/<ARCHIVE_ID>/var/teliksandi_recaptcha.json
  ```

### 6. Uninstall
1. Go to **Admin → System Tools → EPrints Bazaar** → click **Disable** → click **Uninstall**.
2. Optionally remove `archives/<ARCHIVE_ID>/var/teliksandi_recaptcha.json`.
3. Run `generate_static <ARCHIVE_ID>`, `epadmin reload <ARCHIVE_ID>`, and `sudo systemctl restart apache2`.

---

## Bahasa Indonesia

### 1. Prasyarat
- **EPrints 3.3.x** (teruji pada EPrints 3.3.16) dengan autentikasi berbasis cookie (`$c->{cookie_auth} = 1;`, default standar EPrints).
- Modul Perl `LWP::UserAgent`, `IO::Socket::SSL`, dan `JSON`. Cek di server:
  ```bash
  perl -MLWP::UserAgent -MIO::Socket::SSL -MJSON -e 'print "Perl modules OK\n"'
  ```
  Jika belum terpasang di Ubuntu/Debian:
  ```bash
  sudo apt-get update && sudo apt-get install -y libwww-perl libio-socket-ssl-perl libjson-perl
  ```
- Koneksi keluar HTTPS (`443`) dari server ke `https://www.google.com/recaptcha/api/siteverify`.

### 2. Pemasangan lewat EPrints Bazaar
1. Unggah `teliksandi_recaptcha-1.0.0.epm` (atau instal dari tab **Available**) di **Admin → System Tools → EPrints Bazaar**.
2. Klik **Install** → lalu klik **Enable**.
3. Refresh aset statis & restart Apache:
   ```bash
   sudo -u eprints /usr/share/eprints3/bin/generate_static <ARCHIVE_ID>
   sudo -u eprints /usr/share/eprints3/bin/epadmin reload <ARCHIVE_ID>
   sudo systemctl restart apache2
   ```
> **Aman Sejak Awal (Anti-Terkunci):** Saat baru dipasang, plugin berada pada **Mode STANDBY**. Halaman login tetap berjalan normal tanpa reCAPTCHA sampai Anda mengisi kunci dan mengaktifkannya.

### 3. Buat Kunci Google reCAPTCHA v2
1. Buka Google reCAPTCHA Admin Console: `https://www.google.com/recaptcha/admin/create`.
2. Pilih **Challenge (v2) → "I'm not a robot" Checkbox** dan daftarkan domain repositori Anda (mis. `repository.kampus.ac.id`).
3. Salin **Site Key** dan **Secret Key**.

### 4. Pengaturan, Tes Kunci, & Aktivasi di Admin EPrints
1. Login sebagai **Admin** → buka **Admin → Config Tools → Teliksandi Google reCAPTCHA**.
2. Anda dapat memilih tampilan **English** atau **Bahasa Indonesia** di kanan atas.
3. Tempel **Site Key** & **Secret Key**, pilih tema/ukuran, pastikan **Anti-Lockout Fail-Open** tercentang, lalu klik **Simpan Pengaturan**.
4. Pada panel **Uji Kunci Langsung** di bawahnya, centang **"I'm not a robot"** lalu klik **Tes & Verifikasi Kunci**.
5. Setelah muncul **UJI BERHASIL**, centang **Aktifkan Google reCAPTCHA v2 di Halaman Login** dan klik **Simpan Pengaturan**.
6. Uji login di jendela **Incognito/Private** sebelum keluar dari sesi Admin utama.

### 5. Penanganan Darurat lewat SSH & Uninstall
- **Jika kunci dihapus dari Google Console / darurat lewat SSH:**
  ```bash
  sudo rm -f /usr/share/eprints3/archives/<ARCHIVE_ID>/var/teliksandi_recaptcha.json
  ```
- **Uninstall bersih:** Buka **Admin → System Tools → EPrints Bazaar** → klik **Disable** → **Uninstall**, lalu jalankan `generate_static`, `epadmin reload`, dan `sudo systemctl restart apache2`.
