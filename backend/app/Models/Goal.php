<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Goal extends Model
{
    use HasFactory;

    protected $table = 'goals';

    protected $fillable = [
        'title',
        'description',
        'category',
        'start_date',
        'target_date',
        'status',
        'target_metric',
        'user_id',
    ];

    protected $casts = [
        'start_date' => 'date:Y-m-d',
        'target_date' => 'date:Y-m-d',
    ];

    public function tasks(): HasMany
    {
        return $this->hasMany(Task::class, 'goal_id');
    }

    /**
     * Empirical progress percentage calculated dynamically from associated tasks
     */
    public function getProgressPercentageAttribute(): int
    {
        if ($this->status === 'COMPLETED') {
            return 100;
        }

        $total = $this->tasks()->count();
        if ($total === 0) {
            return 0;
        }

        $completed = $this->tasks()->where('status', 'COMPLETED')->count();
        return (int) round(($completed / $total) * 100);
    }

    public function getTotalTasksAttribute(): int
    {
        return $this->tasks()->count();
    }

    public function getCompletedTasksAttribute(): int
    {
        return $this->tasks()->where('status', 'COMPLETED')->count();
    }

    public function progressPercentage(): int
    {
        return $this->progress_percentage;
    }

    public function totalTasksCount(): int
    {
        return $this->total_tasks;
    }

    public function completedTasksCount(): int
    {
        return $this->completed_tasks;
    }

    /**
     * Transform to match frontend DTO expectation
     */
    public function toResponseArray(): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'category' => $this->category,
            'startDate' => $this->start_date ? $this->start_date->format('Y-m-d') : null,
            'targetDate' => $this->target_date ? $this->target_date->format('Y-m-d') : null,
            'status' => $this->status,
            'targetMetric' => $this->target_metric,
            'totalTasks' => $this->total_tasks,
            'completedTasks' => $this->completed_tasks,
            'progressPercentage' => $this->progress_percentage,
            'createdAt' => $this->created_at ? $this->created_at->toISOString() : null,
            'updatedAt' => $this->updated_at ? $this->updated_at->toISOString() : null,
        ];
    }
}
