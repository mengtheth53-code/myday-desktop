<?php

namespace App\Console\Commands;

use App\Services\TelegramService;
use Illuminate\Console\Command;

class TelegramPollCommand extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'telegram:poll {--once : Run a single polling cycle instead of continuous loop}';

    /**
     * The console command description.
     */
    protected $description = 'Poll Telegram Bot getUpdates to process /start account linking in local development';

    /**
     * Execute the console command.
     */
    public function handle(TelegramService $telegramService): int
    {
        if (!$telegramService->isConfigured()) {
            $this->error('TELEGRAM_BOT_TOKEN is not configured in backend .env');
            return self::FAILURE;
        }

        $this->info("Telegram bot polling started for @{$telegramService->getBotUsername()}...");

        if ($this->option('once')) {
            $count = $telegramService->pollUpdates();
            $this->line("Processed {$count} update(s).");
            return self::SUCCESS;
        }

        $this->info('Polling continuously (Press Ctrl+C to stop)...');
        while (true) {
            $count = $telegramService->pollUpdates();
            if ($count > 0) {
                $this->line("[" . now()->toTimeString() . "] Processed {$count} update(s).");
            }
            sleep(2);
        }
    }
}
