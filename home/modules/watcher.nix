{...}: {
  # The keys that deploy the box's outside watcher (a Cloudflare Worker that
  # reaches the operator by a Telegram bot). A running watcher holds its own
  # copies, so these entries are needed only to deploy it, and every shell
  # and agent session on this laptop sees them: drop them once it is live.
  secretEnv."cloudflare-api-token" = "CLOUDFLARE_API_TOKEN";
  secretEnv."cloudflare-account-id" = "CLOUDFLARE_ACCOUNT_ID";
  secretEnv."telegram-watcher-bot-token" = "TELEGRAM_BOT_TOKEN";
}
