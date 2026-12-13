<?php

namespace Tests\Feature;

use App\Models\Goal;
use App\Models\Habit;
use App\Models\HabitCompletion;
use App\Models\Task;
use App\Models\TelegramConversation;
use App\Models\User;
use App\Services\Telegram\TelegramBotService;
use App\Services\Telegram\TelegramClient;
use Carbon\Carbon;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class TelegramUniversalBotTest extends TestCase
{
    protected User $user;
    protected string $chatId = '999888777';
    protected TelegramBotService $botService;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'telegram.bot_token' => '9131982651:AAFt01oTqhAqG6PDRK67Gg4xu8Mz7C1SiZk',
            'telegram.bot_username' => 'mengtheth_myday_bot',
        ]);

        Http::fake([
            'https://api.telegram.org/*' => Http::response(['ok' => true, 'result' => ['message_id' => 12345]], 200),
        ]);

        $this->user = User::firstOrCreate(
            ['username' => 'mengtheth'],
            [
                'email' => 'mengtheth@example.com',
                'password_hash' => bcrypt('password123'),
                'full_name' => 'Meng Theth',
                'role' => 'ROLE_USER',
                'timezone' => 'Asia/Phnom_Penh',
                'enabled' => true,
            ]
        );

        User::where('telegram_chat_id', $this->chatId)
            ->where('id', '!=', $this->user->id)
            ->update(['telegram_chat_id' => null]);

        $this->user->update([
            'telegram_chat_id' => $this->chatId,
            'telegram_username' => 'Theth_meng',
            'telegram_linked_at' => now(),
        ]);

        $this->botService = app(TelegramBotService::class);
    }

    protected function tearDown(): void
    {
        // Clean up test tasks and habits
        Task::where('user_id', $this->user->id)->where('title', 'like', 'TEST_%')->delete();
        Habit::where('user_id', $this->user->id)->where('name', 'like', 'TEST_%')->delete();
        Goal::where('user_id', $this->user->id)->where('title', 'like', 'TEST_%')->delete();
        TelegramConversation::where('chat_id', $this->chatId)->delete();
        parent::tearDown();
    }

    /**
     * Test 1: Quick Add Syntax (/add ... due:... prio:... #tag)
     */
    public function test_quick_add_command(): void
    {
        $update = [
            'update_id' => 10001,
            'message' => [
                'message_id' => 501,
                'chat' => ['id' => $this->chatId],
                'from' => ['id' => $this->chatId, 'username' => 'Theth_meng'],
                'text' => '/add TEST_Quick Review PR due:tomorrow prio:high #Coding',
            ],
        ];

        $res = $this->botService->handleUpdate($update);

        $this->assertEquals('quick_add_success', $res['status']);

        $task = Task::where('user_id', $this->user->id)
            ->where('title', 'TEST_Quick Review PR')
            ->first();

        $this->assertNotNull($task);
        $this->assertEquals('HIGH', $task->priority);
        $this->assertEquals('Coding', $task->category);
        $this->assertEquals('TODO', $task->status);
        $this->assertEquals(Carbon::tomorrow()->toDateString(), $task->due_date->format('Y-m-d'));
    }

    /**
     * Test 2: Natural Language Freeform Smart Input
     */
    public function test_natural_language_smart_input(): void
    {
        $update = [
            'update_id' => 10002,
            'message' => [
                'message_id' => 502,
                'chat' => ['id' => $this->chatId],
                'from' => ['id' => $this->chatId, 'username' => 'Theth_meng'],
                'text' => 'TEST_Submit lab report by Friday 5 PM prio:urgent #Study',
            ],
        ];

        $res = $this->botService->handleUpdate($update);

        $this->assertEquals('nlp_task_created', $res['status']);

        $task = Task::where('user_id', $this->user->id)
            ->where('title', 'TEST_Submit lab report')
            ->first();

        $this->assertNotNull($task);
        $this->assertEquals('URGENT', $task->priority);
        $this->assertEquals('Study', $task->category);
        $this->assertStringStartsWith('17:00', (string)$task->due_time);
    }

    /**
     * Test 3: Habit 1-Tap Toggle and Undo via Callback Query
     */
    public function test_habit_one_tap_toggle_and_undo(): void
    {
        $habit = Habit::create([
            'user_id' => $this->user->id,
            'name' => 'TEST_Evening Reading',
            'category' => 'Personal',
            'frequency' => 'DAILY',
            'target' => 'Daily',
            'is_active' => true,
        ]);

        $today = Carbon::today()->toDateString();
        $this->assertFalse($habit->isCompletedOn($today));

        // 1. Toggle Check-In via Callback Query
        $callbackUpdate = [
            'update_id' => 10003,
            'callback_query' => [
                'id' => 'cb_query_1',
                'from' => ['id' => $this->chatId],
                'message' => [
                    'message_id' => 503,
                    'chat' => ['id' => $this->chatId],
                ],
                'data' => "habit:toggle:{$habit->id}",
            ],
        ];

        $res = $this->botService->handleUpdate($callbackUpdate);
        $this->assertEquals('callback_handled', $res['status']);
        $this->assertTrue($habit->isCompletedOn($today));

        // 2. Undo Check-In (Reversible idempotent action)
        $undoUpdate = [
            'update_id' => 10004,
            'callback_query' => [
                'id' => 'cb_query_2',
                'from' => ['id' => $this->chatId],
                'message' => [
                    'message_id' => 503,
                    'chat' => ['id' => $this->chatId],
                ],
                'data' => "habit:toggle:{$habit->id}",
            ],
        ];

        $resUndo = $this->botService->handleUpdate($undoUpdate);
        $this->assertEquals('callback_handled', $resUndo['status']);
        $this->assertFalse($habit->isCompletedOn($today));
    }

    /**
     * Test 4: Goal Progress & Milestone Celebration (100% completion)
     */
    public function test_goal_milestone_celebration(): void
    {
        $goal = Goal::create([
            'user_id' => $this->user->id,
            'title' => 'TEST_Master Cloud Architecture',
            'category' => 'Study',
            'target_date' => now()->addMonth()->toDateString(),
            'status' => 'IN_PROGRESS',
        ]);

        $task = Task::create([
            'user_id' => $this->user->id,
            'title' => 'TEST_Deploy Distributed Cluster',
            'category' => 'Study',
            'status' => 'IN_PROGRESS',
            'goal_id' => $goal->id,
        ]);

        $this->assertEquals(0, $goal->progressPercentage());

        // Update task to COMPLETED via callback
        $callbackUpdate = [
            'update_id' => 10005,
            'callback_query' => [
                'id' => 'cb_query_3',
                'from' => ['id' => $this->chatId],
                'message' => [
                    'message_id' => 505,
                    'chat' => ['id' => $this->chatId],
                ],
                'data' => "task:status:{$task->id}:COMPLETED",
            ],
        ];

        $res = $this->botService->handleUpdate($callbackUpdate);
        $this->assertEquals('callback_handled', $res['status']);

        $task->refresh();
        $this->assertEquals('COMPLETED', $task->status);
        $this->assertEquals(100, $goal->progressPercentage());
    }

    /**
     * Test 5: Conversational Task Creation Wizard State Machine
     */
    public function test_task_creation_wizard(): void
    {
        // 1. Start wizard
        $update1 = [
            'update_id' => 10006,
            'message' => [
                'message_id' => 506,
                'chat' => ['id' => $this->chatId],
                'from' => ['id' => $this->chatId],
                'text' => '/newtask',
            ],
        ];

        $res1 = $this->botService->handleUpdate($update1);
        $this->assertEquals('wizard_started', $res1['status']);

        $conv = TelegramConversation::where('chat_id', $this->chatId)->first();
        $this->assertEquals('WIZ_TASK_TITLE', $conv->state);

        // 2. Submit title
        $update2 = [
            'update_id' => 10007,
            'message' => [
                'message_id' => 507,
                'chat' => ['id' => $this->chatId],
                'from' => ['id' => $this->chatId],
                'text' => 'TEST_Wizard Created Task',
            ],
        ];

        $res2 = $this->botService->handleUpdate($update2);
        $this->assertEquals('wizard_advanced', $res2['status']);

        $conv->refresh();
        $this->assertEquals('WIZ_TASK_PRIO', $conv->state);
        $this->assertEquals('TEST_Wizard Created Task', $conv->payload['title']);

        // 3. Choose Priority
        $cbPrio = [
            'update_id' => 10008,
            'callback_query' => [
                'id' => 'cb_query_4',
                'from' => ['id' => $this->chatId],
                'message' => ['message_id' => 507, 'chat' => ['id' => $this->chatId]],
                'data' => 'wiz:prio:HIGH',
            ],
        ];
        $this->botService->handleUpdate($cbPrio);
        $conv->refresh();
        $this->assertEquals('WIZ_TASK_DUE', $conv->state);

        // 4. Choose Due Date
        $cbDue = [
            'update_id' => 10009,
            'callback_query' => [
                'id' => 'cb_query_5',
                'from' => ['id' => $this->chatId],
                'message' => ['message_id' => 507, 'chat' => ['id' => $this->chatId]],
                'data' => 'wiz:due:today',
            ],
        ];
        $this->botService->handleUpdate($cbDue);
        $conv->refresh();
        $this->assertEquals('WIZ_TASK_CAT', $conv->state);

        // 5. Choose Category (Final step - creates task)
        $cbCat = [
            'update_id' => 10010,
            'callback_query' => [
                'id' => 'cb_query_6',
                'from' => ['id' => $this->chatId],
                'message' => ['message_id' => 507, 'chat' => ['id' => $this->chatId]],
                'data' => 'wiz:cat:Coding',
            ],
        ];
        $this->botService->handleUpdate($cbCat);

        $conv->refresh();
        $this->assertEquals('IDLE', $conv->state);

        $createdTask = Task::where('user_id', $this->user->id)
            ->where('title', 'TEST_Wizard Created Task')
            ->first();

        $this->assertNotNull($createdTask);
        $this->assertEquals('HIGH', $createdTask->priority);
        $this->assertEquals('Coding', $createdTask->category);
    }

    /**
     * Test 6: Telegram Mini App (TWA) InitData Cryptographic Validation
     */
    public function test_telegram_mini_app_auth_endpoint(): void
    {
        $botToken = config('telegram.bot_token');
        $authDate = time();
        $userJson = json_encode([
            'id' => (int) $this->chatId,
            'first_name' => 'Meng',
            'username' => 'Theth_meng',
        ]);

        $params = [
            'auth_date' => (string) $authDate,
            'query_id' => 'AAFt01oTqhAqG6PDRK67Gg4xu8Mz7C1SiZk',
            'user' => $userJson,
        ];

        ksort($params);
        $checkParts = [];
        foreach ($params as $k => $v) {
            $checkParts[] = "{$k}={$v}";
        }
        $checkString = implode("\n", $checkParts);

        $secretKey = hash_hmac('sha256', $botToken, 'WebAppData', true);
        $validHash = hash_hmac('sha256', $checkString, $secretKey);

        $initData = "auth_date={$authDate}&query_id=AAFt01oTqhAqG6PDRK67Gg4xu8Mz7C1SiZk&user=" . urlencode($userJson) . "&hash={$validHash}";

        $response = $this->postJson('/api/v1/auth/telegram-mini-app', [
            'initData' => $initData,
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.username', 'mengtheth')
            ->assertJsonStructure([
                'data' => [
                    'token',
                    'accessToken',
                    'user' => ['id', 'username', 'email'],
                ],
            ]);
    }
}
