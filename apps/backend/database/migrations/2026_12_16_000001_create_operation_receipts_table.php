<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('operation_receipts', function (Blueprint $table): void {
            $table->uuid('reference')->primary();
            $table->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $table->string('operation', 80);
            $table->char('key_hash', 64);
            $table->char('payload_hash', 64);
            $table->uuid('request_id')->index();
            $table->timestampTz('created_at')->useCurrent();
            $table->unique(['actor_id', 'operation', 'key_hash']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('operation_receipts');
    }
};
