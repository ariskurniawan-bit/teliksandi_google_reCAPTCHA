package EPrints::Plugin::Screen::Login::TeliksandiRecaptcha;

use strict;
use warnings;

use EPrints::Plugin::Screen::Login;
use EPrints::Plugin::Screen::Register;
use EPrints::Plugin::Screen::Login::Internal;
our @ISA = qw( EPrints::Plugin::Screen::Login::Internal );

sub render
{
	my( $self, %bits ) = @_;

	my $form = $self->SUPER::render( %bits );
	my $repo = $self->{repository};
	return $form unless $repo;

	my $helper = eval { $repo->plugin( "Teliksandi::Recaptcha" ) };
	return $form unless $helper;

	my $settings = $helper->get_settings();
	return $form unless $helper->is_login_active( $settings );

	my $wrap = $repo->make_element( "div", class => "ts-rc-login-wrap" );
	my $widget = $repo->make_element(
		"div",
		class          => "g-recaptcha",
		"data-sitekey" => $settings->{site_key},
		"data-theme"   => $settings->{theme},
		"data-size"    => $settings->{size},
	);
	$wrap->appendChild( $widget );

	my $api_src = "https://www.google.com/recaptcha/api.js";
	if( $settings->{lang} && $settings->{lang} ne "auto" )
	{
		$api_src .= "?hl=" . $settings->{lang};
	}
	my $script = $repo->make_element(
		"script",
		src   => $api_src,
		async => "async",
		defer => "defer",
	);
	$wrap->appendChild( $script );

	my @tables = $form->getElementsByTagName( "table" );
	if( @tables )
	{
		my $table = $tables[0];
		my $parent = $table->parentNode;
		if( $parent )
		{
			my $next = $table->nextSibling;
			if( $next )
			{
				$parent->insertBefore( $wrap, $next );
			}
			else
			{
				$parent->appendChild( $wrap );
			}
			return $form;
		}
	}

	$form->appendChild( $wrap );
	return $form;
}

sub action_login
{
	my( $self ) = @_;

	my $repo = $self->{repository};
	my $processor = $self->{processor};

	my $helper = $repo ? eval { $repo->plugin( "Teliksandi::Recaptcha" ) } : undef;
	if( $helper )
	{
		my $settings = $helper->get_settings();
		if( $helper->is_login_active( $settings ) )
		{
			my $token = $repo->param( "g-recaptcha-response" );
			my $remote_ip = eval { $repo->remote_ip } || "";
			my $res = $helper->verify_token( $token, $remote_ip, $settings );

			if( !$res->{ok} )
			{
				if( $res->{network_error} && $settings->{fail_open} )
				{
					$repo->log( "Teliksandi::Recaptcha fail-open triggered on login: " . ($res->{message} || "network error") );
				}
				else
				{
					$processor->{screenid} = "Login";
					my $ui_lang = $helper->resolve_ui_lang( $settings );
					my $err_dom = ($ui_lang eq "id")
						? $repo->make_text( $helper->tr( "login_failed", $settings ) )
						: $repo->html_phrase( "Plugin/Screen/Login/TeliksandiRecaptcha:failed" );
					$processor->add_message( "error", $err_dom );
					return;
				}
			}
		}
	}

	return $self->SUPER::action_login;
}

1;
