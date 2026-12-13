<?php

namespace Tests\Feature;

use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class MyDayApiIntegrationTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        // Ensure demo user exists
        if (! User::where('username', 'mengtheth')->exists()) {
            User::create([
                'username' => 'mengtheth',
                'email' => 'mengtheth@example.com',
                'password' => Hash::make('password123'),
                'full_name' => 'Meng Theth',
                'timezone' => 'Asia/Phnom_Penh',
                'role' => 'ROLE_USER',
            ]);
        }
    }

    public function test_auth_login_with_demo_credentials()
    {
        $response = $this->postJson('/api/v1/auth/login', [
            'username' => 'mengtheth',
            'password' => 'password123',
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'token',
                    'tokenType',
                    'user' => ['id', 'username', 'email'],
                ],
            ]);
    }

    public function test_full_productivity_lifecycle_in_laravel()
    {
        // 1. Authenticate demo user and obtain bearer token
        $loginRes = $this->postJson('/api/v1/auth/login', [
            'username' => 'mengtheth',
            'password' => 'password123',
        ]);
        $token = $loginRes->json('data.token');
        $headers = ['Authorization' => 'Bearer '.$token];

        // 2. Access protected profile
        $meRes = $this->withHeaders($headers)->getJson('/api/v1/auth/me');
        $meRes->assertStatus(200)->assertJsonPath('data.username', 'mengtheth');

        // 3. Create a Category
        $catName = 'MobileDev_'.uniqid();
        $catRes = $this->postJson('/api/v1/categories', [
            'name' => $catName,
            'color' => 'bg-indigo-50 text-indigo-700 border-indigo-200',
        ]);
        $catRes->assertStatus(201)->assertJsonPath('data.name', $catName);
        $catId = $catRes->json('data.id');

        // 4. Create a Goal
        $goalRes = $this->postJson('/api/v1/goals', [
            'title' => 'Master Laravel & Flutter',
            'description' => 'Build complete MAD final project',
            'category' => $catName,
            'startDate' => Carbon::today()->format('Y-m-d'),
            'targetDate' => Carbon::today()->addDays(30)->format('Y-m-d'),
            'status' => 'IN_PROGRESS',
        ]);
        $goalRes->assertStatus(201);
        $goalId = $goalRes->json('data.id');
        $this->assertEquals(0, $goalRes->json('data.progressPercentage'));

        // 5. Create a Task linked to this Goal
        $taskRes = $this->postJson('/api/v1/tasks', [
            'title' => 'Implement Laravel REST Controllers',
            'description' => 'Auth, Tasks, Habits, Goals',
            'category' => $catName,
            'priority' => 'HIGH',
            'dueDate' => Carbon::today()->format('Y-m-d'),
            'goalId' => $goalId,
        ]);
        $taskRes->assertStatus(201);
        $taskId = $taskRes->json('data.id');
        $this->assertEquals($goalId, $taskRes->json('data.goalId'));

        // 6. Complete the Task and verify status
        $statusRes = $this->patchJson("/api/v1/tasks/{$taskId}/status", [
            'status' => 'COMPLETED',
        ]);
        $statusRes->assertStatus(200)->assertJsonPath('data.status', 'COMPLETED');

        // 7. Verify Goal progress automatically updated to 100%
        $goalCheckRes = $this->getJson("/api/v1/goals/{$goalId}");
        $goalCheckRes->assertStatus(200)
            ->assertJsonPath('data.totalTasks', 1)
            ->assertJsonPath('data.completedTasks', 1)
            ->assertJsonPath('data.progressPercentage', 100);

        // 8. Create a Habit
        $habitRes = $this->postJson('/api/v1/habits', [
            'name' => 'Daily Dart Practice '.uniqid(),
            'description' => 'Code Flutter widgets',
            'frequency' => 'DAILY',
            'target' => '45 mins',
            'active' => true,
        ]);
        $habitRes->assertStatus(201);
        $habitId = $habitRes->json('data.id');

        // 9. Mark Habit Completed for Today
        $completeRes = $this->postJson("/api/v1/habits/{$habitId}/completions");
        $completeRes->assertStatus(200)
            ->assertJsonPath('data.completedToday', true)
            ->assertJsonPath('data.currentStreak', 1);

        // 10. Undo Habit Completion
        $todayStr = Carbon::today()->format('Y-m-d');
        $undoRes = $this->deleteJson("/api/v1/habits/{$habitId}/completions/{$todayStr}");
        $undoRes->assertStatus(200)
            ->assertJsonPath('data.completedToday', false)
            ->assertJsonPath('data.currentStreak', 0);

        // 11. Verify Dashboard Summary
        $summaryRes = $this->getJson('/api/v1/dashboard/summary');
        $summaryRes->assertStatus(200)
            ->assertJsonStructure([
                'success',
                'data' => [
                    'totalTasks',
                    'completedTasks',
                    'pendingTasks',
                    'overdueTasks',
                    'completionPercentage',
                    'activeHabitsCount',
                    'habitsCompletedTodayCount',
                ],
            ]);

        // Clean up created entities
        $this->deleteJson("/api/v1/tasks/{$taskId}");
        $this->deleteJson("/api/v1/goals/{$goalId}");
        $this->deleteJson("/api/v1/habits/{$habitId}");
        $this->deleteJson("/api/v1/categories/{$catId}");
    }
}
