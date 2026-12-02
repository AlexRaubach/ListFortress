require Rails.root.join('lib/omniauth/strategies/slack')

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :slack, ENV['slack_client_id'], ENV['slack_client_secret'], team: 'T2FCSKL3Z'
end
