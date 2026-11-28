<?php

namespace App\Filament\Resources\Bookings\Tables;

use App\Enums\BookingStatus;
use App\Filament\Actions\CancelBookingAction;
use App\Models\Booking;
use Filament\Actions\ActionGroup;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\DatePicker;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class BookingsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->modifyQueryUsing(fn (Builder $query) => $query->with(['car', 'user']))
            ->defaultSort('created_at', 'desc')
            ->striped()
            ->columns([
                TextColumn::make('reference')
                    ->weight('semibold')
                    ->fontFamily('mono')
                    ->copyable()
                    ->searchable(),
                TextColumn::make('user.name')
                    ->label('Customer')
                    ->description(fn (Booking $record) => $record->user->email)
                    ->searchable(['name', 'email']),
                TextColumn::make('car.model')
                    ->label('Car')
                    ->formatStateUsing(fn (Booking $record) => "{$record->car->brand} {$record->car->model}")
                    ->description(fn (Booking $record) => $record->car->category->value)
                    ->searchable(['brand', 'model']),
                TextColumn::make('start_date')
                    ->label('Dates')
                    ->formatStateUsing(fn (Booking $record) => $record->start_date->format('M j').' – '.$record->end_date->format('M j, Y'))
                    ->description(fn (Booking $record) => $record->days.' '.str('day')->plural($record->days))
                    ->sortable(),
                TextColumn::make('total_price')
                    ->label('Total')
                    ->money('usd')
                    ->sortable(),
                TextColumn::make('status')
                    ->badge()
                    ->sortable(),
                TextColumn::make('stripe_refund_id')
                    ->label('Refunded')
                    ->state(fn (Booking $record) => $record->stripe_refund_id ? 'Yes' : null)
                    ->badge()
                    ->color('info')
                    ->placeholder('—')
                    ->toggleable(isToggledHiddenByDefault: true),
                TextColumn::make('created_at')
                    ->label('Booked')
                    ->since()
                    ->dateTimeTooltip()
                    ->sortable(),
            ])
            ->filters([
                SelectFilter::make('status')
                    ->options(BookingStatus::class)
                    ->multiple(),
                SelectFilter::make('car')
                    ->relationship('car', 'model', fn (Builder $q) => $q->orderBy('brand')->orderBy('model'))
                    ->getOptionLabelFromRecordUsing(fn ($car) => "{$car->brand} {$car->model}")
                    ->searchable()
                    ->preload(),
                Filter::make('dates')
                    ->schema([
                        DatePicker::make('from')->label('Rental from'),
                        DatePicker::make('until')->label('Rental until'),
                    ])
                    ->query(fn (Builder $q, array $data) => $q
                        ->when($data['from'] ?? null, fn ($q, $d) => $q->whereDate('end_date', '>=', $d))
                        ->when($data['until'] ?? null, fn ($q, $d) => $q->whereDate('start_date', '<=', $d)))
                    ->indicateUsing(fn (array $data) => array_filter([
                        ($data['from'] ?? null) ? 'From '.$data['from'] : null,
                        ($data['until'] ?? null) ? 'Until '.$data['until'] : null,
                    ])),
            ])
            ->recordActions([
                ActionGroup::make([
                    ViewAction::make(),
                    CancelBookingAction::make(),
                ]),
            ])
            ->emptyStateHeading('No bookings here')
            ->emptyStateDescription('Bookings appear when customers pay through the app.');
    }
}
