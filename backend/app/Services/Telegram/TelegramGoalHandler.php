<?php

namespace App\Services\Telegram;

use App\Models\Goal;
use App\Models\Task;
use App\Models\User;
use Carbon\Carbon;

class TelegramGoalHandler
{
    protected TelegramClient $client;

    public function __construct(TelegramClient $client)
    {
        $this->client = $client;
    }

    /**
     * Render Goals Overview with ASCII Progress Bars
     */
    public function handleList(User $user, string $chatId, ?int $editMessageId = null): void
    {
        $goals = Goal::where('user_id', $user->id)
            ->with(['tasks'])
            ->get();

        if ($goals->isEmpty()) {
            $text = "🎯 <b>Strategic Goals</b>\n\n"
                . "You don't have any goals set yet.\n"
                . "Create and track big milestones on the MyDay Web or Mobile apps!";
            $keyboard = TelegramKeyboard::mainMenu();

            if ($editMessageId) {
                $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
            } else {
                $this->client->sendMessage($chatId, $text, $keyboard);
            }
            return;
        }

        $text = "🎯 <b>Strategic Goals & Milestones</b>\n\n";

        foreach ($goals as $goal) {
            $pct = $goal->progressPercentage();
            $progressBar = $this->renderProgressBar($pct);
            $total = $goal->totalTasksCount();
            $completed = $goal->completedTasksCount();

            $icon = $pct >= 100 ? '🏆' : ($pct >= 50 ? '📈' : '🎯');

            $text .= "{$icon} <b>{$goal->title}</b>\n"
                . "<code>{$progressBar}</code> <b>{$pct}%</b> ({$completed}/{$total} tasks)\n"
                . "🏷️ #{$goal->category}"
                . ($goal->target_date ? " • 🏁 Due " . Carbon::parse($goal->target_date)->format('M Y') : "")
                . "\n\n";
        }

        $text .= "<i>Tap any goal below to inspect linked tasks or link more:</i>";

        $keyboard = TelegramKeyboard::goalList($goals);

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }
    }

    /**
     * Render Single Goal Detail Card
     */
    public function handleView(User $user, string $chatId, int $goalId, ?int $editMessageId = null): void
    {
        $goal = Goal::where('user_id', $user->id)
            ->with(['tasks'])
            ->find($goalId);

        if (!$goal) {
            return;
        }

        $pct = $goal->progressPercentage();
        $progressBar = $this->renderProgressBar($pct);
        $total = $goal->totalTasksCount();
        $completed = $goal->completedTasksCount();

        $text = "🎯 <b>Goal: {$goal->title}</b>\n\n"
            . ($goal->description ? "<i>{$goal->description}</i>\n\n" : "")
            . "<b>Progress:</b> <code>{$progressBar}</code> <b>{$pct}%</b>\n"
            . "<b>Execution:</b> {$completed} of {$total} tasks completed\n"
            . "<b>Category:</b> #{$goal->category}\n"
            . ($goal->target_metric ? "<b>Target Metric:</b> {$goal->target_metric}\n" : "")
            . ($goal->target_date ? "<b>Target Date:</b> " . Carbon::parse($goal->target_date)->format('M d, Y') . "\n" : "")
            . "\n<b>Linked Tasks:</b>\n";

        if ($goal->tasks->isEmpty()) {
            $text .= "<i>No tasks linked yet. Tap 'Link an Existing Task' below!</i>\n";
        } else {
            foreach ($goal->tasks as $t) {
                $statusIcon = $t->status === 'COMPLETED' ? '✅' : ($t->status === 'IN_PROGRESS' ? '⚡' : '⏳');
                $text .= "• {$statusIcon} {$t->title}\n";
            }
        }

        $keyboard = TelegramKeyboard::goalDetail($goal);

        if ($editMessageId) {
            $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
        } else {
            $this->client->sendMessage($chatId, $text, $keyboard);
        }
    }

    /**
     * Link Task Picker
     */
    public function handleLinkPicker(User $user, string $chatId, int $goalId, ?int $editMessageId = null): void
    {
        $unlinkedTasks = Task::where('user_id', $user->id)
            ->where(function ($q) use ($goalId) {
                $q->whereNull('goal_id')->orWhere('goal_id', '!=', $goalId);
            })
            ->take(8)
            ->get();

        if ($unlinkedTasks->isEmpty()) {
            $this->client->editMessageText(
                $chatId,
                $editMessageId,
                "ℹ️ All your existing tasks are already linked to this goal or another goal.",
                TelegramKeyboard::goalDetail(Goal::find($goalId))
            );
            return;
        }

        $text = "🔗 <b>Select a Task to Link:</b>\n"
            . "<i>Tap a task below to connect it to this goal:</i>";

        $keyboard = TelegramKeyboard::linkGoalTaskPicker($unlinkedTasks, $goalId);
        $this->client->editMessageText($chatId, $editMessageId, $text, $keyboard);
    }

    /**
     * Execute Task Linking
     */
    public function handleDoLink(User $user, string $chatId, int $goalId, int $taskId, ?int $editMessageId = null, ?string $callbackId = null): void
    {
        $goal = Goal::where('user_id', $user->id)->find($goalId);
        $task = Task::where('user_id', $user->id)->find($taskId);

        if ($goal && $task) {
            $task->update([
                'goal_id' => $goal->id,
                'goal_title' => $goal->title,
            ]);

            if ($callbackId) {
                $this->client->answerCallbackQuery($callbackId, "✅ Linked '{$task->title}' to {$goal->title}!", false);
            }
        }

        $this->handleView($user, $chatId, $goalId, $editMessageId);
    }

    /**
     * Render ASCII 10-block progress bar
     */
    protected function renderProgressBar(int $percentage): string
    {
        $clamped = max(0, min(100, $percentage));
        $filledBlocks = (int) round($clamped / 10);
        $emptyBlocks = 10 - $filledBlocks;

        return str_repeat('■', $filledBlocks) . str_repeat('□', $emptyBlocks);
    }
}
