<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\GoalController;
use App\Http\Controllers\Api\HabitController;
use App\Http\Controllers\Api\TaskController;
use App\Http\Controllers\Api\TelegramController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| MyDay API Routes (v1)
|--------------------------------------------------------------------------
| Exactly matches the REST contract utilized by the React Web Frontend
| and Flutter Cross-Platform Mobile Client.
|--------------------------------------------------------------------------
*/

Route::prefix('v1')->group(function () {

    // --- Health Check ---
    Route::get('/health', fn() => response()->json(['status' => 'UP', 'app' => 'MyDay Laravel API']));

    // --- Authentication ---
    Route::post('/auth/register', [AuthController::class, 'register']);
    Route::post('/auth/login', [AuthController::class, 'login']);
    Route::post('/auth/telegram-mini-app', [AuthController::class, 'telegramMiniAppLogin']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/auth/me', [AuthController::class, 'me']);
    });

    // --- Tasks Management ---
    Route::get('/tasks', [TaskController::class, 'index']);
    Route::get('/tasks/paged', [TaskController::class, 'paged']);
    Route::get('/tasks/{id}', [TaskController::class, 'show']);
    Route::post('/tasks', [TaskController::class, 'store']);
    Route::put('/tasks/{id}', [TaskController::class, 'update']);
    Route::patch('/tasks/{id}/status', [TaskController::class, 'updateStatus']);
    Route::delete('/tasks/{id}', [TaskController::class, 'destroy']);

    // --- Categories ---
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::post('/categories', [CategoryController::class, 'store']);
    Route::delete('/categories/{id}', [CategoryController::class, 'destroy']);

    // --- Goals Management ---
    Route::get('/goals', [GoalController::class, 'index']);
    Route::get('/goals/{id}', [GoalController::class, 'show']);
    Route::post('/goals', [GoalController::class, 'store']);
    Route::put('/goals/{id}', [GoalController::class, 'update']);
    Route::patch('/goals/{id}/status', [GoalController::class, 'updateStatus']);
    Route::get('/goals/{id}/tasks', [GoalController::class, 'getTasks']);
    Route::delete('/goals/{id}', [GoalController::class, 'destroy']);

    // --- Habits Tracking ---
    Route::get('/habits', [HabitController::class, 'index']);
    Route::get('/habits/{id}', [HabitController::class, 'show']);
    Route::post('/habits', [HabitController::class, 'store']);
    Route::put('/habits/{id}', [HabitController::class, 'update']);
    Route::delete('/habits/{id}', [HabitController::class, 'destroy']);
    Route::post('/habits/{id}/completions', [HabitController::class, 'complete']);
    Route::delete('/habits/{id}/completions/{date}', [HabitController::class, 'undo']);

    // --- Dashboard Summary ---
    Route::get('/dashboard/summary', [DashboardController::class, 'summary']);

    // --- Telegram Bot Reminders & Linking ---
    Route::post('/telegram/webhook', [TelegramController::class, 'webhook']);
    Route::get('/telegram/status', [TelegramController::class, 'status']);
    Route::post('/telegram/generate-link-code', [TelegramController::class, 'generateLinkCode']);
    Route::post('/telegram/verify-code', [TelegramController::class, 'verifyCode']);
    Route::post('/telegram/test', [TelegramController::class, 'test']);
    Route::post('/telegram/unlink', [TelegramController::class, 'unlink']);
});
