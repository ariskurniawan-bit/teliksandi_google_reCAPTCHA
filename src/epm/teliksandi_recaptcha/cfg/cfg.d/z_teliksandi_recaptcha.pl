# ==============================================================================
# Teliksandi Google reCAPTCHA v2 (EPM: teliksandi_recaptcha) Configuration
# Protects EPrints internal Login screen (/cgi/users/login) with Google
# reCAPTCHA v2 ("I'm not a robot" Checkbox) + 4-Layer Anti-Lockout Safeguards.
# Keys are managed safely via Admin -> Config Tools -> Teliksandi reCAPTCHA
# and stored in <archive>/var/teliksandi_recaptcha.json (0660).
# ==============================================================================

$c->{teliksandi_recaptcha} = {
	# Starts safely in STANDBY mode until Site Key & Secret Key are configured
	# and explicitly enabled via Admin -> Config Tools -> Teliksandi reCAPTCHA.
	enabled       => 0,
	protect_login => 1,
	site_key      => "",
	secret_key    => "",
	theme         => "light",
	size          => "normal",
	lang          => "auto",
	ui_lang       => "auto",
	fail_open     => 1,
	timeout       => 8,
};

# Enable all Teliksandi Google reCAPTCHA plugins
$c->{plugins}->{"Teliksandi::Recaptcha"}->{params}->{disable} = 0;
$c->{plugins}->{"Screen::Login::TeliksandiRecaptcha"}->{params}->{disable} = 0;
$c->{plugins}->{"Screen::Admin::TeliksandiRecaptcha"}->{params}->{disable} = 0;
$c->{plugins}->{"Screen::EPMC::TeliksandiRecaptcha"}->{params}->{disable} = 0;

# Non-destructively route EPrints internal login screen through our wrapper
$c->{plugin_alias_map}->{"Screen::Login::Internal"} = "Screen::Login::TeliksandiRecaptcha";
$c->{plugin_alias_map}->{"Screen::Login::TeliksandiRecaptcha"} = undef;
