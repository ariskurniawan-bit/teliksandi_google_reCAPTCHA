package EPrints::Plugin::Teliksandi::Recaptcha;

use strict;
use warnings;
use JSON ();
use LWP::UserAgent ();
use POSIX qw( strftime );

use EPrints::Plugin;
our @ISA = qw( EPrints::Plugin );

our $VERIFY_URL = "https://www.google.com/recaptcha/api/siteverify";

my %DICT = (
	en => {
		lang_switch_label   => "Interface Language",
		lang_auto           => "Auto (Follow EPrints language)",
		lang_en             => "English",
		lang_id             => "Bahasa Indonesia",
		status_title        => "Google reCAPTCHA v2 Login Protection Status",
		badge_active        => "ACTIVE ON LOGIN",
		badge_ready         => "STANDBY (READY TO TEST)",
		badge_standby       => "STANDBY (NOT CONFIGURED)",
		status_active_desc  => "The /cgi/users/login page is protected by Google reCAPTCHA v2 Checkbox. Google network fail-open: {fail_open}.",
		fail_open_on        => "ENABLED (safe against Google outages)",
		fail_open_off       => "DISABLED (strict)",
		status_ready_desc   => "Site Key & Secret Key are saved, but login protection is still in STANDBY. Use the Key Self-Test panel below before activating.",
		status_standby_desc => "Site Key & Secret Key are not set yet. EPrints login works normally without reCAPTCHA (Anti-Lockout) until you configure and enable it.",
		verified_note       => "Last successful key verification: {at}{host_part}",
		verified_host_part  => " (domain: {host})",
		cfg_title           => "Google reCAPTCHA v2 Key Configuration (Checkbox)",
		lbl_site_key        => "Site Key (Public)",
		ph_site_key         => "Example: 6Lcxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
		lbl_secret_key      => "Secret Key (Server Private)",
		ph_secret_saved     => "Already saved ({masked}) — leave blank to keep current Secret Key",
		ph_secret_empty     => "Paste Secret Key from Google reCAPTCHA Admin Console",
		hint_secret_saved   => "Current Secret Key is stored securely ({masked}) in {path} (mode 0660).",
		hint_secret_empty   => "Secret Key is stored locally in {path} (mode 0660) and is never exposed in public HTML.",
		lbl_theme           => "Widget Theme",
		opt_theme_light     => "Light (Default)",
		opt_theme_dark      => "Dark",
		lbl_size            => "Widget Size",
		opt_size_normal     => "Normal (Standard)",
		opt_size_compact    => "Compact",
		lbl_captcha_lang    => "Captcha Widget Language",
		opt_captcha_auto    => "Auto-detect visitor browser",
		opt_captcha_id      => "Bahasa Indonesia (id)",
		opt_captcha_en      => "English (en)",
		lbl_ui_lang         => "Plugin Interface Language",
		chk_fail_open       => "Anti-Lockout Fail-Open: if Google's verification server times out or is unreachable, allow valid username & password logins.",
		chk_enabled         => "Enable Google reCAPTCHA v2 on Login page (/cgi/users/login) — run the Key Self-Test below before enabling.",
		btn_save            => "Save Settings",
		btn_clear           => "Clear Keys & Disable",
		test_title          => "Live Key Self-Test (Test Before Activate)",
		test_desc           => "Tick the \"I'm not a robot\" box below and click \"Test & Verify Keys\" to confirm your Site Key, Secret Key, and server HTTPS connection to Google work properly.",
		btn_test            => "Test & Verify Keys",
		guide_title         => "Quick Guide & Emergency Recovery",
		guide_1             => "Create Challenge (v2) -> \"I'm not a robot\" Checkbox keys at Google reCAPTCHA Admin Console (https://www.google.com/recaptcha/admin/create) and register your repository domain.",
		guide_2             => "If you forget to set keys before logging out, or delete keys in Google Console: empty keys keep login in Standby Mode. To force-disable via SSH, edit or remove {path} (set \"enabled\": 0).",
		err_helper_missing  => "Teliksandi::Recaptcha helper plugin is not available.",
		err_invalid_site    => "Invalid Site Key format. Please check the key copied from Google reCAPTCHA Admin Console.",
		err_invalid_secret  => "Invalid Secret Key format. Please check the key copied from Google reCAPTCHA Admin Console.",
		err_save_failed     => "Failed to save settings: {err}",
		warn_forced_standby => "Settings saved in STANDBY mode because Site Key or Secret Key is incomplete. Login protection was kept off so you cannot lock yourself out.",
		msg_saved_active    => "Settings saved. Google reCAPTCHA v2 protection on the Login page is now ACTIVE.",
		msg_saved_standby   => "Settings saved (STANDBY Mode — Login stays normal without reCAPTCHA). Use the Live Key Self-Test below before enabling.",
		err_test_no_keys    => "Please save both Site Key and Secret Key before running the verification test.",
		msg_test_ok         => "TEST SUCCEEDED! Google reCAPTCHA v2 verified your token{host_part}. You can now safely tick 'Enable Google reCAPTCHA v2 on Login page' and click Save.",
		err_test_fail       => "Verification test failed: {err}. Make sure your keys are reCAPTCHA v2 Checkbox keys and this domain is registered in Google reCAPTCHA Admin Console.",
		err_clear_fail      => "Failed to clear keys: {err}",
		msg_cleared         => "Site Key & Secret Key cleared. Plugin returned to STANDBY Mode (Login unlocked).",
		msg_lang_updated    => "Plugin interface language switched to English.",
		login_failed        => "Google reCAPTCHA verification failed or was not checked. Please tick \"I'm not a robot\" and try again.",
		err_missing_keys    => "Site Key or Secret Key is not configured.",
		err_missing_resp    => "Please complete the reCAPTCHA verification checkbox.",
		err_network         => "Unable to reach Google reCAPTCHA verify endpoint: {err}",
		err_invalid_json    => "Invalid JSON response from Google reCAPTCHA.",
		err_rejected        => "Google reCAPTCHA rejected verification ({codes}).",
	},
	id => {
		lang_switch_label   => "Bahasa Tampilan",
		lang_auto           => "Otomatis (Ikuti bahasa EPrints)",
		lang_en             => "English",
		lang_id             => "Bahasa Indonesia",
		status_title        => "Status Proteksi Login Google reCAPTCHA v2",
		badge_active        => "AKTIF DI LOGIN",
		badge_ready         => "STANDBY (SIAP UJI)",
		badge_standby       => "STANDBY (BELUM DIISI)",
		status_active_desc  => "Halaman /cgi/users/login sedang dilindungi Google reCAPTCHA v2 Checkbox. Fail-open jaringan Google: {fail_open}.",
		fail_open_on        => "AKTIF (aman dari gangguan koneksi)",
		fail_open_off       => "NONAKTIF (ketat)",
		status_ready_desc   => "Site Key & Secret Key sudah tersimpan, tetapi proteksi halaman Login masih STANDBY. Lakukan uji di kotak Tes Kunci di bawah sebelum mengaktifkan.",
		status_standby_desc => "Site Key & Secret Key belum diisi. Login EPrints tetap berjalan normal tanpa reCAPTCHA (Anti-Terkunci) sampai Anda mengisi dan mengaktifkannya.",
		verified_note       => "Verifikasi kunci terakhir berhasil pada: {at}{host_part}",
		verified_host_part  => " (domain: {host})",
		cfg_title           => "Konfigurasi Kunci Google reCAPTCHA v2 (Checkbox)",
		lbl_site_key        => "Site Key (Publik)",
		ph_site_key         => "Contoh: 6Lcxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
		lbl_secret_key      => "Secret Key (Rahasia Server)",
		ph_secret_saved     => "Sudah tersimpan ({masked}) — kosongkan jika tidak diubah",
		ph_secret_empty     => "Tempel Secret Key dari Google reCAPTCHA Admin Console",
		hint_secret_saved   => "Secret Key saat ini tersimpan aman ({masked}) di {path} (mode 0660).",
		hint_secret_empty   => "Secret Key disimpan lokal di {path} (mode 0660) dan tidak pernah dimuat di HTML publik.",
		lbl_theme           => "Tema Widget",
		opt_theme_light     => "Light (Terang — Default)",
		opt_theme_dark      => "Dark (Gelap)",
		lbl_size            => "Ukuran Widget",
		opt_size_normal     => "Normal (Standar)",
		opt_size_compact    => "Compact (Ramping)",
		lbl_captcha_lang    => "Bahasa Widget Captcha",
		opt_captcha_auto    => "Otomatis mengikuti browser pengunjung",
		opt_captcha_id      => "Bahasa Indonesia (id)",
		opt_captcha_en      => "English (en)",
		lbl_ui_lang         => "Bahasa Antarmuka Plugin",
		chk_fail_open       => "Anti-Terkunci Fail-Open: jika koneksi server ke Google reCAPTCHA sedang gangguan/timeout, tetap izinkan login dengan username & password yang valid.",
		chk_enabled         => "Aktifkan Google reCAPTCHA v2 di Halaman Login (/cgi/users/login) — disarankan lakukan Tes Kunci di bawah sebelum mencentang.",
		btn_save            => "Simpan Pengaturan",
		btn_clear           => "Hapus Kunci & Nonaktifkan",
		test_title          => "Uji Kunci Langsung (Test Before Activate)",
		test_desc           => "Centang kotak \"I'm not a robot\" di bawah lalu klik \"Tes & Verifikasi Kunci\" untuk memastikan Site Key, Secret Key, dan koneksi HTTPS server ke Google berfungsi 100%.",
		btn_test            => "Tes & Verifikasi Kunci",
		guide_title         => "Panduan & Penanganan Darurat",
		guide_1             => "Buat kunci tipe Challenge (v2) -> \"I'm not a robot\" Checkbox di Google reCAPTCHA Admin Console (https://www.google.com/recaptcha/admin/create) dan daftarkan domain repositori Anda.",
		guide_2             => "Jika lupa mengisi kunci lalu logout, atau kunci dihapus dari Google: sistem otomatis berada pada mode Standby apabila kunci kosong. Untuk menonaktifkan paksa lewat SSH, sunting atau hapus {path} (set \"enabled\": 0).",
		err_helper_missing  => "Helper plugin Teliksandi::Recaptcha tidak tersedia.",
		err_invalid_site    => "Format Site Key tidak valid. Periksa kembali salinan kunci dari Google reCAPTCHA Admin Console.",
		err_invalid_secret  => "Format Secret Key tidak valid. Periksa kembali salinan kunci dari Google reCAPTCHA Admin Console.",
		err_save_failed     => "Gagal menyimpan pengaturan: {err}",
		warn_forced_standby => "Pengaturan disimpan dalam mode STANDBY karena Site Key atau Secret Key belum lengkap. Proteksi Login otomatis ditunda agar Anda tidak terkunci.",
		msg_saved_active    => "Pengaturan tersimpan. Proteksi Google reCAPTCHA v2 di Halaman Login sekarang AKTIF.",
		msg_saved_standby   => "Pengaturan tersimpan (Mode STANDBY — halaman Login tetap normal tanpa reCAPTCHA). Gunakan panel Tes Kunci di bawah sebelum mengaktifkan.",
		err_test_no_keys    => "Simpan Site Key dan Secret Key terlebih dahulu sebelum melakukan uji verifikasi.",
		msg_test_ok         => "UJI BERHASIL! Google reCAPTCHA v2 memverifikasi token Anda{host_part}. Anda sekarang aman mencentang 'Aktifkan Google reCAPTCHA v2 di Halaman Login' dan klik Simpan.",
		err_test_fail       => "Uji verifikasi gagal: {err}. Pastikan Site Key & Secret Key bertipe reCAPTCHA v2 Checkbox dan domain situs ini sudah didaftarkan di Google reCAPTCHA Admin Console.",
		err_clear_fail      => "Gagal menghapus kunci: {err}",
		msg_cleared         => "Site Key & Secret Key dihapus. Plugin kembali ke Mode STANDBY (Login tidak terkunci).",
		msg_lang_updated    => "Bahasa tampilan plugin diubah ke Bahasa Indonesia.",
		login_failed        => "Verifikasi Google reCAPTCHA gagal atau belum dicentang. Silakan centang \"I'm not a robot\" dan coba lagi.",
		err_missing_keys    => "Site Key atau Secret Key belum dikonfigurasi.",
		err_missing_resp    => "Silakan centang kotak verifikasi Google reCAPTCHA terlebih dahulu.",
		err_network         => "Gagal menghubungi server verifikasi Google reCAPTCHA: {err}",
		err_invalid_json    => "Respons JSON dari Google reCAPTCHA tidak valid.",
		err_rejected        => "Verifikasi ditolak oleh Google reCAPTCHA ({codes}).",
	},
);

sub new
{
	my( $class, %params ) = @_;
	my $self = $class->SUPER::new( %params );
	$self->{name} = "Teliksandi Google reCAPTCHA v2 Helper";
	$self->{visible} = "all";
	return $self;
}

sub config_file
{
	my( $self ) = @_;
	my $repo = $self->{repository} || $self->{session};
	return unless $repo;
	my $var_path = $repo->config( "variables_path" );
	return unless defined $var_path && $var_path ne "";
	return "$var_path/teliksandi_recaptcha.json";
}

sub _defaults
{
	my( $self ) = @_;
	my $repo = $self->{repository} || $self->{session};
	my $cfg = ($repo ? $repo->config( "teliksandi_recaptcha" ) : undef) || {};

	return {
		enabled       => $cfg->{enabled} ? 1 : 0,
		protect_login => defined($cfg->{protect_login}) ? ($cfg->{protect_login} ? 1 : 0) : 1,
		site_key      => defined($cfg->{site_key}) ? "$cfg->{site_key}" : "",
		secret_key    => defined($cfg->{secret_key}) ? "$cfg->{secret_key}" : "",
		theme         => ($cfg->{theme} && $cfg->{theme} eq "dark") ? "dark" : "light",
		size          => ($cfg->{size} && $cfg->{size} eq "compact") ? "compact" : "normal",
		lang          => ($cfg->{lang} && $cfg->{lang} =~ /^(auto|id|en)$/) ? $cfg->{lang} : "auto",
		ui_lang       => ($cfg->{ui_lang} && $cfg->{ui_lang} =~ /^(auto|id|en)$/) ? $cfg->{ui_lang} : "auto",
		fail_open     => defined($cfg->{fail_open}) ? ($cfg->{fail_open} ? 1 : 0) : 1,
		timeout       => int($cfg->{timeout} || 8) || 8,
		verified_at   => "",
		verified_host => "",
	};
}

sub get_settings
{
	my( $self ) = @_;
	my $settings = $self->_defaults();
	my $file = $self->config_file();

	if( defined $file && -r $file )
	{
		if( open( my $fh, "<:raw", $file ) )
		{
			local $/;
			my $raw = <$fh>;
			close( $fh );
			my $data = eval { JSON::decode_json( $raw ) };
			if( ref($data) eq "HASH" )
			{
				for my $k (keys %$data)
				{
					next unless exists $settings->{$k};
					$settings->{$k} = $data->{$k} if defined $data->{$k};
				}
			}
		}
	}

	$settings->{enabled}       = $settings->{enabled} ? 1 : 0;
	$settings->{protect_login} = $settings->{protect_login} ? 1 : 0;
	$settings->{fail_open}     = $settings->{fail_open} ? 1 : 0;
	$settings->{theme}         = ($settings->{theme} && $settings->{theme} eq "dark") ? "dark" : "light";
	$settings->{size}          = ($settings->{size} && $settings->{size} eq "compact") ? "compact" : "normal";
	$settings->{lang}          = ($settings->{lang} && $settings->{lang} =~ /^(auto|id|en)$/) ? $settings->{lang} : "auto";
	$settings->{ui_lang}       = ($settings->{ui_lang} && $settings->{ui_lang} =~ /^(auto|id|en)$/) ? $settings->{ui_lang} : "auto";
	$settings->{timeout}       = int($settings->{timeout} || 8);
	$settings->{timeout}       = 8 if $settings->{timeout} < 2 || $settings->{timeout} > 30;
	$settings->{site_key}      =~ s/^\s+|\s+$//g;
	$settings->{secret_key}    =~ s/^\s+|\s+$//g;
	$settings->{verified_at}   = defined($settings->{verified_at}) ? "$settings->{verified_at}" : "";
	$settings->{verified_host} = defined($settings->{verified_host}) ? "$settings->{verified_host}" : "";

	return $settings;
}

sub resolve_ui_lang
{
	my( $self, $settings ) = @_;
	$settings ||= $self->get_settings();
	my $pref = $settings->{ui_lang} || "auto";
	return "id" if $pref eq "id";
	return "en" if $pref eq "en";

	my $repo = $self->{repository} || $self->{session};
	if( $repo )
	{
		my $ep_lang = eval { $repo->get_langid } || "";
		return "id" if $ep_lang =~ /^id/i;
	}
	return "en";
}

sub tr
{
	my( $self, $key, $settings, %vars ) = @_;
	my $lang = $self->resolve_ui_lang( $settings );
	my $str = $DICT{$lang}{$key};
	$str = $DICT{en}{$key} unless defined $str;
	$str = $key unless defined $str;
	for my $vk (keys %vars)
	{
		my $val = defined($vars{$vk}) ? "$vars{$vk}" : "";
		$str =~ s/\{\Q$vk\E\}/$val/g;
	}
	return $str;
}

sub save_settings
{
	my( $self, $new ) = @_;
	return ( 0, "Invalid settings payload" ) unless ref($new) eq "HASH";

	my $file = $self->config_file();
	return ( 0, "Cannot determine repository var directory" ) unless defined $file;

	my $clean = $self->get_settings();
	for my $k (qw/ enabled protect_login site_key secret_key theme size lang ui_lang fail_open timeout verified_at verified_host /)
	{
		$clean->{$k} = $new->{$k} if exists $new->{$k} && defined $new->{$k};
	}

	$clean->{enabled}       = $clean->{enabled} ? 1 : 0;
	$clean->{protect_login} = $clean->{protect_login} ? 1 : 0;
	$clean->{fail_open}     = $clean->{fail_open} ? 1 : 0;
	$clean->{theme}         = ($clean->{theme} eq "dark") ? "dark" : "light";
	$clean->{size}          = ($clean->{size} eq "compact") ? "compact" : "normal";
	$clean->{lang}          = ($clean->{lang} =~ /^(auto|id|en)$/) ? $clean->{lang} : "auto";
	$clean->{ui_lang}       = ($clean->{ui_lang} =~ /^(auto|id|en)$/) ? $clean->{ui_lang} : "auto";
	$clean->{site_key}      =~ s/^\s+|\s+$//g;
	$clean->{secret_key}    =~ s/^\s+|\s+$//g;

	if( length($clean->{site_key}) < 10 || length($clean->{secret_key}) < 10 )
	{
		$clean->{enabled} = 0;
	}

	my $json = eval { JSON->new->utf8->canonical->pretty->encode( $clean ) };
	return ( 0, "JSON encode failed: $@" ) if $@ || !defined $json;

	my $tmp = "$file.tmp.$$." . time();
	my $fh;
	if( !open( $fh, ">:raw", $tmp ) )
	{
		return ( 0, "Cannot write $tmp: $!" );
	}
	print {$fh} $json;
	close( $fh );
	chmod 0660, $tmp;
	if( !rename( $tmp, $file ) )
	{
		unlink( $tmp );
		return ( 0, "Cannot replace $file: $!" );
	}

	return ( 1, $clean );
}

sub has_keys
{
	my( $self, $settings ) = @_;
	$settings ||= $self->get_settings();
	return (
		length($settings->{site_key} || "") >= 10 &&
		length($settings->{secret_key} || "") >= 10
	) ? 1 : 0;
}

sub is_login_active
{
	my( $self, $settings ) = @_;
	$settings ||= $self->get_settings();
	return (
		$settings->{enabled} &&
		$settings->{protect_login} &&
		$self->has_keys( $settings )
	) ? 1 : 0;
}

sub mask_secret
{
	my( $self, $secret ) = @_;
	return "" unless defined $secret && length($secret) > 0;
	return "••••••••" if length($secret) <= 4;
	return "••••••••" . substr( $secret, -4 );
}

sub verify_token
{
	my( $self, $token, $remote_ip, $settings ) = @_;
	$settings ||= $self->get_settings();

	if( !$self->has_keys( $settings ) )
	{
		return {
			ok            => 0,
			network_error => 0,
			errors        => [ "missing-keys" ],
			message       => $self->tr( "err_missing_keys", $settings ),
		};
	}

	$token = "" unless defined $token;
	$token =~ s/^\s+|\s+$//g;
	if( $token eq "" )
	{
		return {
			ok            => 0,
			network_error => 0,
			errors        => [ "missing-input-response" ],
			message       => $self->tr( "err_missing_resp", $settings ),
		};
	}

	my $ua = LWP::UserAgent->new(
		timeout  => int($settings->{timeout} || 8),
		agent    => "EPrints-TeliksandiRecaptcha/1.0",
		ssl_opts => { verify_hostname => 1 },
	);

	my %payload = (
		secret   => $settings->{secret_key},
		response => $token,
	);
	$payload{remoteip} = $remote_ip if defined $remote_ip && $remote_ip ne "";

	my $resp = eval { $ua->post( $VERIFY_URL, \%payload ) };
	if( $@ || !$resp || !$resp->is_success )
	{
		my $err = $@ ? "$@" : ($resp ? $resp->status_line : "Unknown HTTP error");
		return {
			ok            => 0,
			network_error => 1,
			errors        => [ "network-error" ],
			message       => $self->tr( "err_network", $settings, err => $err ),
		};
	}

	my $data = eval { JSON::decode_json( $resp->decoded_content ) };
	if( $@ || ref($data) ne "HASH" )
	{
		return {
			ok            => 0,
			network_error => 1,
			errors        => [ "invalid-json" ],
			message       => $self->tr( "err_invalid_json", $settings ),
		};
	}

	if( $data->{success} )
	{
		return {
			ok            => 1,
			network_error => 0,
			hostname      => $data->{hostname} || "",
			challenge_ts  => $data->{challenge_ts} || "",
			verified_at   => strftime( "%Y-%m-%d %H:%M:%S UTC", gmtime() ),
			errors        => [],
			message       => "Verification succeeded.",
		};
	}

	my $codes = ref($data->{"error-codes"}) eq "ARRAY" ? $data->{"error-codes"} : [ "verification-failed" ];
	return {
		ok            => 0,
		network_error => 0,
		errors        => $codes,
		message       => $self->tr( "err_rejected", $settings, codes => join(", ", @$codes) ),
	};
}

1;
