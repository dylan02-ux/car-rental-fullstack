<?php

namespace App\Filament\Resources\Bookings\Pages;

use App\Enums\BookingStatus;
use App\Filament\Resources\Bookings\BookingResource;
use Filament\Resources\Pages\ListRecords;
use Filament\Schemas\Components\Tabs\Tab;
use Illuminate\Database\Eloquent\Builder;

class ListBookings extends ListRecords
{
    protected static string $resource = BookingResource::class;

    public function getTabs(): array
    {
        return [
            'all' => Tab::make('All'),
            'upcoming' => Tab::make('Upcoming')
                ->icon('heroicon-m-arrow-right-circle')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('status', BookingStatus::Confirmed)->whereDate('start_date', '>', today())),
            'active' => Tab::make('On the road')
                ->icon('heroicon-m-map')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('status', BookingStatus::Confirmed)
                    ->whereDate('start_date', '<=', today())->whereDate('end_date', '>=', today())),
            'pending' => Tab::make('Awaiting payment')
                ->icon('heroicon-m-clock')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('status', BookingStatus::PendingPayment)),
            'cancelled' => Tab::make('Cancelled')
                ->icon('heroicon-m-x-circle')
                ->modifyQueryUsing(fn (Builder $query) => $query->where('status', BookingStatus::Cancelled)),
        ];
    }
}
