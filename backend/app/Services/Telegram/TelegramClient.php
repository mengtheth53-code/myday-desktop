<?php

namespace App\Services\Telegram;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class TelegramClient
{
    protected ?string $botToken;
    protected string $botUsername;

    public function __construct()
    {
        $this->botToken = config('telegram.bot_token');
        $this->botUsername = config('telegram.bot_username', 'MyDayReminderBot');
    }

    public function isConfigured(): bool
    {
        return !empty($this->botToken);
    }

    public function getBotUsername(): string
    {
        return $this->botUsername;
    }

    protected function baseUrl(): string
    {
        return "https://api.telegram.org/bot{$this->botToken}";
    }

    /**
     * Send an HTML formatted message with optional reply_markup.
     */
    public function sendMessage(string $chatId, string $text, ?array $replyMarkup = null, string $parseMode = 'HTML'): array
    {
        if (!$this->isConfigured()) {
            return ['success' => false, 'error' => 'Telegram token not configured'];
        }

        $payload = [
            'chat_id' => $chatId,
            'text' => $text,
            'parse_mode' => $parseMode,
            'disable_web_page_preview' => true,
        ];

        if ($replyMarkup !== null) {
            $payload['reply_markup'] = $replyMarkup;
        }

        try {
            $response = Http::withoutVerifying()
                ->timeout(10)
                ->post("{$this->baseUrl()}/sendMessage", $payload);

            if ($response->successful()) {
                return [
                    'success' => true,
                    'message_id' => $response->json('result.message_id'),
                    'result' => $response->json('result'),
                ];
            }

            $error = $response->json('description') ?? 'Telegram API error: ' . $response->status();
            Log::warning("Telegram sendMessage failed: {$error}", ['chat_id' => $chatId]);

            return ['success' => false, 'error' => $error];
        } catch (\Throwable $e) {
            Log::error("Telegram sendMessage exception: " . $e->getMessage());
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    /**
     * Edit an existing message text & inline keyboard in-place.
     */
    public function editMessageText(string $chatId, int|string $messageId, string $text, ?array $replyMarkup = null, string $parseMode = 'HTML'): array
    {
        if (!$this->isConfigured()) {
            return ['success' => false, 'error' => 'Telegram token not configured'];
        }

        $payload = [
            'chat_id' => $chatId,
            'message_id' => $messageId,
            'text' => $text,
            'parse_mode' => $parseMode,
            'disable_web_page_preview' => true,
        ];

        if ($replyMarkup !== null) {
            $payload['reply_markup'] = $replyMarkup;
        }

        try {
            $response = Http::withoutVerifying()
                ->timeout(10)
                ->post("{$this->baseUrl()}/editMessageText", $payload);

            if ($response->successful()) {
                return [
                    'success' => true,
                    'message_id' => $response->json('result.message_id'),
                    'result' => $response->json('result'),
                ];
            }

            $error = $response->json('description') ?? 'Telegram API error: ' . $response->status();
            // If message not modified, treat as soft success
            if (str_contains($error, 'message is not modified')) {
                return ['success' => true, 'not_modified' => true];
            }

            return ['success' => false, 'error' => $error];
        } catch (\Throwable $e) {
            Log::error("Telegram editMessageText exception: " . $e->getMessage());
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    /**
     * Answer a callback query (button click feedback).
     */
    public function answerCallbackQuery(string $callbackQueryId, ?string $text = null, bool $showAlert = false): array
    {
        if (!$this->isConfigured()) {
            return ['success' => false];
        }

        $payload = ['callback_query_id' => $callbackQueryId];
        if ($text !== null) {
            $payload['text'] = $text;
            $payload['show_alert'] = $showAlert;
        }

        try {
            $response = Http::withoutVerifying()
                ->timeout(5)
                ->post("{$this->baseUrl()}/answerCallbackQuery", $payload);

            return ['success' => $response->successful()];
        } catch (\Throwable $e) {
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    /**
     * Delete a message.
     */
    public function deleteMessage(string $chatId, int|string $messageId): bool
    {
        if (!$this->isConfigured()) {
            return false;
        }

        try {
            $response = Http::withoutVerifying()
                ->timeout(5)
                ->post("{$this->baseUrl()}/deleteMessage", [
                    'chat_id' => $chatId,
                    'message_id' => $messageId,
                ]);

            return $response->successful();
        } catch (\Throwable) {
            return false;
        }
    }

    /**
     * Send typing or uploading chat action.
     */
    public function sendChatAction(string $chatId, string $action = 'typing'): bool
    {
        if (!$this->isConfigured()) {
            return false;
        }

        try {
            $res = Http::withoutVerifying()
                ->timeout(5)
                ->post("{$this->baseUrl()}/sendChatAction", [
                    'chat_id' => $chatId,
                    'action' => $action,
                ]);

            return $res->successful();
        } catch (\Throwable) {
            return false;
        }
    }

    /**
     * Get file info from Telegram.
     */
    public function getFile(string $fileId): ?array
    {
        if (!$this->isConfigured()) {
            return null;
        }

        try {
            $response = Http::withoutVerifying()
                ->timeout(10)
                ->get("{$this->baseUrl()}/getFile", ['file_id' => $fileId]);

            if ($response->successful()) {
                return $response->json('result');
            }
        } catch (\Throwable $e) {
            Log::warning("Telegram getFile error: " . $e->getMessage());
        }

        return null;
    }

    /**
     * Download file content from Telegram.
     */
    public function downloadFile(string $filePath): ?string
    {
        if (!$this->isConfigured()) {
            return null;
        }

        try {
            $url = "https://api.telegram.org/file/bot{$this->botToken}/{$filePath}";
            $response = Http::withoutVerifying()->timeout(30)->get($url);

            if ($response->successful()) {
                return $response->body();
            }
        } catch (\Throwable $e) {
            Log::warning("Telegram downloadFile error: " . $e->getMessage());
        }

        return null;
    }

    /**
     * Set official bot commands list in Telegram menu.
     */
    public function setMyCommands(array $commands): bool
    {
        if (!$this->isConfigured()) {
            return false;
        }

        try {
            $response = Http::withoutVerifying()
                ->timeout(10)
                ->post("{$this->baseUrl()}/setMyCommands", [
                    'commands' => $commands,
                ]);

            if (!$response->successful()) {
                Log::warning('Telegram setMyCommands failed: ' . $response->body());
            }

            return $response->successful();
        } catch (\Throwable $e) {
            Log::warning('Telegram setMyCommands exception: ' . $e->getMessage());
            return false;
        }
    }
}
