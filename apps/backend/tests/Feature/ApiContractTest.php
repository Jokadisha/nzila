<?php

namespace Tests\Feature;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Context;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Str;
use RuntimeException;
use Tests\TestCase;

class ApiContractTest extends TestCase
{
    public function test_unique_server_generated_id_matches_log_context(): void
    {
        $first = $this->get('/api/v1/health', ['X-Request-ID' => 'client'])->assertOk();
        $id = $first->headers->get('X-Request-ID');
        $this->assertTrue(Str::isUuid($id));
        $this->assertSame($id, Context::get('request_id'));
        $next = $this->get('/api/v1/missing')->assertNotFound()->assertJsonPath('error.code', 'NOT_FOUND');
        $next->assertHeader('X-Request-ID');
        $this->assertNotSame($id, $next->headers->get('X-Request-ID'));
    }

    public function test_method_and_throttle_headers_survive(): void
    {
        $this->post('/api/v1/health')->assertStatus(405)->assertHeader('Allow')->assertJsonPath('error.code', 'METHOD_NOT_ALLOWED');
        Route::get('/api/v1/limited', fn () => abort(429, 'private', ['Retry-After' => '30']));
        $this->get('/api/v1/limited')->assertStatus(429)->assertHeader('Retry-After', '30')->assertJsonPath('error.code', 'RATE_LIMITED')->assertDontSee('private');
    }

    public function test_validation_fields_are_available_without_accept_header(): void
    {
        Route::post('/api/v1/check', fn (Request $request) => $request->validate(['name' => 'required']));
        $this->post('/api/v1/check')->assertStatus(422)->assertJsonPath('error.code', 'VALIDATION_FAILED')->assertJsonStructure(['error' => ['fields' => ['name']]]);
    }

    public function test_internal_errors_are_safe_even_in_debug_mode(): void
    {
        config(['app.debug' => true]);
        Route::get('/api/v1/broken', fn () => throw new RuntimeException('private detail'));
        $this->get('/api/v1/broken')->assertStatus(500)->assertHeader('X-Request-ID')->assertExactJson(['error' => ['code' => 'INTERNAL_ERROR', 'message' => 'Erreur interne.']]);
    }
}
