<?php

namespace App\Filament\Resources\Users\Pages;

use App\Filament\Resources\Users\UserResource;
use App\Models\User;
use Filament\Resources\Pages\CreateRecord;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Arr;

class CreateUser extends CreateRecord
{
    protected static string $resource = UserResource::class;

    /** is_admin is deliberately not mass-assignable, so it's set explicitly here. */
    protected function handleRecordCreation(array $data): Model
    {
        $isAdmin = (bool) Arr::pull($data, 'is_admin', false);

        $user = new User($data);
        $user->forceFill(['is_admin' => $isAdmin])->save();

        return $user;
    }
}
