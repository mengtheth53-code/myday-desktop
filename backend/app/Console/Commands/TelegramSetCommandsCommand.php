<?php

namespace App\Console\Commands;

use App\Services\Telegram\TelegramClient;
use Illuminate\Console\Command;

class TelegramSetCommandsCommand extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'telegram:set-commands';

    /**
     * The console command description.
     */
    protected $description = 'Register official MyDay commands list into the Telegram Bot menu';

    /**
     * Execute the console command.
     */
    public function handle(TelegramClient $client): int
    {
        $commands = [
            ['command' => 'tasks', 'description' => 'View, filter & manage tasks'],
            ['command' => 'add', 'description' => 'Quick add task (e.g. /add Task due:tomorrow prio:high #Coding)'],
            ['command' => 'newtask', 'description' => 'Interactive conversational task wizard'],
            ['command' => 'habits', 'description' => 'Daily habit checklist & consistency streaks'],
            ['command' => 'goals', 'description' => 'Strategic goals & progress tracking'],
            ['command' => 'stats', 'description' => 'Productivity KPI card & consistency score'],
            ['command' => 'app', 'description' => 'Launch MyDay Telegram Mini App'],
            ['command' => 'menu', 'description' => 'Open main interactive menu'],
            ['command' => 'help', 'description' => 'Show commands guide & NLP examples'],
        ];

        $this->info('Registering commands with Telegram Bot API...');

        try {
            $token = config('telegram.bot_token');
            $response = \Illuminate\Support\Facades\Http::withoutVerifying()
                ->timeout(10)
                ->post("https://api.telegram.org/bot{$token}/setMyCommands", [
                    'commands' => $commands,
                ]);

            $this->line("HTTP Status: " . $response->status());
            $this->line("Body: " . $response->body());

            if ($response->successful()) {
                $this->info('✅ Telegram Bot menu commands registered successfully!');
                return self::SUCCESS;
            }
        } catch (\Throwable $e) {
            $this->error('Exception: ' . $e->getMessage());
        }

        $this->error('❌ Failed to register commands with Telegram Bot API.');
        return self::FAILURE;
    }
}
