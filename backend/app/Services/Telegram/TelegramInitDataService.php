<?php

namespace App\Services\Telegram;

use App\Models\User;
use Illuminate\Support\Facades\Log;

class TelegramInitDataService
{
    protected ?string $botToken;

    public function __construct()
    {
        $this->botToken = config('telegram.bot_token');
    }

    /**
     * Validate Telegram Web App initData string and authenticate linked user
     */
    public function validateAndAuthenticate(string $initData): ?array
    {
        if (empty($this->botToken) || empty($initData)) {
            return null;
        }

        parse_str($initData, $params);

        if (!isset($params['hash'])) {
            return null;
        }

        $hash = $params['hash'];
        unset($params['hash']);

        // Check auth_date expiration (valid within 24 hours)
        if (isset($params['auth_date']) && (time() - (int)$params['auth_date'] > 86400)) {
            Log::warning('Telegram initData expired');
            return null;
        }

        // Sort parameters alphabetically
        ksort($params);
        $dataCheckArr = [];
        foreach ($params as $key => $val) {
            $dataCheckArr[] = "{$key}={$val}";
        }
        $dataCheckString = implode("\n", $dataCheckArr);

        // Telegram Secret Key: HMAC_SHA256("WebAppData", botToken)
        $secretKey = hash_hmac('sha256', $this->botToken, 'WebAppData', true);
        $calculatedHash = hash_hmac('sha256', $dataCheckString, $secretKey);

        if (!hash_equals($calculatedHash, $hash)) {
            Log::warning('Telegram initData hash mismatch');
            return null;
        }

        // Parse user from initData
        $userData = json_decode($params['user'] ?? '{}', true);
        $telegramId = (string) ($userData['id'] ?? '');

        if (empty($telegramId)) {
            return null;
        }

        // Find linked user in database
        $user = User::where('telegram_chat_id', $telegramId)->first();
        if (!$user) {
            return null;
        }

        // Issue fresh Sanctum token
        $token = $user->createToken('telegram_mini_app')->plainTextToken;

        return [
            'token' => $token,
            'user' => [
                'id' => $user->id,
                'username' => $user->username,
                'email' => $user->email,
                'fullName' => $user->full_name,
                'role' => $user->role,
                'timezone' => $user->timezone,
            ],
        ];
    }
}
