<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

final class DemoAgentResource extends JsonResource
{
    /** @return array{matricule: string, demo: bool} */
    public function toArray(Request $request): array
    {
        return ['matricule' => $this->resource->matricule, 'demo' => true];
    }
}
