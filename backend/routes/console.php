<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Scan and dispatch due task reminders every minute
Schedule::command('reminders:send')->everyMinute()->withoutOverlapping();

// 07:00 AM Daily Morning Briefing
Schedule::command('telegram:morning-briefing')
    ->dailyAt('07:00')
    ->timezone('Asia/Phnom_Penh')
    ->withoutOverlapping();

// 20:30 PM Evening Streak Saver Alert
Schedule::command('telegram:evening-streak-saver')
    ->dailyAt('20:30')
    ->timezone('Asia/Phnom_Penh')
    ->withoutOverlapping();
