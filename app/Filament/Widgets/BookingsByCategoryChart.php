<?php

namespace App\Filament\Widgets;

use App\Enums\BookingStatus;
use App\Enums\CarCategory;
use App\Models\Booking;
use Filament\Widgets\ChartWidget;

class BookingsByCategoryChart extends ChartWidget
{
    protected static ?int $sort = 3;

    protected ?string $heading = 'Bookings by category';

    protected ?string $maxHeight = '280px';

    protected function getData(): array
    {
        $counts = Booking::query()
            ->where('bookings.status', BookingStatus::Confirmed)
            ->join('cars', 'cars.id', '=', 'bookings.car_id')
            ->selectRaw('cars.category as category, count(*) as total')
            ->groupBy('cars.category')
            ->pluck('total', 'category');

        $categories = CarCategory::cases();

        return [
            'datasets' => [[
                'data' => array_map(fn (CarCategory $c) => (int) ($counts[$c->value] ?? 0), $categories),
                'backgroundColor' => ['#10b981', '#3b82f6', '#f59e0b', '#ef4444', '#64748b'],
                'borderWidth' => 0,
            ]],
            'labels' => array_map(fn (CarCategory $c) => $c->value, $categories),
        ];
    }

    protected function getOptions(): array
    {
        return [
            'plugins' => ['legend' => ['position' => 'bottom']],
            'scales' => ['x' => ['display' => false], 'y' => ['display' => false]],
            'cutout' => '65%',
        ];
    }

    protected function getType(): string
    {
        return 'doughnut';
    }
}
