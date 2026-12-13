<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $table = 'users';

    protected $fillable = [
        'username',
        'email',
        'password_hash',
        'full_name',
        'timezone',
        'role',
        'enabled',
        'telegram_chat_id',
        'telegram_username',
        'telegram_linked_at',
        'telegram_link_code',
        'telegram_link_code_expires_at',
    ];

    protected $casts = [
        'telegram_linked_at' => 'datetime',
        'telegram_link_code_expires_at' => 'datetime',
        'enabled' => 'boolean',
    ];

    protected $hidden = [
        'password_hash',
        'remember_token',
        'telegram_link_code',
    ];

    public function reminders(): HasMany
    {
        return $this->hasMany(TaskReminder::class, 'user_id');
    }

    /**
     * Check if user has an active linked Telegram account
     */
    public function isTelegramLinked(): bool
    {
        return !empty($this->telegram_chat_id) && $this->telegram_linked_at !== null;
    }

    /**
     * Generate a secure, single-use, expiring linking code (e.g. LINK-4A8F-9C2E)
     */
    public function generateTelegramLinkCode(): string
    {
        $lifetime = config('telegram.link_code_lifetime_minutes', 15);
        $code = 'MD-' . strtoupper(Str::random(4)) . '-' . strtoupper(Str::random(4));

        $this->update([
            'telegram_link_code' => $code,
            'telegram_link_code_expires_at' => now()->addMinutes($lifetime),
        ]);

        return $code;
    }

    /**
     * Unlink the user's Telegram profile
     */
    public function unlinkTelegram(): void
    {
        $this->update([
            'telegram_chat_id' => null,
            'telegram_username' => null,
            'telegram_linked_at' => null,
            'telegram_link_code' => null,
            'telegram_link_code_expires_at' => null,
        ]);
    }

    /**
     * Map Laravel authentication password to password_hash database column
     */
    public function getAuthPassword(): string
    {
        return $this->password_hash ?? '';
    }

    public function getAuthPasswordName(): string
    {
        return 'password_hash';
    }

    /**
     * Compatibility mutator so $user->password = '...' hashes and sets password_hash
     */
    public function setPasswordAttribute($value): void
    {
        $this->attributes['password_hash'] = bcrypt($value);
    }

    public function getFullNameAttribute(): ?string
    {
        return $this->attributes['full_name'] ?? null;
    }
}
