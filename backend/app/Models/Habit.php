<?php

namespace App\Models;

use Carbon\Carbon;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Habit extends Model
{
    use HasFactory;

    protected $table = 'habits';

    protected $fillable = [
        'name',
        'description',
        'category',
        'frequency',
        'target',
        'is_active',
        'user_id',
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    public function getActiveAttribute(): bool
    {
        return (bool) ($this->attributes['is_active'] ?? true);
    }

    public function setActiveAttribute($value): void
    {
        $this->attributes['is_active'] = (bool) $value;
    }

    public function completions(): HasMany
    {
        return $this->hasMany(HabitCompletion::class, 'habit_id');
    }

    /**
     * Get current streak count
     */
    public function currentStreak(): int
    {
        return $this->toResponseArray()['currentStreak'] ?? 0;
    }

    /**
     * Check if habit is completed on given date
     */
    public function isCompletedOn(string|Carbon $date): bool
    {
        $dateStr = $date instanceof Carbon ? $date->toDateString() : substr((string)$date, 0, 10);
        return $this->completions()
            ->whereDate('completion_date', $dateStr)
            ->exists();
    }

    /**
     * Compute current streak, longest streak, and completion history
     */
    public function toResponseArray(): array
    {
        $today = Carbon::today();
        $completions = $this->completions()
            ->orderBy('completion_date', 'asc')
            ->get();

        $completedDates = $completions->map(function ($c) {
            return $c->completion_date instanceof Carbon
                ? $c->completion_date->format('Y-m-d')
                : substr($c->completion_date, 0, 10);
        })->unique()->values()->all();

        $dateSet = array_flip($completedDates);
        $todayStr = $today->format('Y-m-d');
        $completedToday = isset($dateSet[$todayStr]);

        // 1. Current Streak calculation
        $currentStreak = 0;
        $checkDate = $completedToday ? $today->copy() : $today->copy()->subDay();
        while (isset($dateSet[$checkDate->format('Y-m-d')])) {
            $currentStreak++;
            $checkDate->subDay();
        }

        // 2. Longest Streak calculation
        $longestStreak = 0;
        $runningStreak = 0;
        $prevDate = null;

        foreach ($completedDates as $dateStr) {
            $currentDate = Carbon::parse($dateStr);
            if ($prevDate === null) {
                $runningStreak = 1;
            } elseif ($currentDate->diffInDays($prevDate) === 1) {
                $runningStreak++;
            } else {
                $runningStreak = 1;
            }
            if ($runningStreak > $longestStreak) {
                $longestStreak = $runningStreak;
            }
            $prevDate = $currentDate;
        }

        // 3. Mini 7-day completion history
        $history = [];
        for ($i = 6; $i >= 0; $i--) {
            $d = $today->copy()->subDays($i)->format('Y-m-d');
            $history[$d] = isset($dateSet[$d]);
        }

        return [
            'id' => $this->id,
            'name' => $this->name,
            'description' => $this->description,
            'category' => $this->category,
            'frequency' => $this->frequency,
            'target' => $this->target,
            'active' => (bool) $this->is_active,
            'currentStreak' => $currentStreak,
            'longestStreak' => $longestStreak,
            'completedToday' => $completedToday,
            'completionHistory' => $history,
            'createdAt' => $this->created_at ? $this->created_at->toISOString() : null,
            'updatedAt' => $this->updated_at ? $this->updated_at->toISOString() : null,
        ];
    }
}
