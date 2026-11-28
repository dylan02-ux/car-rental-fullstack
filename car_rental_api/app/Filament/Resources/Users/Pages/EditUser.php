<?php

namespace App\Filament\Resources\Users\Pages;

use App\Filament\Resources\Users\UserResource;
use App\Models\User;
use Filament\Actions\DeleteAction;
use Filament\Actions\ViewAction;
use Filament\Resources\Pages\EditRecord;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Arr;

class EditUser extends EditRecord
{
    protected static string $resource = UserResource::class;

    protected function getHeaderActions(): array
    {
        return [
            ViewAction::make(),
            DeleteAction::make()
                ->hidden(fn (User $record) => $record->is(auth()->user()) || $record->bookings()->exists()),
        ];
    }

    /** @param  User  $record */
    protected function handleRecordUpdate(Model $record, array $data): Model
    {
        $isAdmin = Arr::pull($data, 'is_admin');

        $record->fill($data);

        if ($isAdmin !== null && ! $record->is(auth()->user())) {
            $record->forceFill(['is_admin' => (bool) $isAdmin]);
        }

        $record->save();

        return $record;
    }
}
