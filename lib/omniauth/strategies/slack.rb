require 'omniauth-oauth2'

module OmniAuth
  module Strategies
    # "Sign in with Slack" using Slack's OpenID Connect endpoints.
    # https://docs.slack.dev/authentication/sign-in-with-slack/
    #
    # Replaces the unmaintained ginjo-omniauth-slack gem. The uid keeps that
    # gem's "<user id>-<team id>" format so existing identities still match.
    class Slack < OmniAuth::Strategies::OAuth2
      class Error < StandardError; end

      option :name, 'slack'
      option :scope, 'openid email profile'
      option :client_options, {
        site: 'https://slack.com',
        authorize_url: '/openid/connect/authorize',
        token_url: '/api/openid.connect.token',
        auth_scheme: :request_body
      }
      # Workspace ID (e.g. "T0123ABCD"). When set, Slack preselects that
      # workspace and sign-ins from any other workspace are rejected.
      option :team, nil

      uid { "#{user_id}-#{team_id}" }

      info do
        {
          name: raw_info['name'],
          email: raw_info['email'],
          nickname: raw_info['given_name'].presence || raw_info['name'],
          image: raw_info['picture'],
          user_id: user_id,
          team_id: team_id,
          team_name: raw_info['https://slack.com/team_name']
        }
      end

      extra { { raw_info: raw_info } }

      def authorize_params
        super.tap { |params| params[:team] = options.team if options.team.present? }
      end

      def callback_phase
        super
      rescue Error => e
        fail!(:invalid_credentials, e)
      end

      def raw_info
        @raw_info ||= begin
          info = access_token.get('/api/openid.connect.userInfo').parsed
          raise Error, "Slack userInfo failed: #{info['error']}" unless info['ok']
          if options.team.present? && info['https://slack.com/team_id'] != options.team
            raise Error, 'Signed in to the wrong Slack workspace'
          end

          info
        end
      end

      # Slack requires redirect_uri to match exactly, so leave off the query
      # string omniauth-oauth2 would otherwise include.
      def callback_url
        full_host + callback_path
      end

      private

      def user_id
        raw_info['https://slack.com/user_id'] || raw_info['sub']
      end

      def team_id
        raw_info['https://slack.com/team_id']
      end
    end
  end
end
