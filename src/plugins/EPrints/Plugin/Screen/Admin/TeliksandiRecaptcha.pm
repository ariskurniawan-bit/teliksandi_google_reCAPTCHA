package EPrints::Plugin::Screen::Admin::TeliksandiRecaptcha;

use strict;
use warnings;

use EPrints::Plugin::Screen;
our @ISA = qw( EPrints::Plugin::Screen );

sub new
{
	my( $class, %params ) = @_;

	my $self = $class->SUPER::new( %params );

	$self->{actions} = [qw/ save_settings test_keys clear_keys set_lang_en set_lang_id /];

	$self->{appears} = [
		{
			place    => "admin_actions_config",
			position => 1265,
		},
	];

	return $self;
}

sub can_be_viewed
{
	my( $self ) = @_;
	return $self->allow( "config/edit/perl" );
}

sub allow_save_settings { shift->can_be_viewed }
sub allow_test_keys     { shift->can_be_viewed }
sub allow_clear_keys    { shift->can_be_viewed }
sub allow_set_lang_en   { shift->can_be_viewed }
sub allow_set_lang_id   { shift->can_be_viewed }

sub _switch_ui_lang
{
	my( $self, $target_lang ) = @_;

	my $repo = $self->{repository};
	my $processor = $self->{processor};
	$processor->{screenid} = "Admin::TeliksandiRecaptcha";

	my $helper = $repo->plugin( "Teliksandi::Recaptcha" );
	if( !$helper )
	{
		$processor->add_message( "error", $repo->make_text( "Teliksandi::Recaptcha helper plugin is not available." ) );
		return;
	}

	my( $ok, $res ) = $helper->save_settings({ ui_lang => $target_lang });
	if( !$ok )
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_save_failed", undef, err => $res ) ) );
		return;
	}
	$processor->add_message( "message", $repo->make_text( $helper->tr( "msg_lang_updated", $res ) ) );
}

sub action_set_lang_en { shift->_switch_ui_lang( "en" ); }
sub action_set_lang_id { shift->_switch_ui_lang( "id" ); }

sub action_save_settings
{
	my( $self ) = @_;

	my $repo = $self->{repository};
	my $processor = $self->{processor};
	$processor->{screenid} = "Admin::TeliksandiRecaptcha";

	my $helper = $repo->plugin( "Teliksandi::Recaptcha" );
	if( !$helper )
	{
		$processor->add_message( "error", $repo->make_text( "Teliksandi::Recaptcha helper plugin is not available." ) );
		return;
	}

	my $cur = $helper->get_settings();
	my $site_key = $repo->param( "ts_rc_site_key" );
	my $secret_key = $repo->param( "ts_rc_secret_key" );
	my $theme = $repo->param( "ts_rc_theme" ) || "light";
	my $size = $repo->param( "ts_rc_size" ) || "normal";
	my $lang = $repo->param( "ts_rc_lang" ) || "auto";
	my $ui_lang = $repo->param( "ts_rc_ui_lang" ) || $cur->{ui_lang} || "auto";
	my $fail_open = $repo->param( "ts_rc_fail_open" ) ? 1 : 0;
	my $enabled = $repo->param( "ts_rc_enabled" ) ? 1 : 0;

	$site_key = "" unless defined $site_key;
	$secret_key = "" unless defined $secret_key;
	$site_key =~ s/^\s+|\s+$//g;
	$secret_key =~ s/^\s+|\s+$//g;

	my $lang_ctx = { %$cur, ui_lang => $ui_lang };

	if( $site_key ne "" && $site_key !~ /^[A-Za-z0-9_-]{10,120}$/ )
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_invalid_site", $lang_ctx ) ) );
		return;
	}

	if( $secret_key ne "" && $secret_key !~ /^[A-Za-z0-9_-]{10,120}$/ )
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_invalid_secret", $lang_ctx ) ) );
		return;
	}

	my $final_secret = $secret_key ne "" ? $secret_key : $cur->{secret_key};
	my $keys_changed = ($site_key ne ($cur->{site_key} || "") || $final_secret ne ($cur->{secret_key} || "")) ? 1 : 0;

	my $missing_keys = (length($site_key) < 10 || length($final_secret) < 10) ? 1 : 0;
	my $forced_standby = 0;
	if( $enabled && $missing_keys )
	{
		$enabled = 0;
		$forced_standby = 1;
	}

	my %payload = (
		enabled       => $enabled,
		protect_login => 1,
		site_key      => $site_key,
		secret_key    => $final_secret,
		theme         => $theme,
		size          => $size,
		lang          => $lang,
		ui_lang       => $ui_lang,
		fail_open     => $fail_open,
	);
	if( $keys_changed )
	{
		$payload{verified_at} = "";
		$payload{verified_host} = "";
	}

	my( $ok, $res ) = $helper->save_settings( \%payload );
	if( !$ok )
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_save_failed", $lang_ctx, err => $res ) ) );
		return;
	}

	if( $forced_standby )
	{
		$processor->add_message( "warning", $repo->make_text( $helper->tr( "warn_forced_standby", $res ) ) );
	}
	elsif( $res->{enabled} )
	{
		$processor->add_message( "message", $repo->make_text( $helper->tr( "msg_saved_active", $res ) ) );
	}
	else
	{
		$processor->add_message( "message", $repo->make_text( $helper->tr( "msg_saved_standby", $res ) ) );
	}
}

sub action_test_keys
{
	my( $self ) = @_;

	my $repo = $self->{repository};
	my $processor = $self->{processor};
	$processor->{screenid} = "Admin::TeliksandiRecaptcha";

	my $helper = $repo->plugin( "Teliksandi::Recaptcha" );
	if( !$helper )
	{
		$processor->add_message( "error", $repo->make_text( "Teliksandi::Recaptcha helper plugin is not available." ) );
		return;
	}

	my $settings = $helper->get_settings();
	if( !$helper->has_keys( $settings ) )
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_test_no_keys", $settings ) ) );
		return;
	}

	my $token = $repo->param( "g-recaptcha-response" );
	my $remote_ip = eval { $repo->remote_ip } || "";
	my $res = $helper->verify_token( $token, $remote_ip, $settings );

	if( $res->{ok} )
	{
		$helper->save_settings({
			verified_at   => $res->{verified_at} || "",
			verified_host => $res->{hostname} || "",
		});
		my $host_part = $res->{hostname} ? $helper->tr( "verified_host_part", $settings, host => $res->{hostname} ) : "";
		$processor->add_message( "message", $repo->make_text( $helper->tr( "msg_test_ok", $settings, host_part => $host_part ) ) );
	}
	else
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_test_fail", $settings, err => ($res->{message} || "Unknown error") ) ) );
	}
}

sub action_clear_keys
{
	my( $self ) = @_;

	my $repo = $self->{repository};
	my $processor = $self->{processor};
	$processor->{screenid} = "Admin::TeliksandiRecaptcha";

	my $helper = $repo->plugin( "Teliksandi::Recaptcha" );
	if( !$helper )
	{
		$processor->add_message( "error", $repo->make_text( "Teliksandi::Recaptcha helper plugin is not available." ) );
		return;
	}

	my $cur = $helper->get_settings();
	my( $ok, $res ) = $helper->save_settings({
		enabled       => 0,
		site_key      => "",
		secret_key    => "",
		verified_at   => "",
		verified_host => "",
	});
	if( !$ok )
	{
		$processor->add_message( "error", $repo->make_text( $helper->tr( "err_clear_fail", $cur, err => $res ) ) );
		return;
	}

	$processor->add_message( "message", $repo->make_text( $helper->tr( "msg_cleared", $res ) ) );
}

sub _el
{
	my( $repo, $tag, $text, %attrs ) = @_;
	my $node = $repo->make_element( $tag, %attrs );
	$node->appendChild( $repo->make_text( $text ) ) if defined $text && $text ne "";
	return $node;
}

sub render
{
	my( $self ) = @_;

	my $repo = $self->{repository};
	my $frag = $repo->make_doc_fragment;

	my $helper = $repo->plugin( "Teliksandi::Recaptcha" );
	if( !$helper )
	{
		$frag->appendChild( _el( $repo, "p", "Teliksandi::Recaptcha helper plugin is not available.", class => "ep_msg_error_content" ) );
		return $frag;
	}

	my $s = $helper->get_settings();
	my $ui_lang = $helper->resolve_ui_lang( $s );
	my $has_keys = $helper->has_keys( $s );
	my $is_active = $helper->is_login_active( $s );
	my $masked_secret = $helper->mask_secret( $s->{secret_key} );
	my $cfg_path = $helper->config_file() || "(var/teliksandi_recaptcha.json)";

	my $wrap = $repo->make_element( "div", class => "ts-rc-admin-wrap" );

	# Language Switcher Bar (1-click English / Bahasa Indonesia)
	my $lang_form = $self->render_form;
	$lang_form->setAttribute( "class", "ts-rc-lang-bar" );
	$lang_form->appendChild( _el( $repo, "span", $helper->tr( "lang_switch_label", $s ) . ":", class => "ts-rc-lang-lbl" ) );
	$lang_form->appendChild( $repo->make_element(
		"input",
		type  => "submit",
		name  => "_action_set_lang_en",
		value => "English",
		class => "ts-rc-lang-btn" . ($ui_lang eq "en" ? " is-active" : ""),
	) );
	$lang_form->appendChild( $repo->make_element(
		"input",
		type  => "submit",
		name  => "_action_set_lang_id",
		value => "Bahasa Indonesia",
		class => "ts-rc-lang-btn" . ($ui_lang eq "id" ? " is-active" : ""),
	) );
	$wrap->appendChild( $lang_form );

	# 1. Status Card
	my $status_card = $repo->make_element( "div", class => "ts-rc-card ts-rc-status-card" );
	my $status_head = $repo->make_element( "div", class => "ts-rc-card-head" );
	$status_head->appendChild( _el( $repo, "h2", $helper->tr( "status_title", $s ) ) );
	if( $is_active )
	{
		$status_head->appendChild( _el( $repo, "span", $helper->tr( "badge_active", $s ), class => "ts-rc-badge ts-rc-badge-active" ) );
	}
	elsif( $has_keys )
	{
		$status_head->appendChild( _el( $repo, "span", $helper->tr( "badge_ready", $s ), class => "ts-rc-badge ts-rc-badge-ready" ) );
	}
	else
	{
		$status_head->appendChild( _el( $repo, "span", $helper->tr( "badge_standby", $s ), class => "ts-rc-badge ts-rc-badge-standby" ) );
	}
	$status_card->appendChild( $status_head );

	my $fail_txt = $s->{fail_open} ? $helper->tr( "fail_open_on", $s ) : $helper->tr( "fail_open_off", $s );
	my $status_desc = $is_active
		? $helper->tr( "status_active_desc", $s, fail_open => $fail_txt )
		: ($has_keys ? $helper->tr( "status_ready_desc", $s ) : $helper->tr( "status_standby_desc", $s ));
	$status_card->appendChild( _el( $repo, "p", $status_desc, class => "ts-rc-muted" ) );

	if( $s->{verified_at} )
	{
		my $host_part = $s->{verified_host} ? $helper->tr( "verified_host_part", $s, host => $s->{verified_host} ) : "";
		$status_card->appendChild( _el(
			$repo, "div",
			$helper->tr( "verified_note", $s, at => $s->{verified_at}, host_part => $host_part ),
			class => "ts-rc-verified-note"
		) );
	}
	$wrap->appendChild( $status_card );

	# 2. Settings Form Card
	my $form_card = $repo->make_element( "div", class => "ts-rc-card" );
	$form_card->appendChild( _el( $repo, "h2", $helper->tr( "cfg_title", $s ) ) );

	my $form = $self->render_form;
	my $grid = $repo->make_element( "div", class => "ts-rc-grid" );

	# Site Key
	my $f_site = $repo->make_element( "div", class => "ts-rc-field ts-rc-col-span" );
	$f_site->appendChild( _el( $repo, "label", $helper->tr( "lbl_site_key", $s ), for => "ts_rc_site_key" ) );
	$f_site->appendChild( $repo->make_element(
		"input",
		type         => "text",
		id           => "ts_rc_site_key",
		name         => "ts_rc_site_key",
		value        => $s->{site_key},
		placeholder  => $helper->tr( "ph_site_key", $s ),
		autocomplete => "off",
	) );
	$grid->appendChild( $f_site );

	# Secret Key
	my $f_sec = $repo->make_element( "div", class => "ts-rc-field ts-rc-col-span" );
	$f_sec->appendChild( _el( $repo, "label", $helper->tr( "lbl_secret_key", $s ), for => "ts_rc_secret_key" ) );
	$f_sec->appendChild( $repo->make_element(
		"input",
		type         => "password",
		id           => "ts_rc_secret_key",
		name         => "ts_rc_secret_key",
		value        => "",
		placeholder  => ($masked_secret
			? $helper->tr( "ph_secret_saved", $s, masked => $masked_secret )
			: $helper->tr( "ph_secret_empty", $s )),
		autocomplete => "new-password",
	) );
	$f_sec->appendChild( _el(
		$repo, "small",
		($masked_secret
			? $helper->tr( "hint_secret_saved", $s, masked => $masked_secret, path => $cfg_path )
			: $helper->tr( "hint_secret_empty", $s, path => $cfg_path )),
		class => "ts-rc-hint"
	) );
	$grid->appendChild( $f_sec );

	# Theme
	my $f_theme = $repo->make_element( "div", class => "ts-rc-field" );
	$f_theme->appendChild( _el( $repo, "label", $helper->tr( "lbl_theme", $s ), for => "ts_rc_theme" ) );
	my $sel_theme = $repo->make_element( "select", id => "ts_rc_theme", name => "ts_rc_theme" );
	for my $opt ( [ "light", $helper->tr( "opt_theme_light", $s ) ], [ "dark", $helper->tr( "opt_theme_dark", $s ) ] )
	{
		my %a = ( value => $opt->[0] );
		$a{selected} = "selected" if $s->{theme} eq $opt->[0];
		$sel_theme->appendChild( _el( $repo, "option", $opt->[1], %a ) );
	}
	$f_theme->appendChild( $sel_theme );
	$grid->appendChild( $f_theme );

	# Size
	my $f_size = $repo->make_element( "div", class => "ts-rc-field" );
	$f_size->appendChild( _el( $repo, "label", $helper->tr( "lbl_size", $s ), for => "ts_rc_size" ) );
	my $sel_size = $repo->make_element( "select", id => "ts_rc_size", name => "ts_rc_size" );
	for my $opt ( [ "normal", $helper->tr( "opt_size_normal", $s ) ], [ "compact", $helper->tr( "opt_size_compact", $s ) ] )
	{
		my %a = ( value => $opt->[0] );
		$a{selected} = "selected" if $s->{size} eq $opt->[0];
		$sel_size->appendChild( _el( $repo, "option", $opt->[1], %a ) );
	}
	$f_size->appendChild( $sel_size );
	$grid->appendChild( $f_size );

	# Captcha Language
	my $f_lang = $repo->make_element( "div", class => "ts-rc-field" );
	$f_lang->appendChild( _el( $repo, "label", $helper->tr( "lbl_captcha_lang", $s ), for => "ts_rc_lang" ) );
	my $sel_lang = $repo->make_element( "select", id => "ts_rc_lang", name => "ts_rc_lang" );
	for my $opt (
		[ "auto", $helper->tr( "opt_captcha_auto", $s ) ],
		[ "id",   $helper->tr( "opt_captcha_id", $s ) ],
		[ "en",   $helper->tr( "opt_captcha_en", $s ) ],
	)
	{
		my %a = ( value => $opt->[0] );
		$a{selected} = "selected" if $s->{lang} eq $opt->[0];
		$sel_lang->appendChild( _el( $repo, "option", $opt->[1], %a ) );
	}
	$f_lang->appendChild( $sel_lang );
	$grid->appendChild( $f_lang );

	# UI Language
	my $f_ui = $repo->make_element( "div", class => "ts-rc-field" );
	$f_ui->appendChild( _el( $repo, "label", $helper->tr( "lbl_ui_lang", $s ), for => "ts_rc_ui_lang" ) );
	my $sel_ui = $repo->make_element( "select", id => "ts_rc_ui_lang", name => "ts_rc_ui_lang" );
	for my $opt (
		[ "auto", $helper->tr( "lang_auto", $s ) ],
		[ "en",   $helper->tr( "lang_en", $s ) ],
		[ "id",   $helper->tr( "lang_id", $s ) ],
	)
	{
		my %a = ( value => $opt->[0] );
		$a{selected} = "selected" if $s->{ui_lang} eq $opt->[0];
		$sel_ui->appendChild( _el( $repo, "option", $opt->[1], %a ) );
	}
	$f_ui->appendChild( $sel_ui );
	$grid->appendChild( $f_ui );

	$form->appendChild( $grid );

	# Checkboxes
	my $checks = $repo->make_element( "div", class => "ts-rc-checks" );

	my $lbl_fail = $repo->make_element( "label", class => "ts-rc-check-row" );
	my %fa = ( type => "checkbox", name => "ts_rc_fail_open", value => "1" );
	$fa{checked} = "checked" if $s->{fail_open};
	$lbl_fail->appendChild( $repo->make_element( "input", %fa ) );
	$lbl_fail->appendChild( _el( $repo, "span", $helper->tr( "chk_fail_open", $s ) ) );
	$checks->appendChild( $lbl_fail );

	my $lbl_en = $repo->make_element( "label", class => "ts-rc-check-row ts-rc-check-primary" );
	my %ea = ( type => "checkbox", name => "ts_rc_enabled", value => "1" );
	$ea{checked} = "checked" if $s->{enabled};
	$lbl_en->appendChild( $repo->make_element( "input", %ea ) );
	$lbl_en->appendChild( _el( $repo, "span", $helper->tr( "chk_enabled", $s ) ) );
	$checks->appendChild( $lbl_en );

	$form->appendChild( $checks );

	# Action Buttons
	my $btns = $repo->make_element( "div", class => "ts-rc-actions" );
	$btns->appendChild( $repo->make_element(
		"input",
		type  => "submit",
		name  => "_action_save_settings",
		value => $helper->tr( "btn_save", $s ),
		class => "ep_form_action_button",
	) );
	if( $has_keys )
	{
		$btns->appendChild( $repo->make_element(
			"input",
			type  => "submit",
			name  => "_action_clear_keys",
			value => $helper->tr( "btn_clear", $s ),
			class => "ep_form_action_button ts-rc-btn-danger",
		) );
	}
	$form->appendChild( $btns );
	$form_card->appendChild( $form );
	$wrap->appendChild( $form_card );

	# 3. Live Self-Test Card (shown when keys exist)
	if( $has_keys )
	{
		my $test_card = $repo->make_element( "div", class => "ts-rc-card" );
		$test_card->appendChild( _el( $repo, "h2", $helper->tr( "test_title", $s ) ) );
		$test_card->appendChild( _el( $repo, "p", $helper->tr( "test_desc", $s ), class => "ts-rc-muted" ) );

		my $tform = $self->render_form;
		my $tbox = $repo->make_element( "div", class => "ts-rc-test-box" );
		$tbox->appendChild( $repo->make_element(
			"div",
			class          => "g-recaptcha",
			"data-sitekey" => $s->{site_key},
			"data-theme"   => $s->{theme},
			"data-size"    => $s->{size},
		) );
		my $api_src = "https://www.google.com/recaptcha/api.js";
		$api_src .= "?hl=" . $s->{lang} if $s->{lang} && $s->{lang} ne "auto";
		$tbox->appendChild( $repo->make_element( "script", src => $api_src, async => "async", defer => "defer" ) );
		$tform->appendChild( $tbox );

		my $tbtns = $repo->make_element( "div", class => "ts-rc-actions" );
		$tbtns->appendChild( $repo->make_element(
			"input",
			type  => "submit",
			name  => "_action_test_keys",
			value => $helper->tr( "btn_test", $s ),
			class => "ep_form_action_button",
		) );
		$tform->appendChild( $tbtns );
		$test_card->appendChild( $tform );
		$wrap->appendChild( $test_card );
	}

	# 4. Guide & Emergency Card
	my $guide_card = $repo->make_element( "div", class => "ts-rc-card ts-rc-guide-card" );
	$guide_card->appendChild( _el( $repo, "h2", $helper->tr( "guide_title", $s ) ) );
	my $ul = $repo->make_element( "ul", class => "ts-rc-guide-list" );
	$ul->appendChild( _el( $repo, "li", $helper->tr( "guide_1", $s ) ) );
	$ul->appendChild( _el( $repo, "li", $helper->tr( "guide_2", $s, path => $cfg_path ) ) );
	$guide_card->appendChild( $ul );
	$wrap->appendChild( $guide_card );

	$frag->appendChild( $wrap );
	return $frag;
}

1;
