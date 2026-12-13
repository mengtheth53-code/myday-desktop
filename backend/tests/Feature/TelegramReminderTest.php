<?php

namespace Tests\Feature;

use App\Jobs\SendTelegramReminderJob;
use App\Models\Task;
use App\Models\TaskReminder;
use App\Models\User;
use App\Services\TelegramService;
use Carbon\Carbon;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

class TelegramReminderTest extends TestCase
{
    protected User $user;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'telegram.bot_token' => '123456:TEST_BOT_TOKEN_FOR_UNIT_TESTS',
            'telegram.bot_username' => 'MyDayTestBot',
        ]);

        $this->user = User::firstOrCreate(
            ['username' => 'test_reminder_user'],
            [
                'email' => 'reminder_test@example.com',
                'password_hash' => bcrypt('password123'),
                'full_name' => 'Reminder Test User',
                'role' => 'ROLE_USER',
                'timezone' => 'Asia/Phnom_Penh',
                'enabled' => true,
            ]
        );
    }

    protected function tearDown(): void
    {
        TaskReminder::where('user_id', $this->user->id)->delete();
        Task::where('user_id', $this->user->id)->delete();
        $this->user->unlinkTelegram();
        parent::tearDown();
    }

    public function test_telegram_status_endpoint(): void
    {
        $response = $this->actingAs($this->user)->getJson('/api/v1/telegram/status');

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.configured', true)
            ->assertJsonPath('data.botUsername', 'MyDayTestBot')
            ->assertJsonPath('data.isLinked', false);
    }

    public function test_generate_linking_code(): void
    {
        $response = $this->actingAs($this->user)->postJson('/api/v1/telegram/generate-link-code');

        $response->assertStatus(200)
            ->assertJsonPath('success', true);

        $code = $response->json('data.code');
        $this->assertNotEmpty($code);
        $this->assertStringStartsWith('MD-', $code);
        $this->assertStringContainsString('MyDayTestBot', $response->json('data.deepLink'));

        $this->user->refresh();
        $this->assertEquals($code, $this->user->telegram_link_code);
        $this->assertNotNull($this->user->telegram_link_code_expires_at);
        $this->assertTrue($this->user->telegram_link_code_expires_at->isFuture());
    }

    public function test_verify_code_and_link_user(): void
    {
        Http::fake([
            'https://api.telegram.org/bot*' => Http::response(['ok' => true, 'result' => ['message_id' => 101]], 200),
        ]);

        $code = $this->user->generateTelegramLinkCode();

        $response = $this->actingAs($this->user)->postJson('/api/v1/telegram/verify-code', [
            'code' => $code,
            'chatId' => '987654321',
            'telegramUsername' => 'testuser_tg',
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.isLinked', true);

        $this->user->refresh();
        $this->assertTrue($this->user->isTelegramLinked());
        $this->assertEquals('987654321', $this->user->telegram_chat_id);
        $this->assertEquals('testuser_tg', $this->user->telegram_username);
        $this->assertNull($this->user->telegram_link_code); // Single-use: code cleared
    }

    public function test_cannot_link_with_invalid_or_expired_code(): void
    {
        // 1. Invalid code
        $res1 = $this->actingAs($this->user)->postJson('/api/v1/telegram/verify-code', [
            'code' => 'INVALID-CODE',
            'chatId' => '111222',
        ]);
        $res1->assertStatus(422);

        // 2. Expired code
        $this->user->update([
            'telegram_link_code' => 'EXPIRED-CODE',
            'telegram_link_code_expires_at' => now()->subMinutes(5),
        ]);

        $res2 = $this->actingAs($this->user)->postJson('/api/v1/telegram/verify-code', [
            'code' => 'EXPIRED-CODE',
            'chatId' => '111222',
        ]);
        $res2->assertStatus(422);
    }

    public function test_unlink_telegram_account(): void
    {
        $this->user->update([
            'telegram_chat_id' => '1234567',
            'telegram_username' => 'unlinked_user',
            'telegram_linked_at' => now(),
        ]);
        $this->assertTrue($this->user->isTelegramLinked());

        $response = $this->actingAs($this->user)->postJson('/api/v1/telegram/unlink');

        $response->assertStatus(200)
            ->assertJsonPath('data.isLinked', false);

        $this->user->refresh();
        $this->assertFalse($this->user->isTelegramLinked());
        $this->assertNull($this->user->telegram_chat_id);
    }

    public function test_send_test_notification(): void
    {
        Http::fake([
            'https://api.telegram.org/bot*' => Http::response([
                'ok' => true,
                'result' => ['message_id' => 999],
            ], 200),
        ]);

        $this->user->update([
            'telegram_chat_id' => '555666777',
            'telegram_linked_at' => now(),
        ]);

        $response = $this->actingAs($this->user)->postJson('/api/v1/telegram/test');

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.messageId', 999);

        Http::assertSent(function ($request) {
            return str_contains($request->url(), 'sendMessage')
                && $request['chat_id'] === '555666777'
                && str_contains($request['text'], 'MyDay');
        });
    }

    public function test_create_task_with_reminder_schedules_pending_record(): void
    {
        $this->user->update([
            'telegram_chat_id' => '555666777',
            'telegram_linked_at' => now(),
        ]);

        $dueTomorrow = Carbon::tomorrow()->format('Y-m-d');

        $response = $this->actingAs($this->user)->postJson('/api/v1/tasks', [
            'title' => 'Test Task with Telegram Alert',
            'priority' => 'HIGH',
            'dueDate' => $dueTomorrow,
            'dueTime' => '14:00',
            'reminderEnabled' => true,
            'reminderPreset' => '30_MIN_BEFORE',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.reminderEnabled', true);

        $taskId = $response->json('data.id');

        $reminder = TaskReminder::where('task_id', $taskId)->first();
        $this->assertNotNull($reminder);
        $this->assertEquals('PENDING', $reminder->status);
        $this->assertEquals($this->user->id, $reminder->user_id);

        // Due time is 14:00, 30 mins before should be 13:30
        $this->assertEquals('13:30', $reminder->remind_at->format('H:i'));
    }

    public function test_reminders_send_command_dispatches_due_reminders(): void
    {
        Queue::fake();

        $this->user->update([
            'telegram_chat_id' => '555666777',
            'telegram_linked_at' => now(),
        ]);

        $task = Task::create([
            'title' => 'Due Task for Scheduler Test',
            'status' => 'TODO',
            'priority' => 'HIGH',
            'due_date' => Carbon::today(),
            'reminder_enabled' => true,
            'user_id' => $this->user->id,
        ]);

        $dueReminder = TaskReminder::create([
            'user_id' => $this->user->id,
            'task_id' => $task->id,
            'remind_at' => now()->subMinutes(2), // Overdue reminder
            'status' => 'PENDING',
        ]);

        $futureReminder = TaskReminder::create([
            'user_id' => $this->user->id,
            'task_id' => $task->id,
            'remind_at' => now()->addHours(2), // Future reminder
            'status' => 'PENDING',
        ]);

        $this->artisan('reminders:send')->assertSuccessful();

        // Due reminder must be dispatched, future reminder must NOT be dispatched
        Queue::assertPushed(SendTelegramReminderJob::class, function ($job) use ($dueReminder) {
            return $job->reminder->id === $dueReminder->id;
        });

        Queue::assertNotPushed(SendTelegramReminderJob::class, function ($job) use ($futureReminder) {
            return $job->reminder->id === $futureReminder->id;
        });
    }

    public function test_completed_task_cancels_pending_reminder(): void
    {
        $this->user->update([
            'telegram_chat_id' => '555666777',
            'telegram_linked_at' => now(),
        ]);

        $task = Task::create([
            'title' => 'Task to Complete',
            'status' => 'TODO',
            'priority' => 'HIGH',
            'reminder_enabled' => true,
            'reminder_time' => now()->addMinutes(10),
            'user_id' => $this->user->id,
        ]);

        $reminder = TaskReminder::create([
            'user_id' => $this->user->id,
            'task_id' => $task->id,
            'remind_at' => now()->addMinutes(10),
            'status' => 'PENDING',
        ]);

        // Complete the task via status endpoint
        $this->actingAs($this->user)->patchJson("/api/v1/tasks/{$task->id}/status", [
            'status' => 'COMPLETED',
        ])->assertStatus(200);

        $reminder->refresh();
        $this->assertEquals('CANCELLED', $reminder->status);
    }

    public function test_service_send_task_reminder_formats_message(): void
    {
        Http::fake([
            'https://api.telegram.org/bot*' => Http::response([
                'ok' => true,
                'result' => ['message_id' => 777],
            ], 200),
        ]);

        $this->user->update([
            'telegram_chat_id' => '123999444',
            'telegram_linked_at' => now(),
        ]);

        $task = Task::create([
            'title' => 'Study Spring Boot & Laravel',
            'status' => 'TODO',
            'priority' => 'HIGH',
            'due_date' => Carbon::today(),
            'due_time' => '19:00',
            'reminder_enabled' => true,
            'user_id' => $this->user->id,
        ]);

        $reminder = TaskReminder::create([
            'user_id' => $this->user->id,
            'task_id' => $task->id,
            'remind_at' => now(),
            'status' => 'PENDING',
        ]);

        $service = app(TelegramService::class);
        $success = $service->sendTaskReminder($reminder);

        $this->assertTrue($success);

        $reminder->refresh();
        $this->assertEquals('SENT', $reminder->status);
        $this->assertEquals('777', $reminder->telegram_message_id);
        $this->assertEquals(1, $reminder->attempts);

        Http::assertSent(function ($request) {
            $text = $request['text'];
            return str_contains($text, '⏰ <b>MyDay Task Reminder</b>')
                && str_contains($text, 'Study Spring Boot & Laravel')
                && str_contains($text, 'High')
                && str_contains($text, 'Time to work on your task!');
        });
    }
}
