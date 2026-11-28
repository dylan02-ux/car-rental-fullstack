<?php

namespace App\Filament\Widgets;

use App\Filament\Resources\Bookings\BookingResource;
use App\Models\Booking;
use Filament\Actions\Action;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class LatestBookings extends TableWidget
{
    protected static ?int $sort = 4;

    protected int|string|array $columnSpan = 'full';

    protected static ?string $heading = 'Latest bookings';

    public function table(Table $table): Table
    {
        return $table
            ->query(fn () => Booking::query()->with(['car', 'user'])->latest())
            ->defaultPaginationPageOption(5)
            ->paginated([5])
            ->columns([
                TextColumn::make('reference')->fontFamily('mono')->weight('semibold'),
                TextColumn::make('user.name')->label('Customer'),
                TextColumn::make('car.model')
                    ->label('Car')
                    ->formatStateUsing(fn (Booking $record) => "{$record->car->brand} {$record->car->model}"),
                TextColumn::make('start_date')
                    ->label('Dates')
                    ->formatStateUsing(fn (Booking $record) => $record->start_date->format('M j').' – '.$record->end_date->format('M j')),
                TextColumn::make('total_price')->label('Total')->money('usd'),
                TextColumn::make('status')->badge(),
                TextColumn::make('created_at')->label('Booked')->since(),
            ])
            ->recordActions([
                Action::make('open')
                    ->label('View')
                    ->icon('heroicon-o-eye')
                    ->url(fn (Booking $record) => BookingResource::getUrl('view', ['record' => $record])),
            ]);
    }
}
