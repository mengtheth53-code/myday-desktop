<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Responses\ApiResponse;
use App\Models\User;
use App\Services\Telegram\TelegramInitDataService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class AuthController extends Controller
{
    /**
     * Register a new user account
     */
    public function register(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'username' => 'required|string|min:3|max:50|unique:users,username',
            'email' => 'required|email|max:100|unique:users,email',
            'password' => 'required|string|min:6|max:100',
            'fullName' => 'nullable|string|max:100',
            'timezone' => 'nullable|string|max:50',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        $user = User::create([
            'username' => $request->username,
            'email' => $request->email,
            'password_hash' => Hash::make($request->password),
            'full_name' => $request->fullName ?? $request->full_name,
            'timezone' => $request->timezone ?? 'Asia/Phnom_Penh',
            'role' => 'ROLE_USER',
            'enabled' => true,
        ]);

        $token = $user->createToken('auth_token')->plainTextToken;

        return ApiResponse::ok('User registered successfully', [
            'token' => $token,
            'accessToken' => $token,
            'tokenType' => 'Bearer',
            'expiresIn' => 86400000,
            'user' => [
                'id' => $user->id,
                'username' => $user->username,
                'email' => $user->email,
                'fullName' => $user->full_name,
                'role' => $user->role,
                'timezone' => $user->timezone,
            ],
        ], 201);
    }

    /**
     * Authenticate user credentials and return bearer token
     */
    public function login(Request $request): JsonResponse
    {
        $loginId = $request->input('username') ?? $request->input('usernameOrEmail');
        if ($loginId) {
            $request->merge(['username' => $loginId]);
        }

        $validator = Validator::make($request->all(), [
            'username' => 'required|string',
            'password' => 'required|string',
        ]);

        if ($validator->fails()) {
            return ApiResponse::error('Validation failed', $validator->errors(), 400);
        }

        // Support login by either username or email
        $user = User::where('username', $loginId)
            ->orWhere('email', $loginId)
            ->first();

        if (! $user || ! Hash::check($request->password, $user->password_hash)) {
            return ApiResponse::error('Invalid username or password', null, 401);
        }

        $token = $user->createToken('auth_token')->plainTextToken;

        return ApiResponse::ok('Login successful', [
            'token' => $token,
            'accessToken' => $token,
            'tokenType' => 'Bearer',
            'expiresIn' => 86400000,
            'user' => [
                'id' => $user->id,
                'username' => $user->username,
                'email' => $user->email,
                'fullName' => $user->full_name,
                'role' => $user->role,
                'timezone' => $user->timezone,
            ],
        ]);
    }

    /**
     * Inspect active authenticated profile
     */
    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        return ApiResponse::ok('User profile retrieved', [
            'id' => $user->id,
            'username' => $user->username,
            'email' => $user->email,
            'fullName' => $user->full_name,
            'role' => $user->role,
            'timezone' => $user->timezone,
        ]);
    }

    /**
     * Authenticate Telegram Mini App (TWA) using initData cryptographic validation
     */
    public function telegramMiniAppLogin(Request $request, TelegramInitDataService $twaService): JsonResponse
    {
        $initData = $request->input('initData') ?? $request->input('init_data');
        if (empty($initData)) {
            return ApiResponse::error('Missing Telegram initData parameter', null, 400);
        }

        $result = $twaService->validateAndAuthenticate($initData);
        if (!$result) {
            return ApiResponse::error('Invalid or expired Telegram Web App authentication data', null, 401);
        }

        return ApiResponse::ok('Telegram Web App authentication successful', [
            'token' => $result['token'],
            'accessToken' => $result['token'],
            'tokenType' => 'Bearer',
            'expiresIn' => 86400000,
            'user' => $result['user'],
        ]);
    }
}
