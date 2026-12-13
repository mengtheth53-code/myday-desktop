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
        // 1. Categories
        if (!Schema::hasTable('categories')) {
            Schema::create('categories', function (Blueprint $table) {
                $table->id();
                $table->string('name', 50)->unique();
                $table->string('color', 100)->default('bg-slate-50 text-slate-700 border-slate-200');
                $table->foreignId('user_id')->nullable()->constrained('users')->cascadeOnDelete();
                $table->timestamps();
            });
        }

        // 2. Goals
        if (!Schema::hasTable('goals')) {
            Schema::create('goals', function (Blueprint $table) {
                $table->id();
                $table->string('title', 255);
                $table->text('description')->nullable();
                $table->string('category', 100)->default('Personal');
                $table->date('start_date')->useCurrent();
                $table->date('target_date');
                $table->string('status', 50)->default('IN_PROGRESS');
                $table->string('target_metric', 255)->nullable();
                $table->foreignId('user_id')->nullable()->constrained('users')->cascadeOnDelete();
                $table->timestamps();
            });
        }

        // 3. Tasks
        if (!Schema::hasTable('tasks')) {
            Schema::create('tasks', function (Blueprint $table) {
                $table->id();
                $table->string('title', 255);
                $table->text('description')->nullable();
                $table->string('status', 30)->default('TODO');
                $table->string('priority', 20)->default('MEDIUM');
                $table->string('category', 50)->default('General');
                $table->date('due_date')->nullable();
                $table->string('due_time', 20)->nullable();
                $table->integer('estimated_minutes')->nullable();
                $table->string('goal_title', 255)->nullable();
                $table->timestamp('completed_at')->nullable();
                $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
                $table->foreignId('goal_id')->nullable()->constrained('goals')->nullOnDelete();
                $table->foreignId('user_id')->nullable()->constrained('users')->cascadeOnDelete();
                $table->timestamps();

                $table->index('status');
                $table->index('due_date');
                $table->index('priority');
            });
        }

        // 4. Habits
        if (!Schema::hasTable('habits')) {
            Schema::create('habits', function (Blueprint $table) {
                $table->id();
                $table->string('name', 100);
                $table->text('description')->nullable();
                $table->string('category', 50)->default('General');
                $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
                $table->string('frequency', 20)->default('DAILY');
                $table->string('target', 50)->default('1 time');
                $table->boolean('is_active')->default(true);
                $table->foreignId('user_id')->nullable()->constrained('users')->cascadeOnDelete();
                $table->timestamps();

                $table->index('is_active');
            });
        }

        // 5. Habit Completions
        if (!Schema::hasTable('habit_completions')) {
            Schema::create('habit_completions', function (Blueprint $table) {
                $table->id();
                $table->foreignId('habit_id')->constrained('habits')->cascadeOnDelete();
                $table->date('completion_date');
                $table->text('note')->nullable();
                $table->timestamps();

                $table->unique(['habit_id', 'completion_date']);
                $table->index('completion_date');
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('habit_completions');
        Schema::dropIfExists('habits');
        Schema::dropIfExists('tasks');
        Schema::dropIfExists('goals');
        Schema::dropIfExists('categories');
    }
};
