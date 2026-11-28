<?php

namespace App\Filament\Resources\Bookings\Schemas;

use App\Models\Booking;
use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Schemas\Components\Group;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class BookingInfolist
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->columns(3)
            ->components([
                Group::make([
                    Section::make('Booking')
                        ->icon('heroicon-o-calendar-days')
                        ->columns(3)
                        ->schema([
                            TextEntry::make('reference')->fontFamily('mono')->weight('bold')->copyable(),
                            TextEntry::make('status')->badge(),
                            TextEntry::make('created_at')->label('Booked on')->dateTime('M j, Y g:i A'),
                            TextEntry::make('start_date')->label('Pick-up')->date('D, M j, Y'),
                            TextEntry::make('end_date')->label('Return')->date('D, M j, Y'),
                            TextEntry::make('days')->suffix(fn (Booking $record) => ' '.str('day')->plural($record->days)),
                            TextEntry::make('daily_price')->label('Daily rate')->money('usd'),
                            TextEntry::make('total_price')->label('Total')->money('usd')->weight('bold')->size('lg'),
                            TextEntry::make('expires_at')
                                ->label('Hold expires')
                                ->since()
                                ->visible(fn (Booking $record) => $record->expires_at !== null),
                        ]),
                    Section::make('Payment')
                        ->icon('heroicon-o-credit-card')
                        ->description(fn () => config('services.payments.mode') === 'stripe'
                            ? 'Paid through Stripe. Card details are never stored here.'
                            : 'Demo payment mode: no real money is charged and no card details are stored.')
                        ->columns(2)
                        ->schema([
                            TextEntry::make('paid_at')->label('Paid')->dateTime('M j, Y g:i A')->placeholder('Not paid'),
                            TextEntry::make('stripe_payment_intent_id')->label('Payment ID')->fontFamily('mono')->copyable()->placeholder('—'),
                            TextEntry::make('cancelled_at')->label('Cancelled')->dateTime('M j, Y g:i A')->placeholder('—'),
                            TextEntry::make('stripe_refund_id')->label('Refund ID')->fontFamily('mono')->copyable()->placeholder('—'),
                            TextEntry::make('stripe_checkout_session_id')->label('Checkout session')->fontFamily('mono')->copyable()->placeholder('—')->columnSpanFull(),
                        ]),
                ])->columnSpan(['lg' => 2]),

                Group::make([
                    Section::make('Customer')
                        ->icon('heroicon-o-user')
                        ->schema([
                            TextEntry::make('user.name')->label('Name'),
                            TextEntry::make('user.email')->label('Email')->copyable(),
                            TextEntry::make('user.phone')->label('Phone')->placeholder('—'),
                        ]),
                    Section::make('Car')
                        ->icon('heroicon-o-truck')
                        ->schema([
                            ImageEntry::make('car.image_path')->hiddenLabel()->disk('public')->imageWidth('100%')->imageHeight('auto'),
                            TextEntry::make('car.model')
                                ->hiddenLabel()
                                ->formatStateUsing(fn (Booking $record) => "{$record->car->year} {$record->car->brand} {$record->car->model}")
                                ->weight('semibold'),
                            TextEntry::make('car.category')->label('Category')->badge(),
                        ]),
                ])->columnSpan(['lg' => 1]),
            ]);
    }
}
