<?php

namespace App\Console\Commands;

use App\Jobs\SendTelegramReminderJob;
use App\Models\TaskReminder;
use Illuminate\Console\Command;

class CheckTaskRemindersCommand extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'reminders:send';

    /**
     * The console command description.
     */
    protected $description = 'Scan database for due task reminders and dispatch Telegram notification jobs';

    /**
     * Execute the console command.
     */
    public function handle(): int
    {
        $dueReminders = TaskReminder::due()
            ->with(['task', 'user'])
            ->get();

        if ($dueReminders->isEmpty()) {
            $this->line('<info>No due task reminders at this time.</info>');
            return self::SUCCESS;
        }

        $this->info("Found {$dueReminders->count()} due task reminder(s). Dispatching to queue...");

        $dispatched = 0;
        foreach ($dueReminders as $reminder) {
            // Guard: If task is completed or cancelled, cancel reminder immediately
            if (!$reminder->task || in_array(strtoupper($reminder->task->status), ['COMPLETED', 'CANCELLED'])) {
                $reminder->update([
                    'status' => 'CANCELLED',
                    'error_message' => 'Task is already ' . ($reminder->task ? $reminder->task->status : 'deleted'),
                ]);
                $this->line(" - Reminder #{$reminder->id} cancelled (task is completed or cancelled)");
                continue;
            }

            // Dispatch asynchronous queue job
            SendTelegramReminderJob::dispatch($reminder);
            $dispatched++;
            $this->line(" - Dispatched reminder #{$reminder->id} for Task: '{$reminder->task->title}'");
        }

        $this->info("Successfully dispatched {$dispatched} reminder job(s).");
        return self::SUCCESS;
    }
}
