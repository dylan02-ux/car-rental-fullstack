<?php

namespace Tests;

use App\Payments\PaymentGateway;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use Tests\Fakes\FakePaymentGateway;

abstract class TestCase extends BaseTestCase
{
    protected FakePaymentGateway $payments;

    protected function setUp(): void
    {
        parent::setUp();

        $this->payments = new FakePaymentGateway;
        $this->app->instance(PaymentGateway::class, $this->payments);
    }
}
