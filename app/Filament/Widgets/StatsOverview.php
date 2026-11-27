<?php

namespace App\Filament\Widgets;

use App\Enums\BookingStatus;
use App\Models\Booking;
use App\Models\Car;
use App\Models\User;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;
use Illuminate\Support\Carbon;

class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected ?string $pollingInterval = null;

    protected function getStats(): array
    {
        $paid = Booking::where('status', BookingStatus::Confirmed);

        $thisMonth = (clone $paid)->whereBetween('paid_at', [now()->startOfMonth(), now()])->sum('total_price');
        $lastMonth = (clone $paid)->whereBetween('paid_at', [now()->subMonthNoOverflow()->startOfMonth(), now()->subMonthNoOverflow()->endOfMonth()])->sum('total_price');

        $trend = collect(range(13, 0))->map(fn (int $daysAgo) => (float) (clone $paid)
            ->whereDate('paid_at', Carbon::today()->subDays($daysAgo))
            ->sum('total_price'))->all();

        $onTheRoad = (clone $paid)->whereDate('start_date', '<=', today())->whereDate('end_date', '>=', today())->count();
        $upcoming = (clone $paid)->whereDate('start_date', '>', today())->count();

        $activeCars = Car::active()->count();
        $totalCars = Car::count();

        $change = $lastMonth > 0 ? round((($thisMonth - $lastMonth) / $lastMonth) * 100) : null;

        return [
            Stat::make('Revenue this month', '$'.number_format($thisMonth, 2))
                ->description($change === null ? 'Paid bookings since the 1st' : ($change >= 0 ? "{$change}% up on last month" : abs($change).'% down on last month'))
                ->descriptionIcon($change !== null && $change < 0 ? 'heroicon-m-arrow-trending-down' : 'heroicon-m-arrow-trending-up')
                ->color($change !== null && $change < 0 ? 'danger' : 'success')
                ->chart($trend),
            Stat::make('On the road today', $onTheRoad)
                ->description("{$upcoming} upcoming ".str('booking')->plural($upcoming))
                ->descriptionIcon('heroicon-m-calendar-days')
                ->color('primary'),
            Stat::make('Fleet available', "{$activeCars} / {$totalCars}")
                ->description(($totalCars - $activeCars).' unavailable')
                ->descriptionIcon('heroicon-m-truck')
                ->color('gray'),
            Stat::make('Customers', User::where('is_admin', false)->count())
                ->description(User::where('is_admin', false)->where('created_at', '>=', now()->subDays(30))->count().' joined in the last 30 days')
                ->descriptionIcon('heroicon-m-user-plus')
                ->color('info'),
        ];
    }
}
