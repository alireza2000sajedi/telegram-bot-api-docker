# راه‌اندازی Telegram Bot API Server

این راهنما فقط مراحل دریافت `api_id` و `api_hash`، تنظیم دامنه، فایل `.env` و فعال‌کردن HTTPS را توضیح می‌دهد.

## ۱. دریافت API ID و API Hash

1. وارد [my.telegram.org](https://my.telegram.org) شوید.
2. با شماره تلگرام وارد شوید.
3. بخش **API development tools** را باز کنید.
4. یک Application بسازید.
5. مقادیر `api_id` و `api_hash` را یادداشت کنید.

این دو مقدار با Bot Token که از `@BotFather` می‌گیرید متفاوت‌اند. `api_hash` را محرمانه نگه دارید.

## ۲. اتصال دامنه به سرور

در پنل DNS دامنه، یک رکورد از نوع `A` بسازید:

| Type | Name | Value |
|---|---|---|
| A | `telegram-api` | IP عمومی VPS |

در این مثال دامنه نهایی `telegram-api.example.com` است؛ آن را با دامنه خودتان جایگزین کنید. اگر از Cloudflare استفاده می‌کنید، هنگام صدور گواهی SSL رکورد را موقتاً روی **DNS only** قرار دهید.

پس از ثبت DNS، انتشار آن را بررسی کنید:

```bash
dig +short telegram-api.example.com
```

باید IP سرور را برگرداند.

## ۳. آماده‌سازی سرور و فایل ENV

روی VPS اوبونتو، Docker و افزونه Docker Compose باید نصب باشند. سپس پروژه را روی سرور قرار دهید و وارد پوشه آن شوید.

از فایل نمونه، فایل تنظیمات بسازید:

```bash
cp .env.example .env
nano .env
```

مقادیر زیر را در `.env` تنظیم کنید:

```dotenv
DOMAIN=telegram-api.example.com
TELEGRAM_API_ID=12345678
TELEGRAM_API_HASH=YOUR_API_HASH
```

- `DOMAIN`: دامنه‌ای که در مرحله قبل به IP سرور وصل کردید.
- `TELEGRAM_API_ID`: عدد دریافتی از my.telegram.org.
- `TELEGRAM_API_HASH`: مقدار دریافتی از my.telegram.org.

فایل را فقط در اختیار مدیر سرور قرار دهید و آن را در Git منتشر نکنید:

```bash
chmod 600 .env
```

## ۴. تنظیم دامنه و SSL با Caddy

در فایل `Caddyfile`، دامنه خود را قرار دهید. نام سرویس در مثال زیر باید با نام سرویس Telegram Bot API در `docker-compose.yml` یکسان باشد:

```caddyfile
telegram-api.example.com {
    encode zstd gzip
    reverse_proxy telegram-bot-api:8081
}
```

Caddy باید در همان شبکه Docker سرویس Telegram Bot API باشد. پورت داخلی `8081` را مستقیماً روی اینترنت منتشر نکنید؛ فقط Caddy باید به آن دسترسی داشته باشد.

پورت‌های زیر را در فایروال VPS باز کنید:

```bash
ufw allow 80/tcp
ufw allow 443/tcp
```

پورت `8081` را عمومی نکنید. اگر UFW هنوز فعال نیست و قصد فعال‌کردنش را دارید، ابتدا دسترسی SSH را مجاز کنید تا ارتباطتان با سرور قطع نشود:

```bash
ufw allow OpenSSH
ufw enable
```

برای صدور و تمدید خودکار گواهی، Caddy باید از اینترنت قابل دسترسی باشد و DNS دامنه به همین سرور اشاره کند. سپس سرویس‌ها را اجرا کنید:

```bash
docker compose up -d --build
```

وضعیت سرویس‌ها و لاگ Caddy را بررسی کنید:

```bash
docker compose ps
docker compose logs -f caddy
```

اگر نام سرویس Caddy در Compose چیز دیگری است، در دستور آخر همان نام را جایگزین کنید. پس از صدور گواهی، ارتباط HTTPS از طریق دامنه برقرار می‌شود.

## ۵. بررسی نهایی

```bash
curl -I https://telegram-api.example.com
```

پاسخ `404` در مسیر ریشه به‌تنهایی نشانه خرابی نیست؛ برای آزمایش واقعی API از متد `getMe` و Bot Token ربات استفاده کنید:

```bash
curl "https://telegram-api.example.com/bot<BOT_TOKEN>/getMe"
```

`<BOT_TOKEN>` را با توکن واقعی جایگزین کنید و آن را در مخزن Git یا خروجی عمومی ترمینال قرار ندهید.

---

**یادآوری:** این راهنما دامنه و HTTPS را برای Bot API Server تنظیم می‌کند. دامنه Mini App یا API اصلی برنامه، تنظیم جداگانه‌ای دارد.
