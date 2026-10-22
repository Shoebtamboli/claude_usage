# Security Considerations

## SSL Certificate Verification

### Default Configuration

By default, `claude_usage` **disables SSL certificate verification** (`verify_ssl = false`) when fetching pricing data from the LiteLLM API. This decision was made for the following reasons:

#### Why SSL Verification is Disabled by Default

1. **macOS Certificate Issues**: Many macOS systems have outdated SSL certificates that cause verification failures when connecting to GitHub's raw content URLs
2. **Read-Only Public Data**: The pricing data is fetched from a public GitHub repository (read-only)
3. **Better User Experience**: Works out-of-the-box for most users without requiring system-level certificate updates

#### Security Implications

- **Risk**: With SSL verification disabled, a man-in-the-middle attack could theoretically inject false pricing data
- **Impact**: This would only affect cost calculations displayed in your app - **no sensitive data is transmitted**
- **Mitigation**: Pricing data is cached for 1 hour, limiting exposure window

### Enabling SSL Verification (Recommended for Production)

If your system has up-to-date SSL certificates, you can enable SSL verification:

```ruby
# config/initializers/claude_usage.rb
ClaudeUsage.configure do |config|
  config.verify_ssl = true  # Enable SSL certificate verification
end
```

### Fixing macOS SSL Certificate Issues

If you want to enable SSL verification but encounter certificate errors, update your system certificates:

#### Option 1: Update OpenSSL Certificates (Homebrew)

```bash
brew update
brew upgrade openssl@3
```

#### Option 2: Install Certificates via RVM (if using RVM)

```bash
rvm osx-ssl-certs update all
```

#### Option 3: Install Certificate Bundle

```bash
# Download latest CA bundle
curl -o ~/.ssl/cacert.pem https://curl.se/ca/cacert.pem

# Configure Ruby to use it
export SSL_CERT_FILE=~/.ssl/cacert.pem
```

Then restart your Rails server and enable SSL verification.

### Testing SSL Verification

After enabling SSL verification, test that it works:

```bash
rake claude_usage:clear_cache
rake claude_usage:test_fetch
```

If you see certificate errors, either:
1. Fix your certificates (recommended for production)
2. Keep `verify_ssl = false` for development

## Data Privacy

### What Data is Accessed?

- **Local Data**: JSONL files in `~/.config/claude/projects/` (your Claude Code usage logs)
- **Remote Data**: Public pricing data from `https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json`

### What Data is Transmitted?

- **HTTPS GET Request**: Only to fetch pricing data (no authentication, no user data sent)
- **No Analytics**: This gem does not send any usage data or analytics anywhere

### What Data is Stored?

- **Rails Cache**: Pricing data is cached in your Rails cache (memory/Redis/file cache)
- **No Database**: No persistent storage of usage data (reads directly from JSONL files)

## Production Deployment Recommendations

1. **Enable Offline Mode** (recommended for production):
   ```ruby
   config.offline_mode = true
   ```
   This prevents API calls in production and uses only cached pricing.

2. **Pre-warm the Cache** in your deployment script:
   ```bash
   rake claude_usage:clear_cache
   rails runner "ClaudeUsage::LiteLLMPricingFetcher.new.fetch_pricing_data"
   ```

3. **Enable SSL Verification** if your production environment has proper certificates:
   ```ruby
   config.verify_ssl = Rails.env.production?
   ```

4. **Monitor Pricing Changes**: Set up a weekly job to refresh pricing:
   ```ruby
   # config/schedule.rb (with whenever gem)
   every :sunday, at: '3am' do
     rake 'claude_usage:clear_cache'
   end
   ```

## Reporting Security Issues

If you discover a security vulnerability, please email: shoebtamboli98@gmail.com

**Please do not** open a public GitHub issue for security vulnerabilities.

## Security Checklist for Public Deployment

- [ ] Review SSL verification setting for your environment
- [ ] Enable offline mode in production
- [ ] Ensure JSONL files are not publicly accessible
- [ ] Consider rate limiting the `/claude-usage` endpoint
- [ ] Add authentication to usage dashboard if needed
- [ ] Review Rails cache configuration (ensure it's not publicly accessible)

## Third-Party Dependencies

- **httparty** (~> 0.21): Well-maintained HTTP client library
- **rails** (>= 6.0): Ruby on Rails framework

Both dependencies are widely used and actively maintained. Keep them updated:

```bash
bundle update httparty rails
```
