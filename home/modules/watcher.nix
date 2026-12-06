{...}: {
  # The keys that deploy the box's outside watcher (a Cloudflare Worker that
  # reaches the operator by a Telegram bot). A running watcher holds its own
  # copies, so they are needed only to deploy it: `yo with watcher -- …`.
  yo.services.watcher = {
    CLOUDFLARE_API_TOKEN = "cloudflare-api-token";
    CLOUDFLARE_ACCOUNT_ID = "cloudflare-account-id";
    TELEGRAM_BOT_TOKEN = "telegram-watcher-bot-token";
  };
}
