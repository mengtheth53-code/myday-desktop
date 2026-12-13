<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TaskReminder extends Model
{
    use HasFactory;

    protected $table = 'task_reminders';

    protected $fillable = [
        'user_id',
        'task_id',
        'remind_at',
        'status',
        'attempts',
        'last_attempt_at',
        'sent_at',
        'error_message',
        'telegram_message_id',
    ];

    protected $casts = [
        'remind_at' => 'datetime',
        'last_attempt_at' => 'datetime',
        'sent_at' => 'datetime',
        'attempts' => 'integer',
        'user_id' => 'integer',
        'task_id' => 'integer',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function task(): BelongsTo
    {
        return $this->belongsTo(Task::class, 'task_id');
    }

    /**
     * Scope for pending reminders that are ready to be dispatched
     */
    public function scopeDue($query)
    {
        return $query->where('status', 'PENDING')
                     ->where('remind_at', '<=', now());
    }

    /**
     * Scope for all pending reminders
     */
    public function scopePending($query)
    {
        return $query->where('status', 'PENDING');
    }
}
