<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Task extends Model
{
    use HasFactory;

    protected $table = 'tasks';

    protected $fillable = [
        'title',
        'description',
        'status',
        'priority',
        'due_date',
        'due_time',
        'category',
        'goal_id',
        'estimated_minutes',
        'completed_at',
        'reminder_enabled',
        'reminder_time',
        'reminder_preset',
        'user_id',
    ];

    protected $casts = [
        'due_date' => 'date:Y-m-d',
        'completed_at' => 'datetime',
        'reminder_time' => 'datetime',
        'reminder_enabled' => 'boolean',
        'estimated_minutes' => 'integer',
        'goal_id' => 'integer',
        'user_id' => 'integer',
    ];

    public function goal(): BelongsTo
    {
        return $this->belongsTo(Goal::class, 'goal_id');
    }

    public function getGoalTitleAttribute(): ?string
    {
        return $this->goal?->title;
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function reminders(): HasMany
    {
        return $this->hasMany(TaskReminder::class, 'task_id');
    }

    public function latestReminder(): HasOne
    {
        return $this->hasOne(TaskReminder::class, 'task_id')->latestOfMany();
    }

    /**
     * Transform to match frontend / mobile TaskResponseDto format
     */
    public function toResponseArray(): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'status' => $this->status,
            'priority' => $this->priority,
            'dueDate' => $this->due_date ? $this->due_date->format('Y-m-d') : null,
            'dueTime' => $this->due_time ? substr($this->due_time, 0, 8) : null,
            'category' => $this->category,
            'goalId' => $this->goal_id,
            'goalTitle' => $this->goal ? $this->goal->title : null,
            'estimatedMinutes' => $this->estimated_minutes,
            'completedAt' => $this->completed_at ? $this->completed_at->toISOString() : null,
            'reminderEnabled' => (bool) $this->reminder_enabled,
            'reminderTime' => $this->reminder_time ? $this->reminder_time->toISOString() : null,
            'reminderPreset' => $this->reminder_preset,
            'reminderStatus' => $this->relationLoaded('latestReminder') && $this->latestReminder
                ? $this->latestReminder->status
                : ($this->reminder_enabled ? 'PENDING' : null),
            'createdAt' => $this->created_at ? $this->created_at->toISOString() : null,
            'updatedAt' => $this->updated_at ? $this->updated_at->toISOString() : null,
        ];
    }
}
