<?php

namespace App\Services\Telegram;

use App\Models\Habit;
use App\Models\HabitCompletion;
use App\Models\User;
use Carbon\Carbon;

class TelegramHabitHandler
{
    protected TelegramClient $client;

    public function __construct(TelegramClient $client)
    {
        $this->client = $client;
    }

    /**
     * Render Habit Checklist with 1-Tap Toggle
     */
    public function handleList(User $user, string $chatId, ?int $editMessageId = null): void
    {
        $habits = Habit::where('user_id', $user->id)
            ->where('is_active', true)
            ->with(['completions'])
            ->get();

        $today = Carbon::today()->toDateString();
        $doneCount = $habits->filter(fn($h) => $h->isCompletedOn($today))->count();
        $totalCount = $habits->count();
        $pct = $totalCount > 0 ? (int) round(($doneCount / $totalCount) * 100) : 0;

        $text = "🔥 <b>Daily Habits & Streaks</b>\n"
            . "Today's Progress: <b>{$doneCount}/{$totalCount}</b> ({$pct}% completed)\n\n"
            . "<i>Tap any button to check-in or undo instantly:</i>";

        $keyboard = TelegramKeyboard::habitChecklist($habits, $today);

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }
    }

    /**
     * 1-Tap Toggle Check-in / Undo
     */
    public function handleToggle(User $user, string $chatId, int $habitId, ?int $editMessageId = null, ?string $callbackQueryId = null): void
    {
        $habit = Habit::where('user_id', $user->id)->find($habitId);
        if (!$habit) {
            if ($callbackQueryId) {
                $this->client->answerCallbackQuery($callbackQueryId, 'Habit not found', true);
            }
            return;
        }

        $today = Carbon::today()->toDateString();
        $existing = HabitCompletion::where('habit_id', $habit->id)
            ->where('completion_date', $today)
            ->first();

        if ($existing) {
            $existing->delete();
            $feedback = "↩️ Check-in undone for '{$habit->name}'";
        } else {
            HabitCompletion::create([
                'habit_id' => $habit->id,
                'completion_date' => $today,
            ]);
            $streak = $habit->currentStreak();
            $feedback = "✅ '{$habit->name}' checked in! Streak: {$streak} days 🔥";
        }

        if ($callbackQueryId) {
            $this->client->answerCallbackQuery($callbackQueryId, $feedback, false);
        }

        $this->handleList($user, $chatId, $editMessageId);
    }

    /**
     * Render 7-Day Consistency Matrix
     */
    public function handleMatrix(User $user, string $chatId, ?int $editMessageId = null): void
    {
        $habits = Habit::where('user_id', $user->id)
            ->where('is_active', true)
            ->with(['completions'])
            ->get();

        $text = "📊 <b>7-Day Habit Consistency Matrix</b>\n\n";

        // Generate day labels for the past 7 days (e.g. M, T, W, T, F, S, S)
        $pastDays = [];
        for ($i = 6; $i >= 0; $i--) {
            $date = Carbon::today()->subDays($i);
            $pastDays[] = [
                'date' => $date->toDateString(),
                'char' => substr($date->format('D'), 0, 1),
            ];
        }

        $headerRow = implode(' ', array_map(fn($d) => $d['char'], $pastDays));
        $text .= "Days: <code>{$headerRow}</code>\n";
        $text .= "-----------------------------\n";

        foreach ($habits as $habit) {
            $streak = $habit->currentStreak();
            $matrixRow = '';
            $completedDays = 0;

            foreach ($pastDays as $d) {
                $done = $habit->isCompletedOn($d['date']);
                $matrixRow .= $done ? '🟩' : '⬜';
                if ($done) $completedDays++;
            }

            $rate = round(($completedDays / 7) * 100);
            $text .= "<b>{$habit->name}</b> (🔥 {$streak}d)\n";
            $text .= "{$matrixRow}  <b>{$rate}%</b>\n\n";
        }

        $keyboard = [
            'inline_keyboard' => [
                [
                    ['text' => '🔙 Back to Habits', 'callback_data' => 'habit:list'],
                    ['text' => '🏠 Main Menu', 'callback_data' => 'menu:main'],
                ],
            ],
        ];

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }
    }
}
