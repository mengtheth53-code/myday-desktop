<?php

namespace App\Services\Telegram;

use Carbon\Carbon;

class TelegramNlpService
{
    /**
     * Parse structured quick command:
     * /add <title> due:<time> prio:<priority> #<Category>
     */
    public function parseQuickCommand(string $input): array
    {
        $text = preg_replace('/^\/add\s+/i', '', trim($input));

        $category = 'General';
        $priority = 'MEDIUM';
        $dueDate = null;
        $dueTime = null;

        // 1. Extract hashtag category (e.g. #Coding, #Study)
        if (preg_match('/#([A-Za-z0-9_-]+)/', $text, $catMatch)) {
            $category = ucfirst($catMatch[1]);
            $text = trim(str_replace($catMatch[0], '', $text));
        }

        // 2. Extract priority (e.g. prio:high, priority:urgent)
        if (preg_match('/\b(?:prio|priority):(low|med|medium|high|urgent)\b/i', $text, $prioMatch)) {
            $p = strtolower($prioMatch[1]);
            $priority = match ($p) {
                'low' => 'LOW',
                'high' => 'HIGH',
                'urgent' => 'URGENT',
                default => 'MEDIUM',
            };
            $text = trim(str_replace($prioMatch[0], '', $text));
        }

        // 3. Extract due date / time (e.g. due:tomorrow 2pm, due:today 18:00, due:friday 5pm, due:tomorrow)
        if (preg_match('/\bdue:([^\s]+(?:\s+(?:\d{1,2}(?::\d{2})?\s*(?:am|pm)?|\d{1,2}:\d{2}))?)/i', $text, $dueMatch)) {
            $rawDue = $dueMatch[1];
            $parsedDate = $this->parseDateExpression($rawDue);
            if ($parsedDate) {
                $dueDate = $parsedDate->toDateString();
                $dueTime = $parsedDate->format('H:i');
            }
            $text = trim(str_replace($dueMatch[0], '', $text));
        }

        // Clean up title
        $title = trim(preg_replace('/\s+/', ' ', $text));
        if (empty($title)) {
            $title = 'Untitled Task';
        }

        return [
            'title' => $title,
            'category' => $category,
            'priority' => $priority,
            'due_date' => $dueDate ?? now()->toDateString(),
            'due_time' => $dueTime ?? '18:00',
            'reminder_enabled' => true,
            'reminder_preset' => 'AT_DEADLINE',
        ];
    }

    /**
     * Natural Language Freeform Text & Voice Note NLP parser
     */
    public function parseNaturalLanguage(string $rawText): array
    {
        $text = trim($rawText);

        // Check if user is asking to create a habit: e.g. "every day", "daily", "every 2 hours"
        $isHabit = (bool) preg_match('/\b(every day|daily|every morning|every night|habit|every \d+ hours)\b/i', $text);

        // Strip conversational prefixes
        $cleaned = preg_replace('/^(?:please\s+)?(?:remind me to|remember to|i need to|i have to|don\'t forget to|task:|todo:)\s+/i', '', $text);

        $priority = 'MEDIUM';
        if (preg_match('/\b(?:prio|priority):(low|med|medium|high|urgent)\b/i', $cleaned, $prioMatch)) {
            $p = strtolower($prioMatch[1]);
            $priority = match ($p) {
                'low' => 'LOW',
                'high' => 'HIGH',
                'urgent' => 'URGENT',
                default => 'MEDIUM',
            };
            $cleaned = trim(str_replace($prioMatch[0], '', $cleaned));
        } elseif (preg_match('/\b(urgent|asap|critical|critial|emergency|immediately)\b/i', $cleaned)) {
            $priority = 'URGENT';
        } elseif (preg_match('/\b(high priority|important|must do)\b/i', $cleaned)) {
            $priority = 'HIGH';
        } elseif (preg_match('/\b(low priority|when possible|someday|minor)\b/i', $cleaned)) {
            $priority = 'LOW';
        }

        // Infer category from keywords or hashtag
        $category = 'General';
        if (preg_match('/#([A-Za-z0-9_-]+)/', $cleaned, $catMatch)) {
            $category = ucfirst($catMatch[1]);
            $cleaned = trim(str_replace($catMatch[0], '', $cleaned));
        } elseif (preg_match('/\b(study|read|book|exam|homework|assignment|lecture|quiz)\b/i', $cleaned)) {
            $category = 'Study';
        } elseif (preg_match('/\b(code|coding|bug|pr|pull request|deploy|api|test|git|repo|database)\b/i', $cleaned)) {
            $category = 'Coding';
        } elseif (preg_match('/\b(work|client|meeting|presentation|report|email|sync)\b/i', $cleaned)) {
            $category = 'Work';
        } elseif (preg_match('/\b(gym|workout|water|run|walk|exercise|sleep|health|diet|meditate)\b/i', $cleaned)) {
            $category = 'Health';
        } elseif (preg_match('/\b(buy|groceries|shopping|call|clean|laundry|chores)\b/i', $cleaned)) {
            $category = 'Personal';
        }

        // Extract deadline expressions: "by tomorrow 5pm", "by Friday 5 PM", "on Friday", "tonight", "at 3pm"
        $dueDate = null;
        $dueTime = null;

        if (preg_match('/\b(?:by|at|on|due|before)\s+([a-zA-Z0-9:\s]+)/i', $cleaned, $prefixMatch)) {
            $candidateWords = preg_split('/\s+/', trim($prefixMatch[1]));
            $matchedExpr = null;
            $parsedDate = null;

            for ($len = min(4, count($candidateWords)); $len >= 1; $len--) {
                $sub = implode(' ', array_slice($candidateWords, 0, $len));
                $p = $this->parseDateExpression($sub);
                if ($p) {
                    $matchedExpr = $sub;
                    $parsedDate = $p;
                    break;
                }
            }

            if ($parsedDate && $matchedExpr) {
                $dueDate = $parsedDate->toDateString();
                $dueTime = $parsedDate->format('H:i');
                $cleaned = trim(preg_replace('/\b(?:by|at|on|due|before)\s+' . preg_quote($matchedExpr, '/') . '\b/i', '', $cleaned));
            }
        } elseif (preg_match('/\b(tomorrow|tonight|today|next week)\b/i', $cleaned, $dayMatch)) {
            $parsed = $this->parseDateExpression($dayMatch[1]);
            if ($parsed) {
                $dueDate = $parsed->toDateString();
                $dueTime = $parsed->format('H:i');
                $cleaned = trim(str_replace($dayMatch[0], '', $cleaned));
            }
        }

        // Clean up title
        $title = ucfirst(trim(preg_replace('/\s+/', ' ', $cleaned)));
        if (empty($title)) {
            $title = 'Quick Task from Telegram';
        }

        return [
            'is_habit' => $isHabit,
            'title' => $title,
            'category' => $category,
            'priority' => $priority,
            'due_date' => $dueDate ?? now()->toDateString(),
            'due_time' => $dueTime ?? '18:00',
            'reminder_enabled' => true,
            'reminder_preset' => 'AT_DEADLINE',
        ];
    }

    /**
     * Resolve natural date/time strings into a Carbon instance
     */
    public function parseDateExpression(string $expr): ?Carbon
    {
        $expr = strtolower(trim($expr));

        try {
            if ($expr === 'today') {
                return now()->setTime(18, 0);
            }
            if ($expr === 'tonight') {
                return now()->setTime(20, 0);
            }
            if ($expr === 'tomorrow') {
                return now()->addDay()->setTime(10, 0);
            }
            if ($expr === 'in_2_days') {
                return now()->addDays(2)->setTime(10, 0);
            }
            if ($expr === 'next_monday' || $expr === 'next week') {
                return now()->next(Carbon::MONDAY)->setTime(9, 0);
            }

            // General Carbon parse
            return Carbon::parse($expr);
        } catch (\Throwable) {
            return null;
        }
    }
}
