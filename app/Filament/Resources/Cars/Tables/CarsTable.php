<?php

namespace App\Filament\Resources\Cars\Tables;

use App\Enums\CarCategory;
use App\Filament\Resources\Cars\Schemas\CarForm;
use App\Models\Car;
use Filament\Actions\ActionGroup;
use Filament\Actions\BulkAction;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Actions\ViewAction;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Collection;

class CarsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->modifyQueryUsing(fn ($query) => $query->withCount([
                'bookings as upcoming_bookings_count' => fn ($q) => $q->where('status', 'confirmed')->whereDate('end_date', '>=', today()),
            ]))
            ->defaultSort('brand')
            ->striped()
            ->columns([
                ImageColumn::make('image_path')
                    ->label('')
                    ->disk('public')
                    ->imageWidth(96)
                    ->imageHeight(60)
                    ->extraImgAttributes(['class' => 'rounded-lg object-cover']),
                TextColumn::make('brand')
                    ->label('Car')
                    ->formatStateUsing(fn (Car $record) => "{$record->brand} {$record->model}")
                    ->description(fn (Car $record) => "{$record->year} · {$record->color}")
                    ->weight('semibold')
                    ->searchable(['brand', 'model', 'color'])
                    ->sortable(['brand', 'model']),
                TextColumn::make('category')
                    ->badge()
                    ->sortable(),
                TextColumn::make('daily_price')
                    ->label('Per day')
                    ->money('usd')
                    ->sortable(),
                TextColumn::make('seats')
                    ->icon('heroicon-m-user-group')
                    ->sortable()
                    ->toggleable(),
                TextColumn::make('transmission')
                    ->formatStateUsing(fn ($state) => CarForm::TRANSMISSIONS[$state] ?? $state)
                    ->toggleable(isToggledHiddenByDefault: true),
                TextColumn::make('fuel_type')
                    ->label('Fuel')
                    ->formatStateUsing(fn ($state) => CarForm::FUEL_TYPES[$state] ?? $state)
                    ->toggleable(isToggledHiddenByDefault: true),
                TextColumn::make('upcoming_bookings_count')
                    ->label('Upcoming')
                    ->badge()
                    ->color(fn ($state) => $state > 0 ? 'primary' : 'gray')
                    ->sortable(),
                ToggleColumn::make('is_active')
                    ->label('Available'),
            ])
            ->filters([
                SelectFilter::make('category')
                    ->options(CarCategory::class)
                    ->multiple(),
                TernaryFilter::make('is_active')
                    ->label('Availability')
                    ->trueLabel('Available')
                    ->falseLabel('Unavailable'),
                SelectFilter::make('transmission')
                    ->options(CarForm::TRANSMISSIONS),
            ])
            ->recordActions([
                ActionGroup::make([
                    ViewAction::make(),
                    EditAction::make(),
                    DeleteAction::make()
                        ->hidden(fn (Car $record) => $record->bookings()->exists())
                        ->modalDescription('This permanently removes the car. Cars with bookings cannot be deleted; mark them unavailable instead.'),
                ]),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    BulkAction::make('activate')
                        ->label('Mark available')
                        ->icon('heroicon-o-check-circle')
                        ->action(fn (Collection $records) => $records->each->update(['is_active' => true]))
                        ->deselectRecordsAfterCompletion(),
                    BulkAction::make('deactivate')
                        ->label('Mark unavailable')
                        ->icon('heroicon-o-no-symbol')
                        ->color('danger')
                        ->requiresConfirmation()
                        ->action(fn (Collection $records) => $records->each->update(['is_active' => false]))
                        ->deselectRecordsAfterCompletion(),
                ]),
            ])
            ->emptyStateHeading('No cars yet')
            ->emptyStateDescription('Add your first car to start taking bookings.');
    }
}
