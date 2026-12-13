<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\Habit;
use App\Models\HabitCompletion;
use App\Models\Task;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;

class DashboardController extends Controller
{
    /**
     * Get aggregated productivity metrics and statistics
     */
    public function summary(): JsonResponse
    {
        $today = Carbon::today()->format('Y-m-d');

        $totalTasks = Task::count();
        $completedTasks = Task::where('status', 'COMPLETED')->count();
        $pendingTasks = Task::whereIn('status', ['TODO', 'IN_PROGRESS'])->count();
        $overdueTasks = Task::whereIn('status', ['TODO', 'IN_PROGRESS'])
            ->whereNotNull('due_date')
            ->where('due_date', '<', $today)
            ->count();

        $completionPercentage = $totalTasks > 0
            ? (int) round(($completedTasks / $totalTasks) * 100)
            : 0;

        $activeHabitsCount = Habit::where('is_active', true)->count();
        $habitsCompletedTodayCount = HabitCompletion::where('completion_date', $today)
            ->whereHas('habit', function ($q) {
                $q->where('is_active', true);
            })
            ->distinct('habit_id')
            ->count('habit_id');

        $habitCompletionRate = $activeHabitsCount > 0
            ? (int) round(($habitsCompletedTodayCount / $activeHabitsCount) * 100)
            : 0;

        $stats = [
            'totalTasks' => $totalTasks,
            'completedTasks' => $completedTasks,
            'pendingTasks' => $pendingTasks,
            'overdueTasks' => $overdueTasks,
            'completionPercentage' => $completionPercentage,
            'activeHabitsCount' => $activeHabitsCount,
            'habitsCompletedTodayCount' => $habitsCompletedTodayCount,
            'habitCompletionRate' => $habitCompletionRate,
        ];

        return ApiResponse::ok('Dashboard summary retrieved successfully', $stats);
    }
}
