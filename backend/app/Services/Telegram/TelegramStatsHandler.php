<?php

namespace App\Services\Telegram;

use App\Models\Habit;
use App\Models\Task;
use App\Models\User;
use Carbon\Carbon;

class TelegramStatsHandler
{
    protected TelegramClient $client;

    public function __construct(TelegramClient $client)
    {
        $this->client = $client;
    }

    /**
     * Render Productivity Dashboard & Statistics
     */
    public function handleStats(User $user, string $chatId, ?int $editMessageId = null): void
    {
        $todayStr = Carbon::today()->toDateString();

        // 1. Task Metrics
        $totalTasks = Task::where('user_id', $user->id)->count();
        $completedTasks = Task::where('user_id', $user->id)->where('status', 'COMPLETED')->count();
        $inProgressTasks = Task::where('user_id', $user->id)->where('status', 'IN_PROGRESS')->count();
        $todoTasks = Task::where('user_id', $user->id)->where('status', 'TODO')->count();
        $overdueTasks = Task::where('user_id', $user->id)
            ->where('status', '!=', 'COMPLETED')
            ->where('due_date', '<', $todayStr)
            ->count();

        $taskRate = $totalTasks > 0 ? (int) round(($completedTasks / $totalTasks) * 100) : 0;

        // 2. Habit Compliance
        $habits = Habit::where('user_id', $user->id)->where('is_active', true)->with('completions')->get();
        $totalHabits = $habits->count();
        $doneHabits = $habits->filter(fn($h) => $h->isCompletedOn($todayStr))->count();
        $habitRate = $totalHabits > 0 ? (int) round(($doneHabits / $totalHabits) * 100) : 0;

        // 3. Weekly Momentum (Past 7 Days task completions)
        $past7Days = [];
        for ($i = 6; $i >= 0; $i--) {
            $d = Carbon::today()->subDays($i);
            $dStr = $d->toDateString();
            $dCount = Task::where('user_id', $user->id)
                ->where('status', 'COMPLETED')
                ->whereDate('completed_at', $dStr)
                ->count();
            $past7Days[] = [
                'day' => $d->format('D'),
                'count' => $dCount,
            ];
        }

        $momentumBar = "";
        foreach ($past7Days as $item) {
            $dots = str_repeat('■', min(4, $item['count']));
            if (empty($dots)) $dots = '·';
            $momentumBar .= "<b>{$item['day']}</b>: <code>{$dots}</code> ({$item['count']})\n";
        }

        // 4. Productivity Score (0 - 100)
        $score = min(100, (int) round(($taskRate * 0.5) + ($habitRate * 0.3) + ($completedTasks * 2)));
        $scoreBadge = $score >= 80 ? '🌟 High Velocity' : ($score >= 50 ? '⚡ Strong Momentum' : '📈 Building Rhythm');

        $text = "📊 <b>Real-Time Productivity Dashboard</b>\n\n"
            . "<b>Productivity Score:</b> <b>{$score}/100</b> ({$scoreBadge})\n\n"
            . "📋 <b>Tasks KPI Card</b>\n"
            . "• Total Tasks: <b>{$totalTasks}</b>\n"
            . "• ✅ Completed: <b>{$completedTasks}</b> ({$taskRate}%)\n"
            . "• ⚡ In Progress: <b>{$inProgressTasks}</b>\n"
            . "• ⏳ Pending: <b>{$todoTasks}</b>\n"
            . ($overdueTasks > 0 ? "• ⚠️ Overdue: <b>{$overdueTasks}</b>\n" : "")
            . "\n"
            . "🔥 <b>Habit Compliance Today</b>\n"
            . "• Check-ins: <b>{$doneHabits}/{$totalHabits}</b> done (<b>{$habitRate}%</b>)\n\n"
            . "📈 <b>7-Day Velocity Trend</b>\n"
            . "{$momentumBar}\n"
            . "🚀 <i>Plan your day. Build your future.</i>";

        $keyboard = [
            'inline_keyboard' => [
                [
                    ['text' => '📋 Tasks', 'callback_data' => 'task:list:ALL:1'],
                    ['text' => '🔥 Habits', 'callback_data' => 'habit:list'],
                ],
                [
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
