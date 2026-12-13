<?php

namespace App\Console\Commands;

use App\Models\Habit;
use App\Models\HabitCompletion;
use App\Models\User;
use App\Services\Telegram\TelegramClient;
use Carbon\Carbon;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Log;

class TelegramEveningStreakSaverCommand extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'telegram:evening-streak-saver {--user= : Run streak saver for a specific user ID or username}';

    /**
     * The console command description.
     */
    protected $description = 'Send 20:30 PM evening streak saver notification for incomplete daily habits';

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

        $this->info("Checking habits for {$users->count()} linked user(s)...");

        $sentCount = 0;
        $skippedCount = 0;

        foreach ($users as $user) {
            try {
                $userTz = $user->timezone ?? 'Asia/Phnom_Penh';
                $today = Carbon::now($userTz)->toDateString();

                $activeHabits = Habit::where('user_id', $user->id)
                    ->where('is_active', true)
                    ->get();

                if ($activeHabits->isEmpty()) {
                    $skippedCount++;
                    continue;
                }

                // Check completions for today
                $habitIds = $activeHabits->pluck('id')->all();
                $completedIds = HabitCompletion::whereIn('habit_id', $habitIds)
                    ->whereDate('completion_date', $today)
                    ->pluck('habit_id')
                    ->all();

                $incompleteHabits = $activeHabits->filter(fn($h) => !in_array($h->id, $completedIds))->values();

                if ($incompleteHabits->isEmpty()) {
                    $this->line("User {$user->username} has already completed all habits today. Streak safe!");
                    $skippedCount++;
                    continue;
                }

                $name = $user->full_name ?? $user->username;
                $count = $incompleteHabits->count();

                $msg = "🔥 <b>Streak Saver Alert, {$name}!</b>\n\n"
                    . "Don't let your hard-earned streaks break! You still have <b>{$count} incomplete habit(s)</b> today:\n\n";

                $inlineKeyboard = [];

                foreach ($incompleteHabits as $habit) {
                    $streak = $habit->currentStreak();
                    $msg .= "• <b>{$habit->name}</b> (Current: {$streak} 🔥)\n";

                    // 1-Tap Toggle button for this habit
                    $inlineKeyboard[] = [
                        ['text' => "⬜ Check In: {$habit->name}", 'callback_data' => "habit:toggle:{$habit->id}"],
                    ];
                }

                $msg .= "\n⚡ <i>Tap above to check in instantly before midnight!</i>";

                // Add habit matrix navigation button
                $inlineKeyboard[] = [
                    ['text' => '📊 7-Day Consistency Matrix', 'callback_data' => 'habit:matrix'],
                ];
                $inlineKeyboard[] = [
                    ['text' => '🏠 Main Menu', 'callback_data' => 'menu:main'],
                ];

                $res = $client->sendMessage($user->telegram_chat_id, $msg, ['inline_keyboard' => $inlineKeyboard]);

                if ($res['success']) {
                    $this->line("Streak saver sent to {$user->username} ({$count} pending habits)");
                    $sentCount++;
                } else {
                    $this->warn("Failed to send streak saver to {$user->username}: " . ($res['error'] ?? 'Unknown error'));
                }
            } catch (\Exception $e) {
                Log::error("Streak saver failed for user {$user->id}: " . $e->getMessage());
                $this->error("Error for {$user->username}: " . $e->getMessage());
            }
        }

        $this->info("Streak saver check complete: {$sentCount} alerted, {$skippedCount} skipped/safe.");
        return self::SUCCESS;
    }
}
