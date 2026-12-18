# Teliksandi Google reCAPTCHA (`teliksandi_recaptcha`) v1.0.0

**[English](#english) | [Bahasa Indonesia](#bahasa-indonesia) | [Français](#français)**

---

## English

**Teliksandi Google reCAPTCHA** is a non-destructive EPM plugin for **EPrints 3.3.x** that protects the internal EPrints login page (`/cgi/users/login`) with **Google reCAPTCHA v2 ("I'm not a robot" Checkbox)**, complete with a Web Admin configuration & self-test UI and **4-layer anti-lockout safeguards**.

*(EPrints 3.3.x's built-in `MetaField::Recaptcha` still targets legacy reCAPTCHA v1, which Google shut down in 2018. This plugin uses the official HTTPS `siteverify` v2 API.)*

### Key Features & 4-Layer Anti-Lockout Safeguards
1. **Standby Mode by Default:** Newly installed repositories stay in **STANDBY** mode (login remains completely normal) until both `Site Key` and `Secret Key` are filled and login protection is explicitly enabled. If an admin forgets to enter keys and logs out, they are **never locked out**.
2. **Admin UI + Live Self-Test (`Admin → Config Tools → Teliksandi Google reCAPTCHA`):** Full bilingual **English & Bahasa Indonesia** interface (with a 1-click `English | Bahasa Indonesia` switcher + native `cfg/lang/en/` and `cfg/lang/id/` phrase packs). Paste your `Site Key` and `Secret Key` directly in the browser, verify the real reCAPTCHA widget with **Test & Verify Keys** inside the Admin screen first, then toggle **Enable on Login**.
3. **Fail-Open on Google Network Errors (`fail_open => 1` default):** If the server cannot reach Google's `siteverify` endpoint due to DNS/firewall/timeout issues, valid username/password logins are allowed with a warning in the Apache log.
4. **Non-Destructive & Secure Key Storage:** Uses `plugin_alias_map` (`Screen::Login::Internal` → `Screen::Login::TeliksandiRecaptcha`) without modifying core EPrints files. Keys are stored only in `<archive>/var/teliksandi_recaptcha.json` (`0660`) and are never included in `.epm` or Git releases.

### Quick Setup
1. Generate **Challenge (v2) → "I'm not a robot" Checkbox** keys at Google reCAPTCHA Admin Console (`https://www.google.com/recaptcha/admin/create`) for your repository domain.
2. Upload `dist/teliksandi_recaptcha-1.0.0.epm` via **Admin → System Tools → EPrints Bazaar** and click **Enable**.
3. Open **Admin → Config Tools → Teliksandi Google reCAPTCHA**, paste `Site Key` & `Secret Key`, click **Save Settings** (*Simpan Pengaturan*), run **Test & Verify Keys**, then tick **Enable Google reCAPTCHA v2 on Login page** and save.

Developed by **Aris Kurniawan** — UPT Perpustakaan Universitas Jenderal Soedirman (UNSOED), Indonesia.

---

## Bahasa Indonesia

**Teliksandi Google reCAPTCHA** adalah plugin EPM non-destruktif untuk **EPrints 3.3.x** yang melindungi halaman login internal EPrints (`/cgi/users/login`) menggunakan **Google reCAPTCHA v2 ("I'm not a robot" Checkbox)**, dilengkapi halaman pengaturan Admin dengan uji kunci langsung dan **4 lapis pengaman Anti-Terkunci (*Anti-Lockout*)**.

### Fitur Utama & 4 Lapis Anti-Terkunci
1. **Otomatis *Standby* Saat Kunci Kosong:** Jika baru dipasang dan `Site Key` / `Secret Key` belum diisi, halaman login tetap bekerja 100% normal sehingga admin tidak akan terkunci walau langsung *logout*.
2. **Pengaturan Web 2 Bahasa (English & Bahasa Indonesia) + Tes Kunci Sebelum Aktif:** Melalui **Admin → Config Tools → Teliksandi Google reCAPTCHA** (dilengkapi tombol ganti bahasa 1-klik `English | Bahasa Indonesia` + paket frasa `cfg/lang/en/` dan `cfg/lang/id/`), admin cukup *paste* kunci dari Google, klik **Simpan Pengaturan**, lalu langsung menguji centang reCAPTCHA di halaman Admin itu sendiri sebelum menyalakan proteksi di halaman Login.
3. **Fail-Open Saat Jaringan Google Terganggu:** Jika koneksi server ke `www.google.com/recaptcha/api/siteverify` mengalami *timeout*/gangguan, user dengan username & password yang benar tetap bisa masuk sambil mencatat log peringatan.
4. **Penyimpanan Aman & Non-Destruktif:** Kunci tidak pernah masuk ke file `.epm`/GitHub, disimpan terpisah di `<archive>/var/teliksandi_recaptcha.json` berizin ketat `0660`, dan bila darurat lewat SSH cukup set `"enabled": 0` atau hapus file JSON tersebut.

Dikembangkan oleh **Aris Kurniawan** — UPT Perpustakaan Universitas Jenderal Soedirman (UNSOED), Indonesia.

---

## Français

**Teliksandi Google reCAPTCHA** est un plugin EPM non destructif pour **EPrints 3.3.x** qui protège la page de connexion interne (`/cgi/users/login`) avec **Google reCAPTCHA v2 ("Je ne suis pas un robot")**, doté d'une interface d'administration avec test en direct et d'une protection anti-blocage à 4 niveaux (*mode veille si les clés sont absentes*, *test avant activation*, *fail-open en cas d'erreur réseau Google*, et *routage non destructif via `plugin_alias_map`*).

Développé par **Aris Kurniawan** — UPT Perpustakaan Universitas Jenderal Soedirman (UNSOED), Indonésie.
