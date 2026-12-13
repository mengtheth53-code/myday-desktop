<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Telegram Bot API Credentials
    |--------------------------------------------------------------------------
    |
    | The bot token issued by BotFather. Must never be exposed to clients
    | or committed directly into version control.
    |
    */
    'bot_token' => env('TELEGRAM_BOT_TOKEN'),

    /*
    |--------------------------------------------------------------------------
    | Telegram Bot Username
    |--------------------------------------------------------------------------
    |
    | The public handle of the bot without the '@' prefix (e.g. MyDayPlannerBot).
    | Used to construct deep-linking URLs for one-click account verification.
    |
    */
    'bot_username' => env('TELEGRAM_BOT_USERNAME', 'MyDayReminderBot'),

    /*
    |--------------------------------------------------------------------------
    | Telegram Webhook Secret Token
    |--------------------------------------------------------------------------
    |
    | An optional secret token used to validate incoming webhook requests
    | via the X-Telegram-Bot-Api-Secret-Token header.
    |
    */
    'webhook_secret' => env('TELEGRAM_WEBHOOK_SECRET'),

    /*
    |--------------------------------------------------------------------------
    | Link Code Expiration Time (Minutes)
    |--------------------------------------------------------------------------
    |
    | Duration before a single-use Telegram linking code expires.
    |
    */
    'link_code_lifetime_minutes' => (int) env('TELEGRAM_LINK_CODE_LIFETIME', 15),

    /*
    |--------------------------------------------------------------------------
    | Telegram Web App (TWA) URL
    |--------------------------------------------------------------------------
    |
    | HTTPS URL for Telegram Mini App.
    |
    */
    'web_app_url' => env('TELEGRAM_WEB_APP_URL'),

    /*
    |--------------------------------------------------------------------------
    | Default Application Timezone for Reminders
    |--------------------------------------------------------------------------
    */
    'default_timezone' => env('APP_TIMEZONE', 'Asia/Phnom_Penh'),
];
