<?php

namespace App\Jobs;

use App\Models\TaskReminder;
use App\Services\TelegramService;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;
use Illuminate\Queue\SerializesModels;
use Illuminate\Support\Facades\Log;

class SendTelegramReminderJob implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable, SerializesModels;

    public int $tries = 3;
    public array $backoff = [10, 30, 60];

    public TaskReminder $reminder;

    public function __construct(TaskReminder $reminder)
    {
        $this->reminder = $reminder;
    }

    public function handle(TelegramService $telegramService): void
    {
        // Reload fresh model instance
        $this->reminder->refresh();

        if ($this->reminder->status !== 'PENDING') {
            Log::info("Skipping TaskReminder #{$this->reminder->id} (Status: {$this->reminder->status})");
            return;
        }

        $success = $telegramService->sendTaskReminder($this->reminder);

        if (!$success && $this->reminder->status === 'PENDING') {
            // Transient failure; release back into queue for retry if attempts remaining
            if ($this->attempts() < $this->tries) {
                $this->release($this->backoff[$this->attempts() - 1] ?? 30);
            }
        }
    }

    public function failed(?\Throwable $exception): void
    {
        Log::error("SendTelegramReminderJob permanently failed for Reminder #{$this->reminder->id}: " . ($exception ? $exception->getMessage() : 'Max attempts reached'));

        $this->reminder->update([
            'status' => 'FAILED',
            'error_message' => $exception ? $exception->getMessage() : 'Exceeded maximum queue delivery attempts',
        ]);
    }
}
