<?php

namespace App\Console\Commands;

use App\Models\Habit;
use App\Models\Task;
use App\Models\User;
use App\Services\Telegram\TelegramClient;
use App\Services\Telegram\TelegramKeyboard;
use Carbon\Carbon;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Log;

class TelegramMorningBriefingCommand extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'telegram:morning-briefing {--user= : Run briefing for a specific user ID or username}';

    /**
     * The console command description.
     */
    protected $description = 'Send 07:00 AM daily morning briefing (agenda, habits, overdue tasks) to linked Telegram users';

    /**
     * Execute the console command.
     */
    public function handle(TelegramClient $client): int
    {
        $specificUser = $this->option('user');

        $query = User::whereNotNull('telegram_chat_id')
            ->where('telegram_chat_id', '!=', '');

        if (!empty($specificUser)) {
            $query->where(function ($q) use ($specificUser) {
                $q->where('id', $specificUser)->orWhere('username', $specificUser);
            });
        }

        $users = $query->get();

        if ($users->isEmpty()) {
            $this->info('No linked Telegram users found.');
            return self::SUCCESS;
        }

        $this->info("Sending morning briefing to {$users->count()} linked user(s)...");

        $sentCount = 0;
        $failedCount = 0;

        foreach ($users as $user) {
            try {
                $userTz = $user->timezone ?? 'Asia/Phnom_Penh';
                $today = Carbon::now($userTz)->toDateString();
                $todayFormatted = Carbon::now($userTz)->format('l, M j, Y');

                // 1. Fetch Today's Tasks
                $todayTasks = Task::where('user_id', $user->id)
                    ->where('due_date', $today)
                    ->whereNotIn('status', ['COMPLETED', 'CANCELLED'])
                    ->orderBy('due_time')
                    ->get();

                // 2. Fetch Overdue Tasks
                $overdueTasks = Task::where('user_id', $user->id)
                    ->where('due_date', '<', $today)
                    ->whereNotIn('status', ['COMPLETED', 'CANCELLED'])
                    ->orderBy('due_date')
                    ->get();

                // 3. Fetch Active Habits
                $activeHabits = Habit::where('user_id', $user->id)
                    ->where('is_active', true)
                    ->get();

                $name = $user->full_name ?? $user->username;

                // Build briefing message
                $msg = "🌅 <b>Good Morning, {$name}!</b>\n"
                    . "📅 <i>{$todayFormatted}</i>\n\n";

                // Agenda Section
                if ($todayTasks->isNotEmpty()) {
                    $msg .= "📋 <b>Today's Agenda (" . $todayTasks->count() . "):</b>\n";
                    foreach ($todayTasks->take(5) as $task) {
                        $prioIcon = match (strtoupper($task->priority ?? 'MEDIUM')) {
                            'HIGH', 'URGENT' => '🔴',
                            'MEDIUM' => '🟡',
                            default => '🟢',
                        };
                        $timeStr = $task->due_time ? " at {$task->due_time}" : '';
                        $msg .= "• {$prioIcon} <b>{$task->title}</b>{$timeStr} [<i>#{$task->category}</i>]\n";
                    }
                    if ($todayTasks->count() > 5) {
                        $extra = $todayTasks->count() - 5;
                        $msg .= "<i>...and {$extra} more task(s)</i>\n";
                    }
                    $msg .= "\n";
                } else {
                    $msg .= "📋 <b>Today's Agenda:</b> You have no pending tasks scheduled for today. Great time to plan ahead!\n\n";
                }

                // Overdue Section
                if ($overdueTasks->isNotEmpty()) {
                    $msg .= "⚠️ <b>Overdue Attention (" . $overdueTasks->count() . "):</b>\n";
                    foreach ($overdueTasks->take(3) as $ot) {
                        $msg .= "• <b>{$ot->title}</b> (due " . Carbon::parse($ot->due_date)->format('M d') . ")\n";
                    }
                    $msg .= "\n";
                }

                // Habits Section
                if ($activeHabits->isNotEmpty()) {
                    $msg .= "🔥 <b>Habits to Keep Streak:</b>\n";
                    foreach ($activeHabits->take(4) as $h) {
                        $streak = $h->currentStreak();
                        $msg .= "• {$h->name} ({$streak} 🔥 streak)\n";
                    }
                    $msg .= "\n";
                }

                $msg .= "🚀 <i>Plan your day with intent and conquer your goals!</i>";

                $row2 = [
                    ['text' => '📊 My Stats', 'callback_data' => 'stats:view'],
                ];
                $webBtn = TelegramKeyboard::makeWebAppButton('🚀 Open Mini App');
                if ($webBtn) {
                    $row2[] = $webBtn;
                }

                $keyboard = [
                    'inline_keyboard' => [
                        [
                            ['text' => '📋 View Tasks', 'callback_data' => 'task:list:TODAY:1'],
                            ['text' => '🔥 Habits', 'callback_data' => 'habit:list'],
                        ],
                        $row2,
                    ],
                ];

                $res = $client->sendMessage($user->telegram_chat_id, $msg, $keyboard);

                if ($res['success']) {
                    $this->line("Briefing sent to {$user->username} ({$user->telegram_chat_id})");
                    $sentCount++;
                } else {
                    $this->warn("Failed to send briefing to {$user->username}: " . ($res['error'] ?? 'Unknown error'));
                    $failedCount++;
                }
            } catch (\Exception $e) {
                Log::error("Morning briefing failed for user {$user->id}: " . $e->getMessage());
                $this->error("Error for {$user->username}: " . $e->getMessage());
                $failedCount++;
            }
        }

        $this->info("Morning briefing finished: {$sentCount} sent, {$failedCount} failed.");
        return self::SUCCESS;
    }
}
