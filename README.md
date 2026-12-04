# Telegram Bot API Server Setup

This guide covers only the essential setup: obtaining `api_id` and `api_hash`, configuring the domain and `.env` file, and enabling HTTPS with Caddy.

## 1. Get API ID and API Hash

1. Open [my.telegram.org](https://my.telegram.org).
2. Sign in with your Telegram phone number.
3. Open **API development tools**.
4. Create an application.
5. Save the displayed `api_id` and `api_hash`.

These credentials are different from the bot token obtained from `@BotFather`. Keep your `api_hash` private.

## 2. Point a Domain to the Server

In your domain's DNS panel, create an `A` record:

| Type | Name | Value |
|---|---|---|
| A | `telegram-api` | VPS public IP address |

In this example, the resulting domain is `telegram-api.example.com`. Replace it with your own domain. If you use Cloudflare, temporarily set the record to **DNS only** while Caddy obtains the SSL certificate.

Check DNS resolution:

```bash
dig +short telegram-api.example.com
```

The command should return your server's public IP address.

## 3. Prepare the Server and Configure `.env`

The Ubuntu VPS must have Docker Engine and the Docker Compose plugin installed. Upload or clone the project to the server, then enter the project directory.

Create the environment file from the example:

```bash
cp .env.example .env
nano .env
```

Set these values:

```dotenv
DOMAIN=telegram-api.example.com
TELEGRAM_API_ID=12345678
TELEGRAM_API_HASH=YOUR_API_HASH
```

- `DOMAIN`: The domain pointed to your VPS in the previous step.
- `TELEGRAM_API_ID`: The numeric ID from `my.telegram.org`.
- `TELEGRAM_API_HASH`: The hash from `my.telegram.org`.

Restrict access to the environment file and never commit it to Git:

```bash
chmod 600 .env
```

## 4. Configure the Domain and SSL with Caddy

Set your domain in `Caddyfile`. The upstream service name below must match the Telegram Bot API service name in `docker-compose.yml`:

```caddyfile
telegram-api.example.com {
    encode zstd gzip
    reverse_proxy telegram-bot-api:8081
}
```

Caddy must share a Docker network with the Telegram Bot API service. Do not expose port `8081` directly to the public internet; only Caddy should be able to access it.

Allow HTTP and HTTPS through the VPS firewall:

```bash
ufw allow 80/tcp
ufw allow 443/tcp
```

Do not open port `8081` publicly. If UFW is not enabled yet and you intend to enable it, allow SSH first to avoid locking yourself out:

```bash
ufw allow OpenSSH
ufw enable
```

For automatic certificate issuance and renewal, Caddy must be reachable from the internet and the domain must resolve to this VPS. Start the services:

```bash
docker compose up -d --build
```

Check the containers and Caddy logs:

```bash
docker compose ps
docker compose logs -f caddy
```

If the Caddy service has a different name in your Compose file, replace `caddy` in the logs command with that service name. Once the certificate is issued, HTTPS will be available on your domain.

## 5. Verify the Setup

Check the HTTPS endpoint:

```bash
curl -I https://telegram-api.example.com
```

A `404` response at the root path does not necessarily indicate a problem. To test the Bot API itself, call `getMe` with your bot token:

```bash
curl "https://telegram-api.example.com/bot<BOT_TOKEN>/getMe"
```

Replace `<BOT_TOKEN>` with your actual bot token. Do not commit it to Git or expose it in public terminal output.

---

**Note:** This guide configures the domain and HTTPS endpoint for the Telegram Bot API Server. Your Mini App domain and your application's main API domain require separate configuration.
