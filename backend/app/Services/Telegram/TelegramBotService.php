<?php

namespace App\Services\Telegram;

use App\Models\Habit;
use App\Models\Task;
use App\Models\TaskReminder;
use App\Models\TelegramConversation;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\Log;

class TelegramBotService
{
    public TelegramClient $client;
    public TelegramNlpService $nlp;
    public TelegramVoiceService $voice;
    public TelegramTaskHandler $taskHandler;
    public TelegramHabitHandler $habitHandler;
    public TelegramGoalHandler $goalHandler;
    public TelegramStatsHandler $statsHandler;

    public function __construct(
        TelegramClient $client,
        TelegramNlpService $nlp,
        TelegramVoiceService $voice,
        TelegramTaskHandler $taskHandler,
        TelegramHabitHandler $habitHandler,
        TelegramGoalHandler $goalHandler,
        TelegramStatsHandler $statsHandler
    ) {
        $this->client = $client;
        $this->nlp = $nlp;
        $this->voice = $voice;
        $this->taskHandler = $taskHandler;
        $this->habitHandler = $habitHandler;
        $this->goalHandler = $goalHandler;
        $this->statsHandler = $statsHandler;
    }

    /**
     * Process an incoming update (Webhook or Poll)
     */
    public function handleUpdate(array $update): array
    {
        // 1. Handle Callback Query (Button Clicks)
        if (isset($update['callback_query'])) {
            return $this->handleCallbackQuery($update['callback_query']);
        }

        // 2. Handle Message
        if (isset($update['message'])) {
            return $this->handleMessage($update['message']);
        }

        return ['status' => 'ignored', 'reason' => 'Unhandled update type'];
    }

    /**
     * Handle incoming Telegram messages (Commands, Voice, NLP text, Conversation states)
     */
    protected function handleMessage(array $message): array
    {
        $chatId = (string) ($message['chat']['id'] ?? '');
        $text = trim($message['text'] ?? '');
        $fromUsername = $message['from']['username'] ?? null;
        $firstName = $message['from']['first_name'] ?? 'there';

        if (empty($chatId)) {
            return ['status' => 'ignored', 'reason' => 'Missing chat ID'];
        }

        // Check for deep-link /start <code> command
        if (preg_match('/^\/start\s+([A-Za-z0-9\-_]+)$/', $text, $matches)) {
            $code = $matches[1];
            return $this->handleLinkCode($code, $chatId, $fromUsername);
        }

        // Find linked user
        $user = User::where('telegram_chat_id', $chatId)->first();

        // 1. If user is NOT linked yet
        if (!$user) {
            if ($text === '/start') {
                $msg = "👋 <b>Welcome to MyDay!</b>\n\n"
                    . "Your Telegram account is not linked to MyDay yet.\n\n"
                    . "<b>How to connect:</b>\n"
                    . "1. Open MyDay in your browser: " . config('app.url', 'http://localhost:5173') . "\n"
                    . "2. Go to <b>Settings</b> > <b>Telegram Notifications</b>\n"
                    . "3. Click <b>Connect Telegram</b> and open the link provided.";
                $this->client->sendMessage($chatId, $msg);
                return ['status' => 'unlinked_welcome'];
            }

            $this->client->sendMessage(
                $chatId,
                "🔒 <b>Authentication Required</b>\n\n"
                . "Please connect your MyDay account first via the Web App Settings to use this bot."
            );
            return ['status' => 'unauthenticated'];
        }

        // 2. Get or initialize conversation state
        $conv = TelegramConversation::getOrCreateForChat($chatId, $user);

        // Cancel command
        if ($text === '/cancel') {
            $conv->reset();
            $this->client->sendMessage($chatId, "❌ <i>Current action cancelled.</i>", TelegramKeyboard::mainMenu($this->getWebAppUrl()));
            return ['status' => 'cancelled'];
        }

        // 3. Handle Voice Messages
        if (isset($message['voice'])) {
            $this->client->sendChatAction($chatId, 'typing');
            $voiceResult = $this->voice->processVoiceNote($message['voice']);

            if (!$voiceResult['success']) {
                $this->client->sendMessage($chatId, "⚠️ <i>Could not process voice note. Please try typing your task.</i>");
                return ['status' => 'voice_failed'];
            }

            $taskDraft = $voiceResult['data'];
            $conv->setState('CONFIRM_VOICE_TASK', $taskDraft);

            $msg = "🎙️ <b>Voice Note Parsed!</b>\n\n"
                . "<b>Task:</b> {$taskDraft['title']}\n"
                . "<b>Priority:</b> {$taskDraft['priority']}\n"
                . "<b>Category:</b> #{$taskDraft['category']}\n"
                . "<b>Due:</b> {$taskDraft['due_date']} at {$taskDraft['due_time']}\n\n"
                . "Would you like to save this task?";

            $this->client->sendMessage($chatId, $msg, TelegramKeyboard::voiceConfirmation());
            return ['status' => 'voice_processed'];
        }

        // 4. Handle Active Wizard / Conversation States
        if ($conv->state === 'WIZ_TASK_TITLE') {
            $this->taskHandler->handleWizardInput($user, $chatId, $text, $conv);
            return ['status' => 'wizard_advanced'];
        }

        // 5. Handle Commands
        if (str_starts_with($text, '/')) {
            $parts = explode(' ', $text, 2);
            $cmd = strtolower($parts[0]);
            $args = $parts[1] ?? '';

            return match ($cmd) {
                '/start', '/menu' => $this->handleMenuCommand($user, $chatId),
                '/tasks' => $this->handleTasksCommand($user, $chatId),
                '/add' => $this->handleAddCommand($user, $chatId, $args),
                '/newtask' => $this->handleNewTaskCommand($user, $chatId, $conv),
                '/habits' => $this->handleHabitsCommand($user, $chatId),
                '/goals' => $this->handleGoalsCommand($user, $chatId),
                '/stats', '/dashboard' => $this->handleStatsCommand($user, $chatId),
                '/app' => $this->handleAppCommand($user, $chatId),
                '/help' => $this->handleHelpCommand($chatId),
                default => $this->handleUnknownCommand($chatId, $cmd),
            };
        }

        // 6. Natural Language Smart Input (Freeform Text)
        return $this->handleNaturalLanguageText($user, $chatId, $text);
    }

    /**
     * Handle Inline Keyboard Callback Queries
     */
    protected function handleCallbackQuery(array $callbackQuery): array
    {
        $id = $callbackQuery['id'];
        $chatId = (string) ($callbackQuery['message']['chat']['id'] ?? '');
        $messageId = $callbackQuery['message']['message_id'] ?? null;
        $data = $callbackQuery['data'] ?? '';

        $user = User::where('telegram_chat_id', $chatId)->first();
        if (!$user) {
            $this->client->answerCallbackQuery($id, 'Please link your account first', true);
            return ['status' => 'unlinked_callback'];
        }

        $parts = explode(':', $data);
        $domain = $parts[0] ?? '';
        $action = $parts[1] ?? '';
        $param1 = $parts[2] ?? null;
        $param2 = $parts[3] ?? null;

        $conv = TelegramConversation::getOrCreateForChat($chatId, $user);

        // Acknowledge callback query
        $this->client->answerCallbackQuery($id);

        switch ($domain) {
            case 'menu':
                if ($action === 'main') {
                    $this->handleMenuCommand($user, $chatId, $messageId);
                }
                break;

            case 'task':
                if ($action === 'list') {
                    $this->taskHandler->handleList($user, $chatId, $param1 ?? 'ALL', (int) ($param2 ?? 1), $messageId);
                } elseif ($action === 'view') {
                    $this->taskHandler->handleView($user, $chatId, (int) $param1, $messageId);
                } elseif ($action === 'status') {
                    $this->taskHandler->handleStatusChange($user, $chatId, (int) $param1, $param2, $messageId);
                } elseif ($action === 'prio_menu') {
                    $this->client->editMessageText($chatId, $messageId, "🚩 <b>Select Task Priority:</b>", TelegramKeyboard::priorityPicker((int) $param1));
                } elseif ($action === 'prio') {
                    $this->taskHandler->handlePriorityChange($user, $chatId, (int) $param1, $param2, $messageId);
                } elseif ($action === 'due_menu') {
                    $this->client->editMessageText($chatId, $messageId, "⏰ <b>Reschedule Deadline:</b>", TelegramKeyboard::reschedulePicker((int) $param1));
                } elseif ($action === 'due') {
                    $this->taskHandler->handleReschedule($user, $chatId, (int) $param1, $param2, $messageId);
                } elseif ($action === 'del_confirm') {
                    $this->client->editMessageText($chatId, $messageId, "⚠️ <b>Are you sure you want to delete this task?</b>", TelegramKeyboard::deleteConfirmation((int) $param1));
                } elseif ($action === 'del_exec') {
                    $this->taskHandler->handleDeleteExec($user, $chatId, (int) $param1, $messageId);
                } elseif ($action === 'wizard' && $param1 === 'start') {
                    $this->taskHandler->startWizard($user, $chatId, $conv, $messageId);
                } elseif ($action === 'link_goal_menu') {
                    $this->goalHandler->handleLinkPicker($user, $chatId, (int) $param1, $messageId);
                }
                break;

            case 'wiz':
                $this->taskHandler->handleWizardCallback($user, $chatId, $messageId, $action, $param1 ?? '', $conv);
                break;

            case 'habit':
                if ($action === 'list') {
                    $this->habitHandler->handleList($user, $chatId, $messageId);
                } elseif ($action === 'toggle') {
                    $this->habitHandler->handleToggle($user, $chatId, (int) $param1, $messageId, $id);
                } elseif ($action === 'matrix') {
                    $this->habitHandler->handleMatrix($user, $chatId, $messageId);
                }
                break;

            case 'goal':
                if ($action === 'list') {
                    $this->goalHandler->handleList($user, $chatId, $messageId);
                } elseif ($action === 'view') {
                    $this->goalHandler->handleView($user, $chatId, (int) $param1, $messageId);
                } elseif ($action === 'link_picker') {
                    $this->goalHandler->handleLinkPicker($user, $chatId, (int) $param1, $messageId);
                } elseif ($action === 'do_link') {
                    $this->goalHandler->handleDoLink($user, $chatId, (int) $param1, (int) $param2, $messageId, $id);
                }
                break;

            case 'stats':
                if ($action === 'view') {
                    $this->statsHandler->handleStats($user, $chatId, $messageId);
                }
                break;

            case 'ai_task':
                if ($action === 'save') {
                    $draft = $conv->payload ?? [];
                    if (!empty($draft['title'])) {
                        $task = Task::create([
                            'user_id' => $user->id,
                            'title' => $draft['title'],
                            'category' => $draft['category'] ?? 'General',
                            'priority' => $draft['priority'] ?? 'MEDIUM',
                            'status' => 'TODO',
                            'due_date' => $draft['due_date'] ?? now()->toDateString(),
                            'due_time' => $draft['due_time'] ?? '18:00',
                            'reminder_enabled' => true,
                            'reminder_preset' => 'AT_DEADLINE',
                        ]);

                        $dateStr = $task->due_date instanceof Carbon ? $task->due_date->format('Y-m-d') : substr((string)$task->due_date, 0, 10);
                        $timeStr = $task->due_time ? substr($task->due_time, 0, 5) : '09:00';
                        $remindAt = Carbon::parse("{$dateStr} {$timeStr}");
                        TaskReminder::create([
                            'task_id' => $task->id,
                            'user_id' => $user->id,
                            'remind_at' => $remindAt,
                            'status' => 'PENDING',
                            'attempts' => 0,
                        ]);

                        $conv->reset();
                        $this->client->editMessageText(
                            $chatId,
                            $messageId,
                            "✅ <b>Task Saved!</b>\n\n📌 <b>{$task->title}</b>\nDue: {$task->due_date} at {$task->due_time}",
                            TelegramKeyboard::taskDetail($task)
                        );
                    }
                } elseif ($action === 'discard') {
                    $conv->reset();
                    $this->client->editMessageText($chatId, $messageId, "🗑️ <i>Voice draft discarded.</i>", TelegramKeyboard::mainMenu($this->getWebAppUrl()));
                }
                break;
        }

        return ['status' => 'callback_handled'];
    }

    /**
     * Handle /start with linking code
     */
    protected function handleLinkCode(string $code, string $chatId, ?string $telegramUsername): array
    {
        $code = trim(strtoupper($code));
        $user = User::where('telegram_link_code', $code)
            ->where('telegram_link_code_expires_at', '>', now())
            ->first();

        if (!$user) {
            $this->client->sendMessage(
                $chatId,
                "⚠️ <b>Linking Code Invalid or Expired</b>\n\n"
                . "The linking code you provided is invalid or has expired (codes expire after 15 minutes).\n"
                . "Please generate a new linking code inside MyDay Settings and try again."
            );
            return ['status' => 'invalid_code'];
        }

        // Guarantee 1:1 Telegram <-> User binding: unlink this chat_id from any prior user
        User::where('telegram_chat_id', $chatId)
            ->where('id', '!=', $user->id)
            ->update([
                'telegram_chat_id' => null,
                'telegram_username' => null,
                'telegram_linked_at' => null,
            ]);

        // Link account
        $user->update([
            'telegram_chat_id' => $chatId,
            'telegram_username' => $telegramUsername,
            'telegram_linked_at' => now(),
            'telegram_link_code' => null,
            'telegram_link_code_expires_at' => null,
        ]);

        $name = $user->full_name ?? $user->username;
        $welcome = "🎉 <b>Account Linked Successfully!</b>\n\n"
            . "Welcome, <b>{$name}</b>!\n"
            . "Your Telegram is now your universal client for <b>MyDay</b>.\n\n"
            . "You can manage tasks, track habits, review goals, and check stats directly from this chat!";

        $this->client->sendMessage($chatId, $welcome, TelegramKeyboard::mainMenu($this->getWebAppUrl()));

        return ['status' => 'linked', 'user_id' => $user->id];
    }

    /**
     * Handle /start or /menu command
     */
    protected function handleMenuCommand(User $user, string $chatId, ?int $editMessageId = null): array
    {
        $name = $user->full_name ?? $user->username;
        $text = "👋 <b>Hello, {$name}!</b>\n\n"
            . "What would you like to do in <b>MyDay</b> today?\n"
            . "<i>Select an option below or send a quick task message:</i>";

        $keyboard = TelegramKeyboard::mainMenu($this->getWebAppUrl());

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }

        return ['status' => 'menu_rendered'];
    }

    /**
     * Handle /tasks command
     */
    protected function handleTasksCommand(User $user, string $chatId): array
    {
        $this->taskHandler->handleList($user, $chatId, 'ALL', 1);
        return ['status' => 'tasks_rendered'];
    }

    /**
     * Handle /add quick command
     */
    protected function handleAddCommand(User $user, string $chatId, string $args): array
    {
        if (empty(trim($args))) {
            $help = "💡 <b>Quick Add Syntax Example:</b>\n\n"
                . "<code>/add Review pull request due:tomorrow prio:high #Coding</code>\n\n"
                . "• <b>due:</b> <code>today</code>, <code>tomorrow</code>, <code>friday 5pm</code>\n"
                . "• <b>prio:</b> <code>low</code>, <code>medium</code>, <code>high</code>, <code>urgent</code>\n"
                . "• <b>#tag:</b> <code>#Study</code>, <code>#Coding</code>, <code>#Work</code>, <code>#Health</code>\n\n"
                . "Or tap below for conversational step-by-step wizard:";
            $this->client->sendMessage($chatId, $help, ['inline_keyboard' => [[
                ['text' => '➕ Start Task Wizard', 'callback_data' => 'task:wizard:start']
            ]]]);
            return ['status' => 'add_help'];
        }

        $parsed = $this->nlp->parseQuickCommand($args);
        $parsed['user_id'] = $user->id;
        $parsed['status'] = 'TODO';

        $task = Task::create($parsed);

        // Schedule reminder
        if (!empty($task->due_date)) {
            $dateStr = $task->due_date instanceof Carbon ? $task->due_date->format('Y-m-d') : substr((string)$task->due_date, 0, 10);
            $timeStr = $task->due_time ? substr($task->due_time, 0, 5) : '18:00';
            $remindAt = Carbon::parse("{$dateStr} {$timeStr}");
            TaskReminder::create([
                'task_id' => $task->id,
                'user_id' => $user->id,
                'remind_at' => $remindAt,
                'status' => 'PENDING',
                'attempts' => 0,
            ]);
        }

        $msg = "✅ <b>Task Created!</b>\n\n"
            . "📌 <b>{$task->title}</b>\n"
            . "Priority: <b>{$task->priority}</b> | Category: #<b>{$task->category}</b>\n"
            . "Due: <b>{$task->due_date} at {$task->due_time}</b>\n"
            . "🔔 Telegram Reminder Active";

        $this->client->sendMessage($chatId, $msg, TelegramKeyboard::taskDetail($task));
        return ['status' => 'quick_add_success'];
    }

    /**
     * Handle /newtask command
     */
    protected function handleNewTaskCommand(User $user, string $chatId, TelegramConversation $conv): array
    {
        $this->taskHandler->startWizard($user, $chatId, $conv);
        return ['status' => 'wizard_started'];
    }

    /**
     * Handle /habits command
     */
    protected function handleHabitsCommand(User $user, string $chatId): array
    {
        $this->habitHandler->handleList($user, $chatId);
        return ['status' => 'habits_rendered'];
    }

    /**
     * Handle /goals command
     */
    protected function handleGoalsCommand(User $user, string $chatId): array
    {
        $this->goalHandler->handleList($user, $chatId);
        return ['status' => 'goals_rendered'];
    }

    /**
     * Handle /stats command
     */
    protected function handleStatsCommand(User $user, string $chatId): array
    {
        $this->statsHandler->handleStats($user, $chatId);
        return ['status' => 'stats_rendered'];
    }

    /**
     * Handle /app command (Telegram Mini App)
     */
    protected function handleAppCommand(User $user, string $chatId): array
    {
        $webAppUrl = $this->getWebAppUrl();

        $text = "🚀 <b>MyDay Telegram Mini App</b>\n\n"
            . "Open the complete React 19 single-page dashboard directly inside your Telegram window!\n\n"
            . "• Live time blocking & interactive drag-and-drop\n"
            . "• Instant synchronized habit checklist\n"
            . "• Cloud database persistence";

        $webAppBtn = TelegramKeyboard::makeWebAppButton('🚀 Launch MyDay App', $webAppUrl);
        $rows = [];
        if ($webAppBtn) {
            $rows[] = [$webAppBtn];
        }
        $rows[] = [
            ['text' => '🏠 Main Menu', 'callback_data' => 'menu:main'],
        ];

        $keyboard = [
            'inline_keyboard' => $rows,
        ];

        $this->client->sendMessage($chatId, $text, $keyboard);
        return ['status' => 'app_rendered'];
    }

    /**
     * Handle /help command
     */
    protected function handleHelpCommand(string $chatId): array
    {
        $help = "📖 <b>MyDay Bot Commands Guide</b>\n\n"
            . "<b>Core Commands:</b>\n"
            . "• /tasks - View, filter & manage all tasks\n"
            . "• /add [text] - Quick task creation\n"
            . "• /newtask - Step-by-step interactive wizard\n"
            . "• /habits - Daily checklist & 1-tap check-in\n"
            . "• /goals - View strategic goals & progress bars\n"
            . "• /stats - Real-time KPI card & consistency score\n"
            . "• /app - Open Telegram Mini App webview\n"
            . "• /menu - Show main interactive menu\n"
            . "• /cancel - Cancel current multi-step action\n\n"
            . "💡 <b>Smart AI & Voice Input:</b>\n"
            . "• Send any <b>Voice Message</b> to automatically record a task!\n"
            . "• Or type naturally: <i>'Submit project by Friday 5 PM prio:high #Study'</i>";

        $this->client->sendMessage($chatId, $help, TelegramKeyboard::mainMenu($this->getWebAppUrl()));
        return ['status' => 'help_rendered'];
    }

    /**
     * Handle Unknown Command
     */
    protected function handleUnknownCommand(string $chatId, string $cmd): array
    {
        $this->client->sendMessage(
            $chatId,
            "❓ Unknown command: <code>{$cmd}</code>\nSend /help to see all available commands.",
            TelegramKeyboard::mainMenu($this->getWebAppUrl())
        );
        return ['status' => 'unknown_command'];
    }

    /**
     * Handle Natural Language Freeform Text
     */
    protected function handleNaturalLanguageText(User $user, string $chatId, string $text): array
    {
        $parsed = $this->nlp->parseNaturalLanguage($text);

        // Check if user is asking to create a habit
        if (!empty($parsed['is_habit'])) {
            $habit = Habit::create([
                'user_id' => $user->id,
                'name' => $parsed['title'],
                'category' => $parsed['category'],
                'frequency' => 'DAILY',
                'target' => 'Daily',
                'is_active' => true,
            ]);

            $msg = "🔥 <b>Daily Habit Created!</b>\n\n"
                . "<b>Habit:</b> {$habit->name}\n"
                . "Category: #<b>{$habit->category}</b>\n\n"
                . "Check in daily to build your consistency streak!";

            $this->client->sendMessage($chatId, $msg, TelegramKeyboard::habitChecklist([$habit], Carbon::today()->toDateString()));
            return ['status' => 'nlp_habit_created'];
        }

        // Create Task
        $parsed['user_id'] = $user->id;
        $parsed['status'] = 'TODO';

        $task = Task::create($parsed);

        if (!empty($task->due_date)) {
            $dateStr = $task->due_date instanceof Carbon ? $task->due_date->format('Y-m-d') : substr((string)$task->due_date, 0, 10);
            $timeStr = $task->due_time ? substr($task->due_time, 0, 5) : '18:00';
            $remindAt = Carbon::parse("{$dateStr} {$timeStr}");
            TaskReminder::create([
                'task_id' => $task->id,
                'user_id' => $user->id,
                'remind_at' => $remindAt,
                'status' => 'PENDING',
                'attempts' => 0,
            ]);
        }

        $msg = "⚡ <b>Task Auto-Detected & Created!</b>\n\n"
            . "📌 <b>{$task->title}</b>\n"
            . "Priority: <b>{$task->priority}</b> | Category: #<b>{$task->category}</b>\n"
            . "Due: <b>{$task->due_date} at {$task->due_time}</b>\n"
            . "🔔 Telegram Reminder Active";

        $this->client->sendMessage($chatId, $msg, TelegramKeyboard::taskDetail($task));
        return ['status' => 'nlp_task_created'];
    }

    /**
     * Get configured Telegram Web App URL
     */
    protected function getWebAppUrl(): string
    {
        $base = config('telegram.web_app_url') ?: (config('app.url') ?: 'http://localhost:5173');
        return $base . (str_contains($base, '?') ? '&' : '?') . 'twa=1';
    }
}
