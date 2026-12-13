<?php

namespace App\Services\Telegram;

use App\Models\Category;
use App\Models\Goal;
use App\Models\Task;
use App\Models\TaskReminder;
use App\Models\TelegramConversation;
use App\Models\User;
use Carbon\Carbon;

class TelegramTaskHandler
{
    protected TelegramClient $client;

    public function __construct(TelegramClient $client)
    {
        $this->client = $client;
    }

    /**
     * Render paginated list of tasks with interactive filter buttons
     */
    public function handleList(User $user, string $chatId, string $filter = 'ALL', int $page = 1, ?int $editMessageId = null): void
    {
        $query = Task::where('user_id', $user->id);

        if ($filter === 'TODO') {
            $query->where('status', 'TODO');
        } elseif ($filter === 'IN_PROGRESS') {
            $query->where('status', 'IN_PROGRESS');
        } elseif ($filter === 'COMPLETED') {
            $query->where('status', 'COMPLETED');
        }

        $perPage = 6;
        $totalTasks = (clone $query)->count();
        $totalPages = max(1, (int) ceil($totalTasks / $perPage));
        $page = max(1, min($page, $totalPages));

        $tasks = $query->orderByRaw("
            CASE 
                WHEN status = 'IN_PROGRESS' THEN 1
                WHEN status = 'TODO' THEN 2
                ELSE 3
            END,
            CASE 
                WHEN priority = 'URGENT' THEN 1
                WHEN priority = 'HIGH' THEN 2
                WHEN priority = 'MEDIUM' THEN 3
                ELSE 4
            END,
            CASE WHEN due_date IS NULL THEN 1 ELSE 0 END,
            due_date ASC
        ")
        ->skip(($page - 1) * $perPage)
        ->take($perPage)
        ->get();

        $filterLabel = match ($filter) {
            'TODO' => '⏳ To-Do',
            'IN_PROGRESS' => '⚡ In Progress',
            'COMPLETED' => '✅ Completed',
            default => '📋 All Tasks',
        };

        $text = "<b>{$filterLabel}</b> ({$totalTasks} total)\n";
        $text .= "<i>Tap any task to update status, reschedule, or manage details:</i>";

        $keyboard = TelegramKeyboard::taskList($tasks, $filter, $page, $totalPages);

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }
    }

    /**
     * Render Single Task Detail Card
     */
    public function handleView(User $user, string $chatId, int $taskId, ?int $editMessageId = null): void
    {
        $task = Task::where('user_id', $user->id)->find($taskId);

        if (!$task) {
            $text = "⚠️ <b>Task Not Found</b>\nThis task may have been removed.";
            $keyboard = TelegramKeyboard::mainMenu();
            if ($editMessageId) {
                $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
            } else {
                $this->client->sendMessage($chatId, $text, $keyboard);
            }
            return;
        }

        $statusEmoji = match (strtoupper($task->status ?? 'TODO')) {
            'COMPLETED' => '✅ Completed',
            'IN_PROGRESS' => '⚡ In Progress',
            default => '⏳ To-Do',
        };

        $prioEmoji = match (strtoupper($task->priority ?? 'MEDIUM')) {
            'URGENT' => '🔴 Urgent',
            'HIGH' => '🟠 High',
            'MEDIUM' => '🟡 Medium',
            default => '🟢 Low',
        };

        $dueFormatted = 'No deadline';
        if ($task->due_date) {
            $dueCarbon = Carbon::parse($task->due_date);
            $dueFormatted = $dueCarbon->format('M d, Y');
            if ($task->due_time) {
                $dueFormatted .= " at {$task->due_time}";
            }
        }

        $goalText = $task->goal_title ?: 'None';

        $text = "📌 <b>Task Details</b>\n\n"
            . "<b>Title:</b> {$task->title}\n"
            . ($task->description ? "<b>Notes:</b> <i>{$task->description}</i>\n" : "")
            . "<b>Status:</b> {$statusEmoji}\n"
            . "<b>Priority:</b> {$prioEmoji}\n"
            . "<b>Category:</b> #{$task->category}\n"
            . "<b>Due Date:</b> {$dueFormatted}\n"
            . "<b>Linked Goal:</b> {$goalText}\n"
            . ($task->reminder_enabled ? "<b>Telegram Alert:</b> 🔔 Active\n" : "");

        $keyboard = TelegramKeyboard::taskDetail($task);

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }
    }

    /**
     * Update Task Status (TODO <-> IN_PROGRESS <-> COMPLETED)
     */
    public function handleStatusChange(User $user, string $chatId, int $taskId, string $newStatus, ?int $editMessageId = null): void
    {
        $task = Task::where('user_id', $user->id)->find($taskId);
        if (!$task) {
            return;
        }

        $newStatus = strtoupper($newStatus);
        $wasCompleted = $task->status === 'COMPLETED';

        $task->update([
            'status' => $newStatus,
            'completed_at' => $newStatus === 'COMPLETED' ? now() : null,
        ]);

        // If completed, cancel any pending reminders
        if ($newStatus === 'COMPLETED') {
            TaskReminder::where('task_id', $task->id)
                ->where('status', 'PENDING')
                ->update(['status' => 'CANCELLED', 'error_message' => 'Task marked as completed']);

            // Check if goal hits 100%
            if ($task->goal_id) {
                $goal = Goal::find($task->goal_id);
                if ($goal && $goal->progressPercentage() >= 100) {
                    $celebration = "🏆🎉 <b>GOAL ACCOMPLISHED!</b> 🎊✨\n\n"
                        . "Congratulations <b>{$user->full_name}</b>!\n"
                        . "You just completed the final task for:\n"
                        . "🎯 <b>{$goal->title}</b> [■■■■■■■■■■] 100% Complete!\n\n"
                        . "Fantastic momentum! Keep pushing forward! 🚀";
                    $this->client->sendMessage($chatId, $celebration);
                }
            }
        }

        $this->handleView($user, $chatId, $taskId, $editMessageId);
    }

    /**
     * Change Task Priority
     */
    public function handlePriorityChange(User $user, string $chatId, int $taskId, string $priority, ?int $editMessageId = null): void
    {
        $task = Task::where('user_id', $user->id)->find($taskId);
        if ($task) {
            $task->update(['priority' => strtoupper($priority)]);
        }

        $this->handleView($user, $chatId, $taskId, $editMessageId);
    }

    /**
     * Reschedule Deadline
     */
    public function handleReschedule(User $user, string $chatId, int $taskId, string $preset, ?int $editMessageId = null): void
    {
        $task = Task::where('user_id', $user->id)->find($taskId);
        if (!$task) {
            return;
        }

        $newDate = match ($preset) {
            'today' => now()->setTime(18, 0),
            'tomorrow' => now()->addDay()->setTime(10, 0),
            'in_2_days' => now()->addDays(2)->setTime(10, 0),
            'next_monday' => now()->next(Carbon::MONDAY)->setTime(9, 0),
            default => now()->setTime(18, 0),
        };

        $task->update([
            'due_date' => $newDate->toDateString(),
            'due_time' => $newDate->format('H:i'),
        ]);

        // Reschedule reminder if enabled
        if ($task->reminder_enabled) {
            $reminder = TaskReminder::where('task_id', $task->id)->first();
            if ($reminder) {
                $reminder->update([
                    'remind_at' => $newDate,
                    'status' => 'PENDING',
                    'attempts' => 0,
                ]);
            }
        }

        $this->handleView($user, $chatId, $taskId, $editMessageId);
    }

    /**
     * Delete Task
     */
    public function handleDeleteExec(User $user, string $chatId, int $taskId, ?int $editMessageId = null): void
    {
        $task = Task::where('user_id', $user->id)->find($taskId);
        if ($task) {
            TaskReminder::where('task_id', $task->id)->delete();
            $task->delete();
        }

        $this->handleList($user, $chatId, 'ALL', 1, $editMessageId);
    }

    /**
     * Start Conversational Task Creation Wizard
     */
    public function startWizard(User $user, string $chatId, TelegramConversation $conv, ?int $editMessageId = null): void
    {
        $conv->setState('WIZ_TASK_TITLE', ['step' => 1]);

        $text = "✏️ <b>New Task Wizard (Step 1 of 4)</b>\n\n"
            . "Please send the <b>title</b> of the task:\n"
            . "<i>(e.g., 'Prepare presentation slides for mobile project')</i>\n\n"
            . "Send /cancel at any time to abort.";

        $this->client->sendMessage($chatId, $text);
    }

    /**
     * Advance Task Creation Wizard
     */
    public function handleWizardInput(User $user, string $chatId, string $text, TelegramConversation $conv): void
    {
        $state = $conv->state;
        $payload = $conv->payload ?? [];

        if ($state === 'WIZ_TASK_TITLE') {
            $title = trim($text);
            if (empty($title)) {
                $this->client->sendMessage($chatId, "⚠️ Title cannot be empty. Please enter a valid task title:");
                return;
            }

            $conv->setState('WIZ_TASK_PRIO', ['title' => $title]);
            $msg = "🎯 <b>Step 2 of 4: Priority</b>\n\n"
                . "Task: <b>{$title}</b>\n\n"
                . "Choose the urgency level for this task:";
            $this->client->sendMessage($chatId, $msg, TelegramKeyboard::wizardPriority());
        }
    }

    /**
     * Handle Wizard Callback Actions (Priority, Due Date, Category)
     */
    public function handleWizardCallback(User $user, string $chatId, int $messageId, string $action, string $value, TelegramConversation $conv): void
    {
        $payload = $conv->payload ?? [];

        if ($action === 'prio') {
            $conv->setState('WIZ_TASK_DUE', ['priority' => $value]);
            $msg = "📅 <b>Step 3 of 4: Deadline</b>\n\n"
                . "When is this task due?";
            $this->client->editMessageText($chatId, $messageId, $msg, TelegramKeyboard::wizardDue());
        } elseif ($action === 'due') {
            $dueCarbon = match ($value) {
                'today' => now()->setTime(18, 0),
                'tomorrow' => now()->addDay()->setTime(10, 0),
                'in_2_days' => now()->addDays(2)->setTime(10, 0),
                'next_monday' => now()->next(Carbon::MONDAY)->setTime(9, 0),
                default => null,
            };

            $conv->setState('WIZ_TASK_CAT', [
                'due_date' => $dueCarbon?->toDateString(),
                'due_time' => $dueCarbon?->format('H:i'),
            ]);

            $categories = Category::where(function ($q) use ($user) {
                $q->where('user_id', $user->id)->orWhereNull('user_id');
            })->get();

            $msg = "🏷️ <b>Step 4 of 4: Category</b>\n\n"
                . "Select a category tag:";
            $this->client->editMessageText($chatId, $messageId, $msg, TelegramKeyboard::wizardCategory($categories));
        } elseif ($action === 'cat') {
            // Finalize Task Creation
            $taskData = [
                'user_id' => $user->id,
                'title' => $payload['title'] ?? 'New Task',
                'priority' => $payload['priority'] ?? 'MEDIUM',
                'category' => $value,
                'status' => 'TODO',
                'due_date' => $payload['due_date'] ?? now()->toDateString(),
                'due_time' => $payload['due_time'] ?? '18:00',
                'reminder_enabled' => true,
                'reminder_preset' => 'AT_DEADLINE',
            ];

            $task = Task::create($taskData);

            // Create reminder
            if (!empty($task->due_date)) {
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
            }

            $conv->reset();

            $successMsg = "🎉 <b>Task Created Successfully!</b>\n\n"
                . "📌 <b>{$task->title}</b>\n"
                . "Priority: <b>{$task->priority}</b> | Category: #<b>{$task->category}</b>\n"
                . "Due: <b>{$task->due_date} at {$task->due_time}</b>\n"
                . "🔔 Automatic Telegram Alert Scheduled.";

            $this->client->editMessageText($chatId, $messageId, $successMsg, TelegramKeyboard::taskDetail($task));
        } elseif ($action === 'cancel') {
            $conv->reset();
            $this->client->editMessageText($chatId, $messageId, "❌ <i>Task creation wizard cancelled.</i>", TelegramKeyboard::mainMenu());
        }
    }
}
