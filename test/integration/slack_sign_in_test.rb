require 'test_helper'

# Exercises the real Slack OpenID Connect strategy against stubbed Slack endpoints.
class SlackSignInTest < ActionDispatch::IntegrationTest
  TEAM = 'T2FCSKL3Z'.freeze

  setup do
    OmniAuth.config.test_mode = false
    stub_request(:post, 'https://slack.com/api/openid.connect.token')
      .to_return(json(ok: true, access_token: 'xoxp-token', token_type: 'Bearer', id_token: 'jwt'))
  end

  teardown { OmniAuth.config.test_mode = true }

  test 'signs in an existing user by their legacy uid' do
    Identity.create!(uid: "U123-#{TEAM}", provider: 'slack', user: users(:admin))
    stub_user_info(team: TEAM)

    assert_no_difference -> { User.count } do
      sign_in_with_slack
    end
    assert_redirected_to '/league'
    assert_equal 'Signed in!', flash[:notice]
  end

  test 'registers a new user from their Slack profile' do
    stub_user_info(team: TEAM)

    assert_difference -> { User.count } do
      sign_in_with_slack
    end
    user = Identity.find_by!(uid: "U123-#{TEAM}").user
    assert_equal 'Jane Doe', user.name
    assert_equal 'Jane', user.display_name
    assert_equal 'jane@example.com', user.email
    assert_equal 'U123', user.slack_id
    assert_equal 'https://avatars.example/jane.png', user.slack_avatar
    assert user.league_eligible
  end

  test 'rejects sign-ins from another workspace' do
    stub_user_info(team: 'TOTHER')

    assert_no_difference -> { Identity.count } do
      sign_in_with_slack
    end
    assert_redirected_to %r{/auth/failure}
  end

  private

  def sign_in_with_slack
    post '/auth/slack'
    location = URI(response.location)
    assert_equal 'slack.com', location.host
    query = Rack::Utils.parse_query(location.query)
    assert_equal TEAM, query['team']
    assert_equal 'openid email profile', query['scope']

    get '/auth/slack/callback', params: { code: 'abc', state: query['state'] }
  end

  def stub_user_info(team:)
    stub_request(:get, 'https://slack.com/api/openid.connect.userInfo')
      .with(headers: { 'Authorization' => 'Bearer xoxp-token' })
      .to_return(json(
        ok: true,
        sub: 'U123',
        'https://slack.com/user_id' => 'U123',
        'https://slack.com/team_id' => team,
        email: 'jane@example.com',
        name: 'Jane Doe',
        given_name: 'Jane',
        picture: 'https://avatars.example/jane.png'
      ))
  end

  def json(body)
    { status: 200, body: body.to_json, headers: { 'Content-Type' => 'application/json' } }
  end
end
