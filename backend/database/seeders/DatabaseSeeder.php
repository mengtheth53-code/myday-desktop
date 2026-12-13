<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database with demo data.
     */
    public function run(): void
    {
        // 1. Demo User: mengtheth / password123
        $user = User::firstOrCreate(
            ['username' => 'mengtheth'],
            [
                'email' => 'mengtheth@example.com',
                'password_hash' => Hash::make('password123'),
                'full_name' => 'Meng Theth',
                'role' => 'ROLE_USER',
                'timezone' => 'Asia/Phnom_Penh',
                'enabled' => true,
            ]
        );

        // Ensure password is password123
        if (!Hash::check('password123', $user->password_hash)) {
            $user->password_hash = Hash::make('password123');
            $user->save();
        }

        // 2. Default Categories
        $categoriesData = [
            ['name' => 'Study', 'color' => 'bg-indigo-50 text-indigo-700 border-indigo-200'],
            ['name' => 'Work', 'color' => 'bg-sky-50 text-sky-700 border-sky-200'],
            ['name' => 'Health', 'color' => 'bg-emerald-50 text-emerald-700 border-emerald-200'],
            ['name' => 'Personal', 'color' => 'bg-amber-50 text-amber-700 border-amber-200'],
            ['name' => 'Coding', 'color' => 'bg-purple-50 text-purple-700 border-purple-200'],
        ];

        foreach ($categoriesData as $cat) {
            Category::firstOrCreate(
                ['name' => $cat['name']],
                [
                    'color' => $cat['color'],
                    'user_id' => $user->id,
                ]
            );
        }
    }
}
