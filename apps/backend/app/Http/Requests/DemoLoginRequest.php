<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class DemoLoginRequest extends FormRequest
{
    /** @return array<string, list<string>> */
    public function rules(): array
    {
        return [
            'matricule' => ['required', 'string', 'regex:/^DEMO-[A-Z0-9]{8}$/D'],
            'password' => ['required', 'string', 'max:72'],
        ];
    }
}
