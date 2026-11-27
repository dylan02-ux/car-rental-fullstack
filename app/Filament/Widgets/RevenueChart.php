<?php

namespace App\Filament\Widgets;

use App\Enums\BookingStatus;
use App\Models\Booking;
use Filament\Widgets\ChartWidget;
use Illuminate\Support\Carbon;

class RevenueChart extends ChartWidget
{
    protected static ?int $sort = 2;

    protected ?string $heading = 'Revenue';

    protected ?string $description = 'Paid bookings over the last 6 months';

    protected ?string $maxHeight = '280px';

    protected int|string|array $columnSpan = ['md' => 2, 'xl' => 2];

    protected function getData(): array
    {
        $months = collect(range(5, 0))->map(fn (int $i) => Carbon::now()->startOfMonth()->subMonthsNoOverflow($i));

        $totals = $months->map(fn (Carbon $month) => (float) Booking::where('status', BookingStatus::Confirmed)
            ->whereBetween('paid_at', [$month->copy()->startOfMonth(), $month->copy()->endOfMonth()])
            ->sum('total_price'));

        return [
            'datasets' => [[
                'label' => 'Revenue ($)',
                'data' => $totals->all(),
                'backgroundColor' => 'rgba(99, 102, 241, 0.15)',
                'borderColor' => 'rgb(99, 102, 241)',
                'fill' => true,
                'tension' => 0.35,
            ]],
            'labels' => $months->map(fn (Carbon $m) => $m->format('M'))->all(),
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }
}
