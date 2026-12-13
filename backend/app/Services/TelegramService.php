<?php

namespace App\Services;

use App\Models\TaskReminder;
use App\Models\User;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class TelegramService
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

    /**
     * Send an HTML formatted text message to a specific Telegram chat
     */
    public function sendMessage(string $chatId, string $text, ?string $parseMode = 'HTML'): array
    {
        if (!$this->isConfigured()) {
            return [
                'success' => false,
                'message_id' => null,
                'error' => 'Telegram Bot Token is not configured in backend .env',
            ];
        }

        try {
            $response = Http::withoutVerifying()->timeout(10)->post("https://api.telegram.org/bot{$this->botToken}/sendMessage", [
                'chat_id' => $chatId,
                'text' => $text,
                'parse_mode' => $parseMode,
                'disable_web_page_preview' => true,
            ]);

            if ($response->successful()) {
                $data = $response->json();
                return [
                    'success' => true,
                    'message_id' => $data['result']['message_id'] ?? null,
                    'error' => null,
                ];
            }

            $errorMessage = $response->json('description') ?? 'Telegram API error (' . $response->status() . ')';
            Log::warning('Telegram send failed: ' . $errorMessage, [
                'status' => $response->status(),
                'chat_id' => $chatId,
            ]);

            return [
                'success' => false,
                'message_id' => null,
                'error' => $errorMessage,
            ];
        } catch (\Exception $e) {
            Log::error('Telegram HTTP exception: ' . $e->getMessage());
            return [
                'success' => false,
                'message_id' => null,
                'error' => 'Network error connecting to Telegram API: ' . $e->getMessage(),
            ];
        }
    }

    /**
     * Send an immediate test notification to a linked user
     */
    public function sendTestMessage(User $user): array
    {
        if (!$user->isTelegramLinked()) {
            return [
                'success' => false,
                'error' => 'Your Telegram account is not linked yet.',
            ];
        }

        $name = $user->full_name ?? $user->username;
        $message = "👋 <b>Hello, {$name}!</b>\n\n"
            . "✅ Your <b>MyDay</b> account is connected to Telegram.\n"
            . "You will receive automated reminders directly here when your scheduled tasks are due!\n\n"
            . "🚀 <i>Plan Your Day. Build Your Future.</i>";

        return $this->sendMessage($user->telegram_chat_id, $message);
    }

    /**
     * Send a formatted task reminder to the task owner
     */
    public function sendTaskReminder(TaskReminder $reminder): bool
    {
        $task = $reminder->task;
        $user = $reminder->user ?? $task->user;

        // 1. Guard: Check if task was completed or cancelled in the meantime
        if (!$task || in_array(strtoupper($task->status), ['COMPLETED', 'CANCELLED'])) {
            $reminder->update([
                'status' => 'CANCELLED',
                'error_message' => 'Task is already ' . ($task ? $task->status : 'deleted'),
            ]);
            return false;
        }

        // 2. Guard: Check if user has an active Telegram chat ID
        if (!$user || empty($user->telegram_chat_id)) {
            $reminder->update([
                'status' => 'FAILED',
                'error_message' => 'User does not have an active linked Telegram chat ID',
                'attempts' => $reminder->attempts + 1,
                'last_attempt_at' => now(),
            ]);
            return false;
        }

        // 3. Format message according to user specification:
        // ⏰ MyDay Task Reminder
        // Task: Study Spring Boot
        // Priority: High
        // Due: 7:00 PM
        // Time to work on your task!
        $priorityLabel = ucfirst(strtolower($task->priority ?? 'Medium'));
        $dueStr = $task->due_time ?? '';
        if ($task->due_date) {
            $dateFormatted = $task->due_date->format('M d, Y');
            $dueStr = $dueStr ? "{$dueStr} ({$dateFormatted})" : $dateFormatted;
        }
        if (empty($dueStr)) {
            $dueStr = 'Today';
        }

        $message = "⏰ <b>MyDay Task Reminder</b>\n\n"
            . "<b>Task:</b> {$task->title}\n"
            . "<b>Priority:</b> {$priorityLabel}\n"
            . "<b>Due:</b> {$dueStr}\n\n"
            . "Time to work on your task!";

        $reminder->increment('attempts');
        $reminder->last_attempt_at = now();

        $result = $this->sendMessage($user->telegram_chat_id, $message);

        if ($result['success']) {
            $reminder->update([
                'status' => 'SENT',
                'sent_at' => now(),
                'telegram_message_id' => (string) $result['message_id'],
                'error_message' => null,
            ]);
            return true;
        }

        // Failed attempt
        $isTerminal = $reminder->attempts >= 3;
        $reminder->update([
            'status' => $isTerminal ? 'FAILED' : 'PENDING',
            'error_message' => $result['error'],
        ]);

        return false;
    }

    /**
     * Verify an expiring single-use linking code and attach Telegram chat ID to user
     */
    public function verifyAndLinkCode(string $code, string $chatId, ?string $telegramUsername = null): ?User
    {
        $code = trim(strtoupper($code));

        $user = User::where('telegram_link_code', $code)
            ->where('telegram_link_code_expires_at', '>', now())
            ->first();

        if (!$user) {
            return null;
        }

        // Link Telegram credentials to user
        $user->update([
            'telegram_chat_id' => $chatId,
            'telegram_username' => $telegramUsername,
            'telegram_linked_at' => now(),
            'telegram_link_code' => null,
            'telegram_link_code_expires_at' => null,
        ]);

        // Send instant welcome confirmation message to Telegram chat
        $name = $user->full_name ?? $user->username;
        $welcome = "🎉 <b>Account Linked Successfully!</b>\n\n"
            . "Welcome, <b>{$name}</b>!\n"
            . "Your Telegram is now securely connected to <b>MyDay</b>.\n"
            . "You will receive automated reminders when your tasks are due.";

        $this->sendMessage($chatId, $welcome);

        return $user;
    }

    /**
     * Process an incoming webhook update payload from Telegram
     */
    public function handleWebhookUpdate(array $update): array
    {
        return app(\App\Services\Telegram\TelegramBotService::class)->handleUpdate($update);
    }

    /**
     * Poll Telegram getUpdates (useful for local development without public HTTPS webhooks)
     */
    public function pollUpdates(): int
    {
        if (!$this->isConfigured()) {
            return 0;
        }

        try {
            $lastUpdateId = \Illuminate\Support\Facades\Cache::get('telegram_poll_last_update_id', 0);
            $params = ['timeout' => 5];
            if ($lastUpdateId > 0) {
                $params['offset'] = $lastUpdateId + 1;
            }

            $response = Http::withoutVerifying()->timeout(10)->get("https://api.telegram.org/bot{$this->botToken}/getUpdates", $params);
            if (!$response->successful()) {
                return 0;
            }

            $updates = $response->json('result') ?? [];
            $count = 0;

            foreach ($updates as $update) {
                $this->handleWebhookUpdate($update);
                $lastUpdateId = $update['update_id'];
                $count++;
            }

            // Acknowledge updates
            if ($lastUpdateId > 0) {
                \Illuminate\Support\Facades\Cache::put('telegram_poll_last_update_id', $lastUpdateId, now()->addDays(7));
                Http::withoutVerifying()->timeout(5)->get("https://api.telegram.org/bot{$this->botToken}/getUpdates", [
                    'offset' => $lastUpdateId + 1,
                ]);
            }

            return $count;
        } catch (\Exception $e) {
            Log::warning('Telegram polling error: ' . $e->getMessage());
            return 0;
        }
    }
}
