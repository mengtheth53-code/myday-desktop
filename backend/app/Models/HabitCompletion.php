<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class HabitCompletion extends Model
{
    use HasFactory;

    protected $table = 'habit_completions';

    public $timestamps = false; // Only created_at in V3 schema

    protected $fillable = [
        'habit_id',
        'completion_date',
        'note',
        'created_at',
    ];

    protected $casts = [
        'completion_date' => 'date:Y-m-d',
    ];

    public function habit(): BelongsTo
    {
        return $this->belongsTo(Habit::class, 'habit_id');
    }

    protected static function booted()
    {
        static::creating(function ($model) {
            if (empty($model->created_at)) {
                $model->created_at = now();
            }
        });
    }
}
