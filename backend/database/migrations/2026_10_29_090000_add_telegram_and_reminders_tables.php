<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 1. Add Telegram fields to users table
        Schema::table('users', function (Blueprint $table) {
            if (!Schema::hasColumn('users', 'telegram_chat_id')) {
                $table->string('telegram_chat_id', 100)->nullable()->index();
            }
            if (!Schema::hasColumn('users', 'telegram_username')) {
                $table->string('telegram_username', 100)->nullable();
            }
            if (!Schema::hasColumn('users', 'telegram_linked_at')) {
                $table->timestamp('telegram_linked_at')->nullable();
            }
            if (!Schema::hasColumn('users', 'telegram_link_code')) {
                $table->string('telegram_link_code', 64)->nullable()->index();
            }
            if (!Schema::hasColumn('users', 'telegram_link_code_expires_at')) {
                $table->timestamp('telegram_link_code_expires_at')->nullable();
            }
        });

        // 2. Add Reminder configuration columns to tasks table
        Schema::table('tasks', function (Blueprint $table) {
            if (!Schema::hasColumn('tasks', 'reminder_enabled')) {
                $table->boolean('reminder_enabled')->default(false)->index();
            }
            if (!Schema::hasColumn('tasks', 'reminder_time')) {
                $table->timestamp('reminder_time')->nullable()->index();
            }
            if (!Schema::hasColumn('tasks', 'reminder_preset')) {
                $table->string('reminder_preset', 50)->nullable()->default('AT_DEADLINE');
            }
        });

        // 3. Create task_reminders table for scheduled delivery & audit trail
        if (!Schema::hasTable('task_reminders')) {
            Schema::create('task_reminders', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $table->foreignId('task_id')->constrained('tasks')->cascadeOnDelete();
                $table->timestamp('remind_at')->index();
                $table->string('status', 30)->default('PENDING')->index(); // PENDING, SENT, FAILED, CANCELLED
                $table->integer('attempts')->default(0);
                $table->timestamp('last_attempt_at')->nullable();
                $table->timestamp('sent_at')->nullable();
                $table->text('error_message')->nullable();
                $table->string('telegram_message_id', 100)->nullable();
                $table->timestamps();

                $table->index(['status', 'remind_at']);
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('task_reminders');

        Schema::table('tasks', function (Blueprint $table) {
            if (Schema::hasColumn('tasks', 'reminder_preset')) {
                $table->dropColumn('reminder_preset');
            }
            if (Schema::hasColumn('tasks', 'reminder_time')) {
                $table->dropColumn('reminder_time');
            }
            if (Schema::hasColumn('tasks', 'reminder_enabled')) {
                $table->dropColumn('reminder_enabled');
            }
        });

        Schema::table('users', function (Blueprint $table) {
            if (Schema::hasColumn('users', 'telegram_link_code_expires_at')) {
                $table->dropColumn('telegram_link_code_expires_at');
            }
            if (Schema::hasColumn('users', 'telegram_link_code')) {
                $table->dropColumn('telegram_link_code');
            }
            if (Schema::hasColumn('users', 'telegram_linked_at')) {
                $table->dropColumn('telegram_linked_at');
            }
            if (Schema::hasColumn('users', 'telegram_username')) {
                $table->dropColumn('telegram_username');
            }
            if (Schema::hasColumn('users', 'telegram_chat_id')) {
                $table->dropColumn('telegram_chat_id');
            }
        });
    }
};
