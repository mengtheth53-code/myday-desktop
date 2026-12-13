<?php

namespace App\Services\Telegram;

use App\Models\Goal;
use App\Models\Habit;
use App\Models\Task;

class TelegramKeyboard
{
    /**
     * Helper to safely generate WebApp or URL button (Telegram requires HTTPS and public domain)
     */
    public static function makeWebAppButton(string $text = '🚀 Open MyDay Web App', ?string $webAppUrl = null): ?array
    {
        $url = $webAppUrl ?: config('telegram.web_app_url');

        if (empty($url) || str_contains($url, 'localhost') || str_contains($url, '127.0.0.1')) {
            return null;
        }

        if (!str_contains($url, 'twa=')) {
            $url .= (str_contains($url, '?') ? '&' : '?') . 'twa=1';
        }

        if (str_starts_with(strtolower($url), 'https://')) {
            return ['text' => $text, 'web_app' => ['url' => $url]];
        }

        return ['text' => $text, 'url' => $url];
    }

    /**
     * Main Navigation Menu Keyboard
     */
    public static function mainMenu(?string $webAppUrl = null): array
    {
        $keyboard = [
            [
                ['text' => '📋 Tasks', 'callback_data' => 'task:list:ALL:1'],
                ['text' => '🔥 Habits', 'callback_data' => 'habit:list'],
            ],
            [
                ['text' => '🎯 Goals', 'callback_data' => 'goal:list'],
                ['text' => '📊 Stats & KPIs', 'callback_data' => 'stats:view'],
            ],
            [
                ['text' => '➕ New Task Wizard', 'callback_data' => 'task:wizard:start'],
            ],
        ];

        $webBtn = self::makeWebAppButton('🚀 Open MyDay Web App', $webAppUrl);
        if ($webBtn) {
            $keyboard[] = [$webBtn];
        }

        return ['inline_keyboard' => $keyboard];
    }

    /**
     * Task List View with Filters and Pagination
     */
    public static function taskList($tasks, string $filter = 'ALL', int $page = 1, int $totalPages = 1): array
    {
        $keyboard = [];

        // 1. Filter Row
        $filterButtons = [
            ['text' => ($filter === 'ALL' ? '• 📋 All •' : '📋 All'), 'callback_data' => 'task:list:ALL:1'],
            ['text' => ($filter === 'TODO' ? '• ⏳ Todo •' : '⏳ Todo'), 'callback_data' => 'task:list:TODO:1'],
            ['text' => ($filter === 'IN_PROGRESS' ? '• ⚡ Doing •' : '⚡ Doing'), 'callback_data' => 'task:list:IN_PROGRESS:1'],
            ['text' => ($filter === 'COMPLETED' ? '• ✅ Done •' : '✅ Done'), 'callback_data' => 'task:list:COMPLETED:1'],
        ];
        $keyboard[] = $filterButtons;

        // 2. Task Items (1 button per task)
        foreach ($tasks as $task) {
            $statusEmoji = match (strtoupper($task->status ?? 'TODO')) {
                'COMPLETED' => '✅',
                'IN_PROGRESS' => '⚡',
                default => '⏳',
            };

            $prioEmoji = match (strtoupper($task->priority ?? 'MEDIUM')) {
                'URGENT' => '🔴',
                'HIGH' => '🟠',
                'MEDIUM' => '🟡',
                default => '🟢',
            };

            $title = mb_strimwidth($task->title, 0, 26, '..');
            $keyboard[] = [
                ['text' => "{$statusEmoji} {$prioEmoji} {$title}", 'callback_data' => "task:view:{$task->id}"],
            ];
        }

        // 3. Pagination Row
        if ($totalPages > 1) {
            $pagiRow = [];
            if ($page > 1) {
                $prevPage = $page - 1;
                $pagiRow[] = ['text' => '◀️ Prev', 'callback_data' => "task:list:{$filter}:{$prevPage}"];
            }
            $pagiRow[] = ['text' => "Page {$page}/{$totalPages}", 'callback_data' => 'noop'];
            if ($page < $totalPages) {
                $nextPage = $page + 1;
                $pagiRow[] = ['text' => 'Next ▶️', 'callback_data' => "task:list:{$filter}:{$nextPage}"];
            }
            $keyboard[] = $pagiRow;
        }

        // 4. Action Row
        $keyboard[] = [
            ['text' => '➕ Add Task', 'callback_data' => 'task:wizard:start'],
            ['text' => '🏠 Main Menu', 'callback_data' => 'menu:main'],
        ];

        return ['inline_keyboard' => $keyboard];
    }

    /**
     * Single Task Detail Actions Keyboard
     */
    public static function taskDetail(Task $task): array
    {
        $keyboard = [];
        $status = strtoupper($task->status ?? 'TODO');

        // Status Actions
        if ($status === 'TODO') {
            $keyboard[] = [
                ['text' => '⚡ Start Working', 'callback_data' => "task:status:{$task->id}:IN_PROGRESS"],
                ['text' => '✅ Mark Done', 'callback_data' => "task:status:{$task->id}:COMPLETED"],
            ];
        } elseif ($status === 'IN_PROGRESS') {
            $keyboard[] = [
                ['text' => '✅ Mark Done', 'callback_data' => "task:status:{$task->id}:COMPLETED"],
                ['text' => '↩️ Move to Todo', 'callback_data' => "task:status:{$task->id}:TODO"],
            ];
        } else {
            $keyboard[] = [
                ['text' => '↩️ Reopen Task', 'callback_data' => "task:status:{$task->id}:TODO"],
            ];
        }

        // Edit Attributes
        $keyboard[] = [
            ['text' => '🚩 Priority', 'callback_data' => "task:prio_menu:{$task->id}"],
            ['text' => '⏰ Reschedule', 'callback_data' => "task:due_menu:{$task->id}"],
        ];

        // Goal Linking
        $keyboard[] = [
            ['text' => '🎯 Link to Goal', 'callback_data' => "task:link_goal_menu:{$task->id}"],
            ['text' => '🗑️ Delete', 'callback_data' => "task:del_confirm:{$task->id}"],
        ];

        // Back
        $keyboard[] = [
            ['text' => '🔙 Back to Tasks', 'callback_data' => 'task:list:ALL:1'],
            ['text' => '🏠 Menu', 'callback_data' => 'menu:main'],
        ];

        return ['inline_keyboard' => $keyboard];
    }

    /**
     * Priority Picker Keyboard
     */
    public static function priorityPicker(int $taskId): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '🟢 Low', 'callback_data' => "task:prio:{$taskId}:LOW"],
                    ['text' => '🟡 Medium', 'callback_data' => "task:prio:{$taskId}:MEDIUM"],
                ],
                [
                    ['text' => '🟠 High', 'callback_data' => "task:prio:{$taskId}:HIGH"],
                    ['text' => '🔴 Urgent', 'callback_data' => "task:prio:{$taskId}:URGENT"],
                ],
                [
                    ['text' => '🔙 Cancel', 'callback_data' => "task:view:{$taskId}"],
                ],
            ],
        ];
    }

    /**
     * Reschedule Deadline Picker
     */
    public static function reschedulePicker(int $taskId): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '📅 Today (18:00)', 'callback_data' => "task:due:{$taskId}:today"],
                    ['text' => '🌅 Tomorrow (10:00)', 'callback_data' => "task:due:{$taskId}:tomorrow"],
                ],
                [
                    ['text' => '🗓️ In 2 Days', 'callback_data' => "task:due:{$taskId}:in_2_days"],
                    ['text' => '📆 Next Monday', 'callback_data' => "task:due:{$taskId}:next_monday"],
                ],
                [
                    ['text' => '🔙 Cancel', 'callback_data' => "task:view:{$taskId}"],
                ],
            ],
        ];
    }

    /**
     * Delete Confirmation Dialog Keyboard
     */
    public static function deleteConfirmation(int $taskId): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '⚠️ Yes, Delete Task', 'callback_data' => "task:del_exec:{$taskId}"],
                    ['text' => '❌ Cancel', 'callback_data' => "task:view:{$taskId}"],
                ],
            ],
        ];
    }

    /**
     * Daily Habit Checklist Keyboard with 1-Tap Toggle
     */
    public static function habitChecklist($habits, string $todayDate): array
    {
        $keyboard = [];

        foreach ($habits as $habit) {
            $isDone = $habit->isCompletedOn($todayDate);
            $icon = $isDone ? '✅' : '⭕';
            $streak = $habit->currentStreak();
            $actionLabel = $isDone ? "Undo {$habit->name}" : "Check In: {$habit->name}";

            $keyboard[] = [
                [
                    'text' => "{$icon} {$habit->name} (🔥 {$streak}d)",
                    'callback_data' => "habit:toggle:{$habit->id}",
                ],
            ];
        }

        $keyboard[] = [
            ['text' => '📊 7-Day Consistency Matrix', 'callback_data' => 'habit:matrix'],
        ];

        $keyboard[] = [
            ['text' => '🏠 Main Menu', 'callback_data' => 'menu:main'],
        ];

        return ['inline_keyboard' => $keyboard];
    }

    /**
     * Goal List Keyboard
     */
    public static function goalList($goals): array
    {
        $keyboard = [];

        foreach ($goals as $goal) {
            $pct = $goal->progressPercentage();
            $icon = $pct >= 100 ? '🏆' : ($pct >= 50 ? '📈' : '🎯');
            $keyboard[] = [
                [
                    'text' => "{$icon} {$goal->title} ({$pct}%)",
                    'callback_data' => "goal:view:{$goal->id}",
                ],
            ];
        }

        $keyboard[] = [
            ['text' => '🏠 Main Menu', 'callback_data' => 'menu:main'],
        ];

        return ['inline_keyboard' => $keyboard];
    }

    /**
     * Goal Detail Keyboard
     */
    public static function goalDetail(Goal $goal): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '🔗 Link an Existing Task', 'callback_data' => "goal:link_picker:{$goal->id}"],
                ],
                [
                    ['text' => '🔙 Back to Goals', 'callback_data' => 'goal:list'],
                    ['text' => '🏠 Menu', 'callback_data' => 'menu:main'],
                ],
            ],
        ];
    }

    /**
     * Link Goal Picker (Lists unlinked tasks to connect)
     */
    public static function linkGoalTaskPicker($tasks, int $goalId): array
    {
        $keyboard = [];

        foreach ($tasks as $task) {
            $keyboard[] = [
                ['text' => "➕ {$task->title}", 'callback_data' => "goal:do_link:{$goalId}:{$task->id}"],
            ];
        }

        $keyboard[] = [
            ['text' => '🔙 Cancel', 'callback_data' => "goal:view:{$goalId}"],
        ];

        return ['inline_keyboard' => $keyboard];
    }

    /**
     * Voice / AI Task Draft Confirmation Keyboard
     */
    public static function voiceConfirmation(): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '✅ Save Task', 'callback_data' => 'ai_task:save'],
                    ['text' => '❌ Discard', 'callback_data' => 'ai_task:discard'],
                ],
            ],
        ];
    }

    /**
     * Priority Picker for Wizard Step
     */
    public static function wizardPriority(): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '🟢 Low', 'callback_data' => 'wiz:prio:LOW'],
                    ['text' => '🟡 Medium', 'callback_data' => 'wiz:prio:MEDIUM'],
                ],
                [
                    ['text' => '🟠 High', 'callback_data' => 'wiz:prio:HIGH'],
                    ['text' => '🔴 Urgent', 'callback_data' => 'wiz:prio:URGENT'],
                ],
                [
                    ['text' => '❌ Cancel Wizard', 'callback_data' => 'wiz:cancel'],
                ],
            ],
        ];
    }

    /**
     * Due Date Picker for Wizard Step
     */
    public static function wizardDue(): array
    {
        return [
            'inline_keyboard' => [
                [
                    ['text' => '📅 Today (18:00)', 'callback_data' => 'wiz:due:today'],
                    ['text' => '🌅 Tomorrow (10:00)', 'callback_data' => 'wiz:due:tomorrow'],
                ],
                [
                    ['text' => '🗓️ In 2 Days', 'callback_data' => 'wiz:due:in_2_days'],
                    ['text' => '📆 Next Monday', 'callback_data' => 'wiz:due:next_monday'],
                ],
                [
                    ['text' => '⏭️ Skip Due Date', 'callback_data' => 'wiz:due:none'],
                    ['text' => '❌ Cancel', 'callback_data' => 'wiz:cancel'],
                ],
            ],
        ];
    }

    /**
     * Category Picker for Wizard Step
     */
    public static function wizardCategory($categories): array
    {
        $keyboard = [];
        $row = [];

        foreach ($categories as $cat) {
            $row[] = ['text' => "🏷️ {$cat->name}", 'callback_data' => "wiz:cat:{$cat->name}"];
            if (count($row) === 2) {
                $keyboard[] = $row;
                $row = [];
            }
        }
        if (!empty($row)) {
            $keyboard[] = $row;
        }

        $keyboard[] = [
            ['text' => '⏭️ General (Default)', 'callback_data' => 'wiz:cat:General'],
            ['text' => '❌ Cancel', 'callback_data' => 'wiz:cancel'],
        ];

        return ['inline_keyboard' => $keyboard];
    }
}
