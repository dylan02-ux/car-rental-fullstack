<?php

namespace App\Filament\Resources\Users\RelationManagers;

use App\Filament\Actions\CancelBookingAction;
use App\Filament\Resources\Bookings\BookingResource;
use App\Models\Booking;
use Filament\Actions\Action;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class BookingsRelationManager extends RelationManager
{
    protected static string $relationship = 'bookings';

    protected static ?string $title = 'Booking history';

    public function isReadOnly(): bool
    {
        return true;
    }

    public function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('reference')
            ->modifyQueryUsing(fn ($query) => $query->with('car'))
            ->defaultSort('start_date', 'desc')
            ->columns([
                TextColumn::make('reference')->fontFamily('mono')->weight('semibold'),
                TextColumn::make('car.model')
                    ->label('Car')
                    ->formatStateUsing(fn (Booking $record) => "{$record->car->brand} {$record->car->model}"),
                TextColumn::make('start_date')
                    ->label('Dates')
                    ->formatStateUsing(fn (Booking $record) => $record->start_date->format('M j').' – '.$record->end_date->format('M j, Y')),
                TextColumn::make('total_price')->label('Total')->money('usd'),
                TextColumn::make('status')->badge(),
            ])
            ->recordActions([
                Action::make('open')
                    ->label('View')
                    ->icon('heroicon-o-eye')
                    ->url(fn (Booking $record) => BookingResource::getUrl('view', ['record' => $record])),
                CancelBookingAction::make(),
            ]);
    }
}
