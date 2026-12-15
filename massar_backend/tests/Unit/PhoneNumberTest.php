<?php

namespace Tests\Unit;

use App\Support\PhoneNumber;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class PhoneNumberTest extends TestCase
{
    public static function validNumbers(): array
    {
        return [
            'national with leading zero' => ['0981174823', '963981174823'],
            'national with spaces' => ['098 117 4823', '963981174823'],
            'national with dashes' => ['098-117-4823', '963981174823'],
            'without leading zero' => ['981174823', '963981174823'],
            'international with plus' => ['+963981174823', '963981174823'],
            'international with plus and spaces' => ['+963 981 174 823', '963981174823'],
            'international with 00' => ['00963981174823', '963981174823'],
            'international without plus' => ['963981174823', '963981174823'],
            'arabic-indic digits are not digits we know' => ['٠٩٨١١٧٤٨٢٣', null],
            'non-syrian international' => ['+447911123456', '447911123456'],
            'non-syrian with 00' => ['00447911123456', '447911123456'],
        ];
    }

    #[DataProvider('validNumbers')]
    public function test_normalizes_numbers(string $input, ?string $expected): void
    {
        $this->assertSame($expected, PhoneNumber::normalize($input));
    }

    public static function invalidNumbers(): array
    {
        return [
            'empty' => [''],
            'letters' => ['abc'],
            'too short' => ['12345'],
            'too long' => ['+1234567890123456'],
            'syrian landline (not a 9xx mobile)' => ['0112345678'],
            'syrian mobile one digit short' => ['098117482'],
            'syrian mobile one digit long' => ['09811748234'],
        ];
    }

    #[DataProvider('invalidNumbers')]
    public function test_rejects_invalid_numbers(string $input): void
    {
        $this->assertNull(PhoneNumber::normalize($input));
    }

    public function test_null_is_null(): void
    {
        $this->assertNull(PhoneNumber::normalize(null));
    }
}
