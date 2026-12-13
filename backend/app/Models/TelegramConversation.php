<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TelegramConversation extends Model
{
    use HasFactory;

    protected $fillable = [
        'chat_id',
        'user_id',
        'state',
        'payload',
        'last_message_id',
        'last_interaction_at',
    ];

    protected $casts = [
        'payload' => 'array',
        'last_interaction_at' => 'datetime',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Get or create a conversation record for a specific chat ID.
     */
    public static function getOrCreateForChat(string $chatId, ?User $user = null): self
    {
        $conv = static::firstOrCreate(
            ['chat_id' => $chatId],
            [
                'user_id' => $user?->id,
                'state' => 'IDLE',
                'payload' => [],
                'last_interaction_at' => now(),
            ]
        );

        if ($user && $conv->user_id !== $user->id) {
            $conv->update(['user_id' => $user->id]);
        }

        return $conv;
    }

    /**
     * Set conversation state with payload.
     */
    public function setState(string $state, array $payload = []): self
    {
        $this->update([
            'state' => $state,
            'payload' => array_merge($this->payload ?? [], $payload),
            'last_interaction_at' => now(),
        ]);

        return $this;
    }

    /**
     * Reset conversation to idle.
     */
    public function reset(): self
    {
        $this->update([
            'state' => 'IDLE',
            'payload' => [],
            'last_interaction_at' => now(),
        ]);

        return $this;
    }
}
